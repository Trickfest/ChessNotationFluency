import ChessCore
import Foundation

/// A useful explanation category for a noncanonical SAN submission.
public enum SANErrorCategory: String, CaseIterable, Codable, Equatable, Sendable {
    case piece
    case capture
    case destination
    case disambiguation
    case pawnFile
    case castling
    case promotion
    case check
    case mate
    case caseMismatch
    case malformed
}

/// One actionable issue found in a SAN submission.
public struct SANDiagnostic: Equatable, Sendable {
    public let category: SANErrorCategory
    public let message: String

    public init(category: SANErrorCategory, message: String) {
        self.category = category
        self.message = message
    }
}

/// The exact-grading result for one SAN submission.
public struct SANAssessment: Equatable, Sendable {
    public let submission: String
    public let canonicalSAN: String
    public let isCorrect: Bool
    public let diagnostics: [SANDiagnostic]

    public var primaryError: SANErrorCategory? {
        diagnostics.first?.category
    }

    public init(
        submission: String,
        canonicalSAN: String,
        isCorrect: Bool,
        diagnostics: [SANDiagnostic]
    ) {
        self.submission = submission
        self.canonicalSAN = canonicalSAN
        self.isCorrect = isCorrect
        self.diagnostics = diagnostics
    }
}

/// Failures that prevent a target move from being graded.
public enum CanonicalSANGraderError: Error, Equatable, Sendable {
    case illegalTargetMove(Move)
}

/// Requires literal equality with canonical SAN while explaining common errors.
///
/// This intentionally does not use permissive SAN parse success as correctness.
/// In particular, decorative suffixes and zero-style castling remain wrong.
public struct CanonicalSANGrader: Sendable {
    public init() {}

    /// Grades against canonical SAN generated from the legal target move.
    public func assess(
        submission: String,
        for move: Move,
        in preMovePosition: Position
    ) throws -> SANAssessment {
        let game = Game(position: preMovePosition)
        guard game.legalMoves.contains(move) else {
            throw CanonicalSANGraderError.illegalTargetMove(move)
        }
        let canonicalSAN = SANSerializer().san(for: move, in: game)
        return assess(submission: submission, against: canonicalSAN)
    }

    /// Grades against an already validated canonical SAN record.
    public func assess(submission: String, against canonicalSAN: String) -> SANAssessment {
        guard submission != canonicalSAN else {
            return SANAssessment(
                submission: submission,
                canonicalSAN: canonicalSAN,
                isCorrect: true,
                diagnostics: []
            )
        }

        guard !submission.isEmpty,
              !submission.contains(where: \.isWhitespace),
              let expected = SANStructure.parse(canonicalSAN)
        else {
            return incorrect(
                submission: submission,
                canonicalSAN: canonicalSAN,
                diagnostics: [
                    SANDiagnostic(
                        category: .malformed,
                        message: "Use one canonical SAN move without spaces, move numbers, annotations, or unsupported characters."
                    )
                ]
            )
        }

        guard let actual = SANStructure.parse(submission) else {
            let diagnostics = nearCanonicalDiagnostics(
                submission: submission,
                expected: expected
            )
            return incorrect(
                submission: submission,
                canonicalSAN: canonicalSAN,
                diagnostics: diagnostics.isEmpty
                    ? [SANDiagnostic(
                        category: .malformed,
                        message: "Use one canonical SAN move without spaces, move numbers, annotations, or unsupported characters."
                    )]
                    : diagnostics
            )
        }

        var diagnostics: [SANDiagnostic] = []

        switch (expected.castleSide, actual.castleSide) {
        case let (.some(expectedSide), .some(actualSide)):
            if expectedSide != actualSide || expected.canonicalBase != actual.originalBase {
                diagnostics.append(
                    SANDiagnostic(
                        category: .castling,
                        message: "Use \(expected.canonicalBase) with capital letter O for this castle."
                    )
                )
            }
            appendSuffixDiagnostic(expected: expected, actual: actual, to: &diagnostics)
        case (.some, .none), (.none, .some):
            diagnostics.append(
                SANDiagnostic(
                    category: .castling,
                    message: "The move's canonical castling notation is \(canonicalSAN)."
                )
            )
        case (.none, .none):
            appendNormalDiagnostics(expected: expected, actual: actual, to: &diagnostics)
        }

        if !actual.usesCanonicalCase {
            diagnostics.append(
                SANDiagnostic(
                    category: .caseMismatch,
                    message: "Use uppercase piece and promotion letters and lowercase file letters."
                )
            )
        }

        if diagnostics.isEmpty {
            diagnostics.append(
                SANDiagnostic(
                    category: .malformed,
                    message: "Enter the move exactly as canonical SAN: \(canonicalSAN)."
                )
            )
        }

        return incorrect(
            submission: submission,
            canonicalSAN: canonicalSAN,
            diagnostics: diagnostics.removingDuplicateCategories()
        )
    }

