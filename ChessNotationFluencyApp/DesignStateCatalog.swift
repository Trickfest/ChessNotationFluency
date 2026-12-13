import SwiftUI

enum DesignStateGroup: String, CaseIterable, Identifiable {
    case launchAndStorage = "Launch & Storage"
    case browsing = "Browsing"
    case trainingPresentations = "Training Presentations"
    case feedbackAndCompletion = "Feedback & Completion"
    case playAndRecord = "Play & Record"

    var id: String { rawValue }
}

enum DesignScenario: String, CaseIterable, Identifiable {
    case welcome = "welcome"
    case profileResolving = "profile-resolving"
    case profileUnavailable = "profile-unavailable-icloud"
    case home = "home"
    case practiceBoardToSAN = "practice-board-to-san"
    case practiceSANToBoard = "practice-san-to-board"
    case practiceUnavailable = "practice-unavailable"
    case progressEmpty = "progress-empty"
    case progressPopulated = "progress-populated"
    case library = "library-populated"
    case gameInfoLibrary = "game-info-library"
    case gameInfoContextual = "game-info-contextual"
    case importPGN = "import-pgn"
    case importPGNSuccess = "import-pgn-success"
    case importPGNDuplicate = "import-pgn-duplicate"
    case importPGNFailure = "import-pgn-failure"
    case settingsICloud = "settings-icloud-storage"
    case settingsLocal = "settings-local-storage"
    case trainingTypedWhiteOpening = "training-b2san-typed-white-opening"
    case trainingKeypadWhiteMiddlegame = "training-b2san-keypad-white-middlegame"
    case trainingKeypadBlackMiddlegame = "training-b2san-keypad-black-middlegame"
    case trainingChoiceWhiteEndgame = "training-b2san-choice-white-endgame"
    case trainingSANBoardWhiteOpening = "training-san2board-white-opening"
    case trainingSANBoardBlackEndgame = "training-san2board-black-endgame"
    case trainingOrientation = "training-preceding-opponent-orientation"
    case trainingOpponentMove = "training-opponent-move-playing"
    case trainingCorrect = "training-answer-correct"
    case trainingIncorrect = "training-answer-incorrect"
    case trainingCorrection = "training-targeted-correction"
    case trainingWrongMove = "training-board-move-wrong"
    case trainingIllegalMove = "training-board-move-illegal"
    case trainingExerciseComplete = "training-exercise-complete"
    case trainingPaused = "training-paused"
    case summaryComplete = "summary-complete"
    case summaryEarly = "summary-ended-early"
    case gameSetup = "game-setup"
    case otterSheet = "game-otter"
    case gameRecorder = "game-recorder"
    case recordedResult = "game-result"

    var id: String { rawValue }

    var group: DesignStateGroup {
        switch self {
        case .welcome, .profileResolving, .profileUnavailable,
             .settingsICloud, .settingsLocal:
            .launchAndStorage
        case .home, .practiceBoardToSAN, .practiceSANToBoard,
             .practiceUnavailable, .progressEmpty, .progressPopulated,
             .library, .gameInfoLibrary, .gameInfoContextual, .importPGN,
             .importPGNSuccess, .importPGNDuplicate, .importPGNFailure:
            .browsing
        case .trainingTypedWhiteOpening, .trainingKeypadWhiteMiddlegame,
             .trainingKeypadBlackMiddlegame, .trainingChoiceWhiteEndgame,
             .trainingSANBoardWhiteOpening, .trainingSANBoardBlackEndgame,
             .trainingOrientation, .trainingOpponentMove:
            .trainingPresentations
        case .trainingCorrect, .trainingIncorrect, .trainingCorrection,
             .trainingWrongMove, .trainingIllegalMove,
             .trainingExerciseComplete, .trainingPaused, .summaryComplete,
             .summaryEarly:
            .feedbackAndCompletion
        case .gameSetup, .otterSheet, .gameRecorder, .recordedResult:
            .playAndRecord
        }
    }

    var title: String {
        switch self {
        case .welcome: "Welcome"
        case .profileResolving: "Resolving Profile"
        case .profileUnavailable: "Profile Unavailable"
        case .home: "Home"
        case .practiceBoardToSAN: "Configure Board to SAN"
        case .practiceSANToBoard: "Configure SAN to Board"
        case .practiceUnavailable: "Practice Disabled"
        case .progressEmpty: "Progress — Empty"
        case .progressPopulated: "Progress — Populated"
        case .library: "Game Library"
        case .gameInfoLibrary: "Game Info — Library"
        case .gameInfoContextual: "Game Info — Contextual"
        case .importPGN: "Import PGN — Ready"
        case .importPGNSuccess: "Import PGN — Imported"
        case .importPGNDuplicate: "Import PGN — Duplicate"
        case .importPGNFailure: "Import PGN — Validation Error"
        case .settingsICloud: "Settings — iCloud Storage"
        case .settingsLocal: "Settings — Local Storage"
        case .trainingTypedWhiteOpening: "Watch & Write — Keyboard"
        case .trainingKeypadWhiteMiddlegame: "Watch & Write — Keypad"
        case .trainingKeypadBlackMiddlegame: "Watch & Write — Black"
        case .trainingChoiceWhiteEndgame: "Watch & Write — Choices"
        case .trainingSANBoardWhiteOpening: "Read & Play — White"
        case .trainingSANBoardBlackEndgame: "Read & Play — Black"
        case .trainingOrientation: "Preceding Move Orientation"
        case .trainingOpponentMove: "Opponent Move Presentation"
        case .trainingCorrect: "Correct Answer"
        case .trainingIncorrect: "Incorrect Answer"
        case .trainingCorrection: "Targeted Correction"
        case .trainingWrongMove: "Wrong Legal Move"
        case .trainingIllegalMove: "Illegal Move"
        case .trainingExerciseComplete: "Exercise Complete"
        case .trainingPaused: "Practice Paused"
        case .summaryComplete: "Session Summary"
        case .summaryEarly: "Early-Exit Summary"
        case .gameSetup: "Play & Record — Setup"
        case .otterSheet: "Play Against Otter"
        case .gameRecorder: "Record a Game"
        case .recordedResult: "Game Result"
        }
    }

