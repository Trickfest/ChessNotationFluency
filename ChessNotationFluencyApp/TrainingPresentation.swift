import Foundation

enum TrainingFeedbackKind {
    case success
    case incorrect
    case correction
    case wrongMove
    case illegalMove
    case complete
}

struct TrainingScoresheetRow: Identifiable {
    let moveNumber: Int
    let whiteSAN: String?
    let blackSAN: String?
    let activeSide: PracticePerspective?

    var id: Int { moveNumber }
}

/// Display data shared by live practice and the design fixtures.
struct TrainingPresentation {
    let fen: String
    let navigationTitle: String
    let directionLabel: String
    let prompt: String
    let promptAccessibilityLabel: String
    let activeSAN: String?
    let phase: PracticePhase
    let perspective: PracticePerspective
    let exerciseNumber: Int
    let exerciseCount: Int
    let scoresheetRows: [TrainingScoresheetRow]
    let choices: [String]
    let feedbackKind: TrainingFeedbackKind?
    let feedbackTitle: String?
    let feedbackMessage: String?
    let boardAccessibilityLabel: String
}