    private func appendNormalDiagnostics(
        expected: SANStructure,
        actual: SANStructure,
        to diagnostics: inout [SANDiagnostic]
    ) {
        if expected.piece != actual.piece {
            let expectedName = expected.piece.map(String.init) ?? "no piece letter for a pawn"
            diagnostics.append(
                SANDiagnostic(
                    category: .piece,
                    message: "Use \(expectedName) at the start of this move."
                )
            )
        }

        if expected.isCapture != actual.isCapture {
            diagnostics.append(
                SANDiagnostic(
                    category: .capture,
                    message: expected.isCapture
                        ? "Include x because this move is a capture."
                        : "Remove x because this move is not a capture."
                )
            )
        }

        if expected.destination != actual.destination {
            diagnostics.append(
                SANDiagnostic(
                    category: .destination,
                    message: "The destination square is \(expected.destination)."
                )
            )
        }

        if expected.disambiguation != actual.disambiguation {
            if expected.piece == nil, expected.isCapture {
                diagnostics.append(
                    SANDiagnostic(
                        category: .pawnFile,
                        message: "Start the pawn capture with its source file: \(expected.canonicalBase)."
                    )
                )
            } else {
                let message = expected.disambiguation.isEmpty
                    ? "Remove the unnecessary source-file or source-rank disambiguation."
                    : "Include \(expected.disambiguation) to identify which piece moves."
                diagnostics.append(SANDiagnostic(category: .disambiguation, message: message))
            }
        }

        if expected.promotion != actual.promotion {
            let message = expected.promotion.map { "Write the promotion as =\($0)." }
                ?? "Remove the promotion notation; this move does not promote."
            diagnostics.append(SANDiagnostic(category: .promotion, message: message))
        }

        appendSuffixDiagnostic(expected: expected, actual: actual, to: &diagnostics)
    }

    private func appendSuffixDiagnostic(
        expected: SANStructure,
        actual: SANStructure,
        to diagnostics: inout [SANDiagnostic]
    ) {
        guard expected.suffix != actual.suffix else { return }

        if expected.suffix == "#" || actual.suffix == "#" {
            let message: String
            if expected.suffix == "#" {
                message = "End the move with # because it is checkmate."
            } else if expected.suffix == "+" {
                message = "Use + rather than # because the move is check, not mate."
            } else {
                message = "Remove # because the move is not checkmate."
            }
            diagnostics.append(SANDiagnostic(category: .mate, message: message))
        } else {
            let message = expected.suffix == "+"
                ? "End the move with + because it gives check."
                : "Remove + because the move does not give check."
            diagnostics.append(SANDiagnostic(category: .check, message: message))
        }
    }

    private func incorrect(
        submission: String,
        canonicalSAN: String,
        diagnostics: [SANDiagnostic]
    ) -> SANAssessment {
        SANAssessment(
            submission: submission,
            canonicalSAN: canonicalSAN,
            isCorrect: false,
            diagnostics: diagnostics
        )
    }