    var detail: String {
        switch self {
        case .welcome: "First launch after the automatic profile is prepared."
        case .profileResolving: "Blocking launch state while private profile storage opens."
        case .profileUnavailable: "Retry without creating a replacement during a temporary iCloud failure."
        case .home: "One-action reentry with remembered practice choices."
        case .practiceBoardToSAN: "All Board-to-SAN configuration choices."
        case .practiceSANToBoard: "Configuration with the inapplicable answer method hidden."
        case .practiceUnavailable: "Representative disabled state with a recovery explanation."
        case .progressEmpty: "First-use explanation and a dominant Start Practice action."
        case .progressPopulated: "Concise metrics and recent fixture sessions."
        case .library: "Library scopes, representative games, and the permanent import affordance."
        case .gameInfoLibrary: "Metadata reached from the game library."
        case .gameInfoContextual: "Metadata presented without leaving focused practice."
        case .importPGN: "Ready for pasted text or a selected PGN file."
        case .importPGNSuccess: "Successful multi-game import with a skipped duplicate."
        case .importPGNDuplicate: "Content-identical game skipped without creating another copy."
        case .importPGNFailure: "Contextual validation failure that saves no game."
        case .settingsICloud: "Utility hierarchy with automatic private iCloud storage."
        case .settingsLocal: "Utility hierarchy with private device-local storage."
        case .trainingTypedWhiteOpening: "Keypad-hidden, focusable SAN entry for a keyboard."
        case .trainingKeypadWhiteMiddlegame: "App-owned canonical SAN keypad."
        case .trainingKeypadBlackMiddlegame: "Black perspective and selected-side language."
        case .trainingChoiceWhiteEndgame: "Four plausible SAN answers in an endgame position."
        case .trainingSANBoardWhiteOpening: "Read SAN and tap or drag the board."
        case .trainingSANBoardBlackEndgame: "Black-at-bottom SAN-to-board presentation."
        case .trainingOrientation: "The preceding opponent move establishes a later position."
        case .trainingOpponentMove: "Non-interactive opponent reply presentation."
        case .trainingCorrect: "Success treatment that does not depend on color."
        case .trainingIncorrect: "Selected wrong answer with a clear retry path."
        case .trainingCorrection: "Specific canonical-SAN coaching without advancing."
        case .trainingWrongMove: "A legal move that is not the source-game move."
        case .trainingIllegalMove: "An illegal attempt, distinct from a wrong legal move."
        case .trainingExerciseComplete: "A brief completion bridge before the next task."
        case .trainingPaused: "Resume or safely end the current short session."
        case .summaryComplete: "Concise completed-session result."
        case .summaryEarly: "Completed work retained after a safe early exit."
        case .gameSetup: "Choose an opponent or record both sides."
        case .otterSheet: "A notation-only game with a recorded reply."
        case .gameRecorder: "A casual game in progress, with no engine assistance."
        case .recordedResult: "Completed game with explicit Library and export options."
        }
    }

    var symbol: String {
        switch group {
        case .launchAndStorage: "externaldrive.badge.icloud"
        case .browsing: "rectangle.grid.1x2"
        case .trainingPresentations: "checkerboard.rectangle"
        case .feedbackAndCompletion: "checkmark.bubble"
        case .playAndRecord: "square.and.pencil"
        }
    }
}

enum DesignColorScheme: String, CaseIterable, Identifiable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"

    var id: String { rawValue }

    var preferredColorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

enum DesignTypeSize: String, CaseIterable, Identifiable {
    case system = "System"
    case extraExtraExtraLarge = "XXXL"
    case accessibility3 = "Accessibility 3"

    var id: String { rawValue }

    var dynamicTypeSize: DynamicTypeSize? {
        switch self {
        case .system: nil
        case .extraExtraExtraLarge: .xxxLarge
        case .accessibility3: .accessibility3
        }
    }
}

enum ProfileGateState: Equatable {
    case welcome
    case resolving
    case unavailable
}

enum ProfileLocation: String, Equatable {
    case iCloud = "iCloud Drive"
    case local = "On This Device"
}

enum ProgressDesignState: Equatable {
    case empty
    case populated
}

enum TrainingDesignState: String, Equatable {
    case typedWhiteOpening
    case keypadWhiteMiddlegame
    case keypadBlackMiddlegame
    case choiceWhiteEndgame
    case sanBoardWhiteOpening
    case sanBoardBlackEndgame
    case orientation
    case opponentMoving
    case correct
    case incorrect
    case correction
    case wrongMove
    case illegalMove
    case exerciseComplete
}

enum TrainingFeedbackContext: Equatable {
    case openingTyped
    case middlegameTyped
    case blackMiddlegameTyped
    case endgameChoice
    case whiteOpeningBoard
    case blackEndgameBoard
}
