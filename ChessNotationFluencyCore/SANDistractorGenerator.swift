import ChessCore
import Foundation

/// A deterministic multiple-choice presentation with one exact canonical answer.
public struct SANChoiceSet: Equatable, Sendable {
    public let canonicalSAN: String
    public let choices: [String]
    public let correctIndex: Int

    public init(canonicalSAN: String, choices: [String], correctIndex: Int) {
        self.canonicalSAN = canonicalSAN
        self.choices = choices
        self.correctIndex = correctIndex
    }
}

/// Failures that prevent a sound three- or four-answer presentation.
public enum SANDistractorGeneratorError: Error, Equatable, Sendable {
    case invalidPreferredChoiceCount(Int)
    case illegalTargetMove(Move)
    case unsupportedCanonicalSAN(String)
    case insufficientPlausibleChoices(String)
}

/// Creates notation-focused alternatives without selecting unrelated legal moves.
public struct SANDistractorGenerator: Sendable {
    public init() {}

    /// Generates four choices when possible and safely falls back to three.
    ///
    /// The same move, position, seed, and preferred count always produce the
    /// same strings in the same order on every supported platform.
    public func choices(
        for move: Move,
        in preMovePosition: Position,
        seed: UInt64,
        preferredCount: Int = 4
    ) throws -> SANChoiceSet {
        guard preferredCount == 3 || preferredCount == 4 else {
            throw SANDistractorGeneratorError.invalidPreferredChoiceCount(preferredCount)
        }

        let game = Game(position: preMovePosition)
        guard game.legalMoves.contains(move) else {
            throw SANDistractorGeneratorError.illegalTargetMove(move)
        }
        let canonicalSAN = SANSerializer().san(for: move, in: game)
        guard let structure = SANStructure.parse(canonicalSAN) else {
            throw SANDistractorGeneratorError.unsupportedCanonicalSAN(canonicalSAN)
        }

        var candidates: [String] = []
        var seenKeys = Set<String>()
        let grader = CanonicalSANGrader()

        func normalizedKey(_ value: String) -> String {
            value
                .replacingOccurrences(of: "–", with: "-")
                .replacingOccurrences(of: "—", with: "-")
        }

        func appendCandidate(_ value: String) {
            guard value != canonicalSAN else { return }
            let key = normalizedKey(value)
            guard key != normalizedKey(canonicalSAN), seenKeys.insert(key).inserted else {
                return
            }
            let assessment = grader.assess(submission: value, against: canonicalSAN)
            guard !assessment.isCorrect,
                  !assessment.diagnostics.contains(where: { $0.category == .malformed })
            else {
                return
            }
            candidates.append(value)
        }

        if let castleSide = structure.castleSide {
            let canonicalBase = castleSide == .kingSide ? "O-O" : "O-O-O"
            let zeroBase = canonicalBase.replacingOccurrences(of: "O", with: "0")
            appendCandidate(zeroBase + suffixText(structure.suffix))

            let oppositeBase = castleSide == .kingSide ? "O-O-O" : "O-O"
            appendCandidate(oppositeBase + suffixText(structure.suffix))

            appendSuffixVariants(of: structure, append: appendCandidate)
        } else {
            let sourceFile = String(move.from.coordinate.prefix(1))
            let sourceRank = String(move.from.coordinate.suffix(1))
            let sourceSquare = move.from.coordinate

            // Actual move features come first so a four-answer set tests the
            // details present in the observed move before generic fillers.
            if structure.isCapture {
                appendCandidate(
                    structure.render(
                        disambiguation: structure.piece == nil ? "" : structure.disambiguation,
                        isCapture: false
                    )
                )
            }

            if !structure.disambiguation.isEmpty {
                appendCandidate(structure.render(disambiguation: ""))
                appendCandidate(structure.render(disambiguation: sourceFile))
                appendCandidate(structure.render(disambiguation: sourceRank))
                appendCandidate(structure.render(disambiguation: sourceSquare))
            }

            if let promotion = structure.promotion {
                appendCandidate(structure.render(promotion: .some(nil)))
                for alternative in "QRBN" where alternative != promotion {
                    appendCandidate(structure.render(promotion: .some(alternative)))
                }
            }

            if structure.suffix != nil {
                appendSuffixVariants(of: structure, append: appendCandidate)
            }

            if !structure.isCapture, structure.piece != nil {
                appendCandidate(structure.render(isCapture: true))
            }

            if structure.piece != nil, structure.disambiguation.isEmpty {
                appendCandidate(structure.render(disambiguation: sourceFile))
                appendCandidate(structure.render(disambiguation: sourceRank))
                appendCandidate(structure.render(disambiguation: sourceSquare))
            }

            if structure.suffix == nil {
                appendSuffixVariants(of: structure, append: appendCandidate)
            }

        }

        let availableChoiceCount = candidates.count + 1
        let choiceCount = min(preferredCount, availableChoiceCount)
        guard choiceCount >= 3 else {
            throw SANDistractorGeneratorError.insufficientPlausibleChoices(canonicalSAN)
        }

        var generator = StableSeededGenerator(seed: seed)
        var selected = Array(candidates.prefix(choiceCount - 1))
        selected.append(canonicalSAN)
        selected.stableShuffle(using: &generator)

        guard let correctIndex = selected.firstIndex(of: canonicalSAN) else {
            throw SANDistractorGeneratorError.insufficientPlausibleChoices(canonicalSAN)
        }
        return SANChoiceSet(
            canonicalSAN: canonicalSAN,
            choices: selected,
            correctIndex: correctIndex
        )
    }

    private func appendSuffixVariants(
        of structure: SANStructure,
        append: (String) -> Void
    ) {
        switch structure.suffix {
        case "+":
            append(structure.render(suffix: .some(nil)))
            append(structure.render(suffix: .some("#")))
        case "#":
            append(structure.render(suffix: .some(nil)))
            append(structure.render(suffix: .some("+")))
        default:
            append(structure.render(suffix: .some("+")))
            append(structure.render(suffix: .some("#")))
        }
    }

    private func suffixText(_ suffix: Character?) -> String {
        suffix.map(String.init) ?? ""
    }
}

/// SplitMix64 provides a tiny, stable generator instead of relying on the
/// standard library's intentionally unspecified random implementation.
private struct StableSeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }
}

private extension Array {
    mutating func stableShuffle(using generator: inout StableSeededGenerator) {
        guard count > 1 else { return }
        for upperBound in stride(from: count - 1, through: 1, by: -1) {
            let selected = Int(generator.next() % UInt64(upperBound + 1))
            if selected != upperBound {
                swapAt(selected, upperBound)
            }
        }
    }
}