    private func nearCanonicalDiagnostics(
        submission: String,
        expected: SANStructure
    ) -> [SANDiagnostic] {
        if let promotion = expected.promotion {
            var base = submission
            if base.last == "+" || base.last == "#" {
                base.removeLast()
            }
            let expectedWithoutEquals = expected.canonicalBase.replacingOccurrences(of: "=", with: "")
            if base == expectedWithoutEquals {
                return [
                    SANDiagnostic(
                        category: .promotion,
                        message: "Include = before the promotion piece: =\(promotion)."
                    )
                ]
            }
        }

        guard expected.piece == nil,
              expected.isCapture,
              expected.disambiguation.count == 1
        else {
            return []
        }

        var base = submission
        if base.last == "+" || base.last == "#" {
            base.removeLast()
        }
        let destination = expected.destination
        let sourceFile = expected.disambiguation
        if base == "x\(destination)" {
            return [
                SANDiagnostic(
                    category: .pawnFile,
                    message: "Start the pawn capture with its source file: \(expected.canonicalBase)."
                )
            ]
        }
        if base == "\(sourceFile)\(destination)" {
            return [
                SANDiagnostic(
                    category: .capture,
                    message: "Include x between the pawn's source file and destination: \(expected.canonicalBase)."
                )
            ]
        }
        return []
    }
}

private extension Array where Element == SANDiagnostic {
    func removingDuplicateCategories() -> [SANDiagnostic] {
        var seen = Set<SANErrorCategory>()
        return filter { seen.insert($0.category).inserted }
    }
}

/// A deliberately small parser used only to compare SAN components and create
/// feedback. ChessCore remains the authority for legal SAN serialization.
struct SANStructure: Equatable, Sendable {
    enum CastleSide: Equatable, Sendable {
        case kingSide
        case queenSide
    }

    let castleSide: CastleSide?
    let piece: Character?
    let disambiguation: String
    let isCapture: Bool
    let destination: String
    let promotion: Character?
    let suffix: Character?
    let originalBase: String
    let usesCanonicalCase: Bool

    var canonicalBase: String {
        switch castleSide {
        case .kingSide: "O-O"
        case .queenSide: "O-O-O"
        case .none: render(suffix: .some(nil))
        }
    }

