import ChessUI
import SwiftUI

enum AppDisplayPreferenceKeys {
    static let appearance = "appAppearance"
    static let boardCoordinates = "boardCoordinateDisplay"
    static let scoresheetKeypadHidden = "scoresheetKeypadHidden"
}

/// Device-local presentation choices; these are deliberately not part of the
/// synchronized Fluency Profile.
enum AppAppearance: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: Self { self }

    var title: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

enum BoardCoordinateDisplay: String, CaseIterable, Identifiable {
    case hidden
    case inside
    case outside

    var id: Self { self }

    var title: String {
        switch self {
        case .hidden: "Hidden"
        case .inside: "Inside"
        case .outside: "Outside"
        }
    }

    var showsLabels: Bool { self != .hidden }

    var placement: ChessBoardCoordinateLabelPlacement {
        self == .outside ? .outside : .inside
    }
}
