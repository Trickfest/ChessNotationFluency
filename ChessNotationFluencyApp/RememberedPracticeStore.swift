import ChessNotationFluencyCore
import Foundation

struct RememberedPracticeState: Codable, Equatable {
    static let currentSchemaVersion = 1

    var schemaVersion: Int
    var configuration: TrainingSessionConfiguration
    var lastSelectedGameID: String?

    static let initial = RememberedPracticeState(
        schemaVersion: currentSchemaVersion,
        configuration: TrainingSessionConfiguration(
            mode: .mixed,
            perspective: .white,
            answerMethod: .typed,
            phase: .any,
            length: .rounds(.three)
        ),
        lastSelectedGameID: nil
    )
}

/// Small app-preference storage for the learner's current Practice choices.
/// Completed sessions and unfinished engine state deliberately do not live here.
struct RememberedPracticeStore {
    private static let key = "remembered-practice-state-v1"

    private let defaults: UserDefaults?

    init(defaults: UserDefaults? = .standard) {
        self.defaults = defaults
    }

    static let ephemeral = RememberedPracticeStore(defaults: nil)

    func load() -> RememberedPracticeState {
        guard let data = defaults?.data(forKey: Self.key),
              let state = try? JSONDecoder().decode(RememberedPracticeState.self, from: data),
              state.schemaVersion == RememberedPracticeState.currentSchemaVersion
        else {
            return .initial
        }
        return state
    }

    func save(_ state: RememberedPracticeState) {
        guard let defaults,
              let data = try? JSONEncoder().encode(state)
        else { return }
        defaults.set(data, forKey: Self.key)
    }
}

struct CompletedPracticeSession: Equatable {
    let configuration: TrainingSessionConfiguration
    let gameID: String
    let completion: TrainingSessionCompletion
    let completedAt: Date
}