    static func parse(_ san: String) -> SANStructure? {
        guard !san.isEmpty, !san.contains(where: \.isWhitespace) else { return nil }

        var body = san
        let suffix: Character?
        if body.last == "+" || body.last == "#" {
            suffix = body.removeLast()
        } else {
            suffix = nil
        }
        guard !body.isEmpty, !body.contains("+"), !body.contains("#") else { return nil }

        let normalizedCastle = body
            .replacingOccurrences(of: "0", with: "O")
            .replacingOccurrences(of: "o", with: "O")
        if normalizedCastle == "O-O" || normalizedCastle == "O-O-O" {
            return SANStructure(
                castleSide: normalizedCastle == "O-O" ? .kingSide : .queenSide,
                piece: nil,
                disambiguation: "",
                isCapture: false,
                destination: "",
                promotion: nil,
                suffix: suffix,
                originalBase: body,
                usesCanonicalCase: body == normalizedCastle
            )
        }

        var promotion: Character?
        var promotionHadCanonicalCase = true
        if let equalsIndex = body.firstIndex(of: "=") {
            guard body.distance(from: equalsIndex, to: body.endIndex) == 2 else { return nil }
            let character = body[body.index(after: equalsIndex)]
            let upper = Character(String(character).uppercased())
            guard "QRBN".contains(upper) else { return nil }
            promotion = upper
            promotionHadCanonicalCase = character == upper
            body.removeSubrange(equalsIndex...)
        }

        guard body.count >= 2 else { return nil }
        let destinationStart = body.index(body.endIndex, offsetBy: -2)
        let destinationText = String(body[destinationStart...])
        guard let destinationFile = destinationText.first,
              let destinationRank = destinationText.last,
              "abcdefghABCDEFGH".contains(destinationFile),
              "12345678".contains(destinationRank)
        else {
            return nil
        }
        let destination = String(destinationFile).lowercased() + String(destinationRank)
        var prefix = String(body[..<destinationStart])

        var piece: Character?
        var pieceHadCanonicalCase = true
        if let first = prefix.first {
            let upper = Character(String(first).uppercased())
            // A lowercase `b` followed by the capture marker is a b-file
            // pawn capture, not a noncanonical bishop. Uppercase `B` remains
            // unambiguously a bishop, while lowercase piece input such as
            // `nf3` can still receive a useful case-mismatch diagnostic.
            let isBFilePawnCapture = first == "b"
                && prefix.count == 2
                && (prefix.last == "x" || prefix.last == "X")
            if "KQRBN".contains(upper), !isBFilePawnCapture {
                piece = upper
                pieceHadCanonicalCase = first == upper
                prefix.removeFirst()
            }
        }

        let captureCharacters = prefix.filter { $0 == "x" || $0 == "X" }
        guard captureCharacters.count <= 1 else { return nil }
        let isCapture = captureCharacters.count == 1
        var captureHadCanonicalCase = true
        if isCapture {
            guard let last = prefix.last, last == "x" || last == "X" else { return nil }
            captureHadCanonicalCase = last == "x"
            prefix.removeLast()
        }

        let disambiguationOriginal = prefix
        guard disambiguationOriginal.count <= 2 else { return nil }
        let disambiguation = disambiguationOriginal.lowercased()
        let disambiguationCharacters = Array(disambiguation)
        guard disambiguationCharacters.allSatisfy({ "abcdefgh12345678".contains($0) }) else {
            return nil
        }
        if disambiguationCharacters.count == 2 {
            guard "abcdefgh".contains(disambiguationCharacters[0]),
                  "12345678".contains(disambiguationCharacters[1])
            else {
                return nil
            }
        }

        if piece == nil {
            if isCapture {
                guard disambiguation.count == 1, "abcdefgh".contains(disambiguation.first!) else {
                    return nil
                }
            } else if !disambiguation.isEmpty {
                return nil
            }
        } else if promotion != nil {
            return nil
        }

        let fileCaseIsCanonical = destinationFile.isLowercase
            && disambiguationOriginal.allSatisfy { !$0.isLetter || $0.isLowercase }

        return SANStructure(
            castleSide: nil,
            piece: piece,
            disambiguation: disambiguation,
            isCapture: isCapture,
            destination: destination,
            promotion: promotion,
            suffix: suffix,
            originalBase: String(san.dropLast(suffix == nil ? 0 : 1)),
            usesCanonicalCase: pieceHadCanonicalCase
                && promotionHadCanonicalCase
                && captureHadCanonicalCase
                && fileCaseIsCanonical
        )
    }

    func render(
        piece: Character? = nil,
        disambiguation: String? = nil,
        isCapture: Bool? = nil,
        destination: String? = nil,
        promotion: Character?? = nil,
        suffix: Character?? = nil
    ) -> String {
        if let castleSide {
            let base = castleSide == .kingSide ? "O-O" : "O-O-O"
            return base + suffixText(suffix ?? self.suffix)
        }

        let renderedPiece = piece ?? self.piece
        let renderedDisambiguation = disambiguation ?? self.disambiguation
        let renderedCapture = isCapture ?? self.isCapture
        let renderedDestination = destination ?? self.destination
        let renderedPromotion = promotion ?? self.promotion
        let renderedSuffix = suffix ?? self.suffix

        var result = renderedPiece.map(String.init) ?? ""
        result += renderedDisambiguation
        if renderedCapture { result += "x" }
        result += renderedDestination
        if let renderedPromotion { result += "=\(renderedPromotion)" }
        result += suffixText(renderedSuffix)
        return result
    }

    private func suffixText(_ suffix: Character?) -> String {
        suffix.map(String.init) ?? ""
    }
}
