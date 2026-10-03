/// Manual control over automatic app-keypad visibility.
public enum SANKeypadVisibilityOverride: String, CaseIterable, Codable, Equatable, Sendable {
    /// Show the app keypad only when no physical keyboard is connected.
    case automatic

    /// Keep the app keypad visible regardless of keyboard discovery.
    case forcedShown

    /// Keep the app keypad hidden regardless of keyboard discovery.
    case forcedHidden
}

/// Text inserted by one app-owned SAN keypad button.
public enum SANKeypadToken: String, CaseIterable, Equatable, Sendable {
    case king = "K"
    case queen = "Q"
    case rook = "R"
    case bishop = "B"
    case knight = "N"

    case fileA = "a"
    case fileB = "b"
    case fileC = "c"
    case fileD = "d"
    case fileE = "e"
    case fileF = "f"
    case fileG = "g"
    case fileH = "h"

    case rank1 = "1"
    case rank2 = "2"
    case rank3 = "3"
    case rank4 = "4"
    case rank5 = "5"
    case rank6 = "6"
    case rank7 = "7"
    case rank8 = "8"

    case capture = "x"
    case check = "+"
    case mate = "#"

    case promoteToQueen = "=Q"
    case promoteToRook = "=R"
    case promoteToBishop = "=B"
    case promoteToKnight = "=N"

    case castleKingSide = "O-O"
    case castleQueenSide = "O-O-O"

    private static let physicalKeyboardCharacters = Set(allCases.flatMap { $0.rawValue })

    /// The visible keypad's alphabet, including characters in its castling and
    /// promotion shortcuts. Case is preserved; this is not relaxed SAN grading.
    /// Empty replacement text is allowed so native deletion still works.
    public static func acceptsPhysicalKeyboardText(_ text: String) -> Bool {
        text.allSatisfy { physicalKeyboardCharacters.contains($0) }
    }

    /// Checks only inserted characters, leaving existing text untouched when
    /// switching from unrestricted keyboard entry to the app keypad.
    public static func acceptsPhysicalKeyboardEdit(from original: String, to proposed: String) -> Bool {
        proposed.difference(from: original).insertions.allSatisfy { change in
            guard case let .insert(_, character, _) = change else { return true }
            return physicalKeyboardCharacters.contains(character)
        }
    }
}

/// Shared answer buffer and deterministic visibility policy for typed SAN input.
///
/// A platform bridge supplies physical-keyboard connection changes. Visibility
/// changes never clear the answer, and both keypad tokens and physical keyboard
/// text mutate the same buffer.
public struct SANInputState: Equatable, Sendable {
    public private(set) var answer: String
    public private(set) var isPhysicalKeyboardConnected: Bool
    public private(set) var visibilityOverride: SANKeypadVisibilityOverride

    public var isAppKeypadVisible: Bool {
        switch visibilityOverride {
        case .automatic:
            !isPhysicalKeyboardConnected
        case .forcedShown:
            true
        case .forcedHidden:
            false
        }
    }

    public init(
        answer: String = "",
        isPhysicalKeyboardConnected: Bool = false,
        visibilityOverride: SANKeypadVisibilityOverride = .automatic
    ) {
        self.answer = answer
        self.isPhysicalKeyboardConnected = isPhysicalKeyboardConnected
        self.visibilityOverride = visibilityOverride
    }

    public mutating func setPhysicalKeyboardConnected(_ isConnected: Bool) {
        isPhysicalKeyboardConnected = isConnected
    }

    public mutating func setVisibilityOverride(_ visibilityOverride: SANKeypadVisibilityOverride) {
        self.visibilityOverride = visibilityOverride
    }

    public mutating func append(_ token: SANKeypadToken) {
        answer += token.rawValue
    }

    /// Feeds text from a physical keyboard into the same answer buffer.
    ///
    /// Input is intentionally not normalized so exact grading can diagnose case,
    /// zero-style castling, whitespace, and other noncanonical submissions.
    public mutating func appendPhysicalKeyboardText(_ text: String) {
        answer += text
    }

    /// Replaces the shared buffer after an editable text field, paste action,
    /// or selection-based edit. Exact input is preserved for canonical grading.
    public mutating func replaceAnswer(with text: String) {
        answer = text
    }

    public mutating func backspace() {
        guard !answer.isEmpty else { return }
        answer.removeLast()
    }

    public mutating func clear() {
        answer.removeAll(keepingCapacity: true)
    }
}
