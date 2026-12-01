import Foundation

enum TrainingBoardAttemptContext: Equatable {
    case whiteOpening
    case blackEndgame
}

enum TrainingDesignFixtures {
    static func presentation(
        for state: TrainingDesignState,
        feedbackContext: TrainingFeedbackContext = .endgameChoice,
        boardAttemptContext: TrainingBoardAttemptContext = .whiteOpening
    ) -> TrainingPresentation {
        switch state {
        case .typedWhiteOpening:
            return openingFixture(
                prompt: "White just played bishop to b5. Write the move in canonical SAN."
            )
        case .keypadWhiteMiddlegame:
            return middlegameFixture(perspective: .white)
        case .keypadBlackMiddlegame:
            return blackMiddlegameFixture()
        case .choiceWhiteEndgame:
            return endgameFixture()
        case .sanBoardWhiteOpening:
            return readAndPlayOpeningFixture()
        case .sanBoardBlackEndgame:
            return readAndPlayEndgameFixture()
        case .orientation:
            return TrainingPresentation(
                fen: "8/8/8/8/8/8/5kpK/8 b - - 0 47",
                navigationTitle: "Read & Play",
                directionLabel: "Get oriented",
                prompt: "White’s preceding move is shown first so your Black-side exercise has context.",
                promptAccessibilityLabel: "Orientation. Watch White's preceding move before your Black-side exercise.",
                activeSAN: "Kh2",
                phase: .endgame,
                perspective: .black,
                exerciseNumber: 3,
                exerciseCount: 3,
                scoresheetRows: orientationScoresheet(),
                choices: [],
                feedbackKind: nil,
                feedbackTitle: nil,
                feedbackMessage: nil,
                boardAccessibilityLabel: "Black perspective chessboard. Preceding opponent move presentation."
            )
        case .opponentMoving:
            return TrainingPresentation(
                fen: "r1bqk2r/ppp1bppp/2np1n2/8/2B5/2NP1N2/PPP2PPP/R2QR1K1 w kq - 0 9",
                navigationTitle: "Watch & Write",
                directionLabel: "Opponent reply",
                prompt: "Black’s reply is playing. Your next exercise follows immediately.",
                promptAccessibilityLabel: "Opponent reply presentation. Black is moving.",
                activeSAN: "… d6",
                phase: .middlegame,
                perspective: .white,
                exerciseNumber: 2,
                exerciseCount: 3,
                scoresheetRows: opponentReplyScoresheet(),
                choices: [],
                feedbackKind: nil,
                feedbackTitle: nil,
                feedbackMessage: nil,
                boardAccessibilityLabel: "White perspective chessboard. Opponent move in progress."
            )
        case .correct:
            switch feedbackContext {
            case .openingTyped:
                return feedbackOpeningFixture(
                    kind: .success,
                    title: "Correct",
                    message: "Bb5 uses the bishop letter and destination square."
                )
            case .middlegameTyped:
                return feedbackMiddlegameFixture(
                    kind: .success,
                    title: "Correct",
                    message: "Rxe7+ includes the capture and check markers."
                )
            case .blackMiddlegameTyped:
                return feedbackBlackMiddlegameFixture(
                    kind: .success,
                    title: "Correct",
                    message: "Bxf2+ includes Black’s bishop capture and the check marker."
                )
            case .endgameChoice:
                return feedbackEndgameFixture(
                    kind: .success,
                    title: "Correct",
                    message: "g8=Q+ includes the promotion and check markers."
                )
            case .whiteOpeningBoard:
                return boardSuccessFixture(context: .whiteOpening)
            case .blackEndgameBoard:
                return boardSuccessFixture(context: .blackEndgame)
            }
        case .incorrect:
            return feedbackEndgameFixture(
                kind: .incorrect,
                title: "Incorrect",
                message: "Add =Q and +."
            )
        case .correction:
            if feedbackContext == .openingTyped {
                return feedbackOpeningFixture(
                    kind: .correction,
                    title: "Incorrect",
                    message: "Start with uppercase B: Bb5."
                )
            }
            if feedbackContext == .blackMiddlegameTyped {
                return feedbackBlackMiddlegameFixture(
                    kind: .correction,
                    title: "Incorrect",
                    message: "Add + because the move gives check."
                )
            }
            return TrainingPresentation(
                fen: "r1bqk2r/ppp1Rppp/2np1n2/8/2B5/2NP1N2/PPP2PPP/R2Q2K1 b kq - 0 9",
                navigationTitle: "Watch & Write",
                directionLabel: "Correct your notation",
                prompt: "Revise Rxe7 to include check before continuing.",
                promptAccessibilityLabel: "Targeted correction. Revise rook captures e7 to include check.",
                activeSAN: "Rxe7+",
                phase: .middlegame,
                perspective: .white,
                exerciseNumber: 2,
                exerciseCount: 3,
                scoresheetRows: middlegameScoresheet(activeSide: .white),
                choices: [],
                feedbackKind: .correction,
                feedbackTitle: "Incorrect",
                feedbackMessage: "Add + because the move gives check.",
                boardAccessibilityLabel: "White perspective middlegame chessboard for targeted SAN correction."
            )
        case .wrongMove:
            return boardFeedbackFixture(
                kind: .wrongMove,
                title: "Incorrect",
                message: "That move is legal, but it doesn’t match the notation.",
                context: boardAttemptContext
            )
        case .illegalMove:
            return boardFeedbackFixture(
                kind: .illegalMove,
                title: "Illegal move",
                message: "Try another move.",
                context: boardAttemptContext
            )
        case .exerciseComplete:
            return TrainingPresentation(
                fen: "6Q1/7k/4K3/8/8/8/8/8 b - - 0 47",
                navigationTitle: "Practice",
                directionLabel: "Exercise complete",
                prompt: "You completed all three learner moves in this short session.",
                promptAccessibilityLabel: "Exercise complete. Three learner moves finished.",
                activeSAN: nil,
                phase: .endgame,
                perspective: .white,
                exerciseNumber: 3,
                exerciseCount: 3,
                scoresheetRows: endgameScoresheet(activeSide: nil),
                choices: [],
                feedbackKind: .complete,
                feedbackTitle: "Three moves complete",
                feedbackMessage: "A compact bridge keeps completion clear before the session summary.",
                boardAccessibilityLabel: "White perspective endgame chessboard. Exercise complete."
            )
        }
    }

    private static func openingFixture(prompt: String) -> TrainingPresentation {
        TrainingPresentation(
            fen: "r1bqk2r/pppp1ppp/2n2n2/1Bb1p3/4P3/5N2/PPPP1PPP/RNBQ1RK1 b kq - 5 5",
            navigationTitle: "Watch & Write",
            directionLabel: "White just moved",
            prompt: prompt,
            promptAccessibilityLabel: "Board to SAN opening exercise. White just moved bishop to b5.",
            activeSAN: "Bb5",
            phase: .opening,
            perspective: .white,
            exerciseNumber: 1,
            exerciseCount: 3,
            scoresheetRows: openingScoresheet(activeSide: .white),
            choices: [],
            feedbackKind: nil,
            feedbackTitle: nil,
            feedbackMessage: nil,
            boardAccessibilityLabel: "White perspective opening chessboard. Write the displayed move in canonical SAN."
        )
    }

    private static func middlegameFixture(perspective: PracticePerspective) -> TrainingPresentation {
        TrainingPresentation(
            fen: "r1bqk2r/ppp1Rppp/2np1n2/8/2B5/2NP1N2/PPP2PPP/R2Q2K1 b kq - 0 9",
            navigationTitle: "Watch & Write",
            directionLabel: "White just moved",
            prompt: "White moved a rook to capture on e7 with check. Write canonical SAN.",
            promptAccessibilityLabel: "Board to SAN middlegame exercise. White rook captures on e7 with check.",
            activeSAN: "Rxe7+",
            phase: .middlegame,
            perspective: perspective,
            exerciseNumber: 2,
            exerciseCount: 3,
            scoresheetRows: middlegameScoresheet(activeSide: .white),
            choices: [],
            feedbackKind: nil,
            feedbackTitle: nil,
            feedbackMessage: nil,
            boardAccessibilityLabel: "\(perspective.rawValue) perspective middlegame chessboard. Write the move in canonical SAN."
        )
    }

    private static func blackMiddlegameFixture() -> TrainingPresentation {
        TrainingPresentation(
            fen: "r1bq1rk1/ppp2ppp/2np1n2/4p3/2B1P3/2N2N2/PPPP1bPP/R2Q1RK1 w - - 0 9",
            navigationTitle: "Watch & Write",
            directionLabel: "Black just moved",
            prompt: "Black moved a bishop to capture on f2 with check. Write canonical SAN.",
            promptAccessibilityLabel: "Board to SAN middlegame exercise. Black bishop captures on f2 with check.",
            activeSAN: "Bxf2+",
            phase: .middlegame,
            perspective: .black,
            exerciseNumber: 2,
            exerciseCount: 3,
            scoresheetRows: blackMiddlegameScoresheet(activeSide: .black),
            choices: [],
            feedbackKind: nil,
            feedbackTitle: nil,
            feedbackMessage: nil,
            boardAccessibilityLabel: "Black perspective middlegame chessboard. Write Black’s move in canonical SAN."
        )
    }

    private static func endgameFixture() -> TrainingPresentation {
        TrainingPresentation(
            fen: "6Q1/7k/4K3/8/8/8/8/8 b - - 0 47",
            navigationTitle: "Watch & Write",
            directionLabel: "White just moved",
            prompt: "White promotes the g-pawn with check. Choose canonical SAN.",
            promptAccessibilityLabel: "Board to SAN endgame exercise. White promotes the g pawn with check.",
            activeSAN: "g8=Q+",
            phase: .endgame,
            perspective: .white,
            exerciseNumber: 3,
            exerciseCount: 3,
            scoresheetRows: endgameScoresheet(activeSide: .white),
            choices: ["g8=Q+", "g8Q+", "g8=Q", "g8=R+"],
            feedbackKind: nil,
            feedbackTitle: nil,
            feedbackMessage: nil,
            boardAccessibilityLabel: "White perspective endgame chessboard. Choose the canonical SAN for the promotion."
        )
    }

    private static func readAndPlayOpeningFixture() -> TrainingPresentation {
        TrainingPresentation(
            fen: "r1bqk2r/pppp1ppp/2n2n2/2b1p3/2B1P3/5N2/PPPP1PPP/RNBQ1RK1 w kq - 4 5",
            navigationTitle: "Read & Play",
            directionLabel: "Your move as White",
            prompt: "Bb5",
            promptAccessibilityLabel: "SAN to Board opening exercise. Play bishop b5.",
            activeSAN: "Bb5",
            phase: .opening,
            perspective: .white,
            exerciseNumber: 1,
            exerciseCount: 3,
            scoresheetRows: openingScoresheet(activeSide: .white),
            choices: [],
            feedbackKind: nil,
            feedbackTitle: nil,
            feedbackMessage: nil,
            boardAccessibilityLabel: "Interactive White perspective opening chessboard. Play bishop b5."
        )
    }

    private static func readAndPlayEndgameFixture() -> TrainingPresentation {
        TrainingPresentation(
            fen: "8/8/8/8/8/8/5kpK/8 b - - 0 47",
            navigationTitle: "Read & Play",
            directionLabel: "Your move as Black",
            prompt: "g1=Q+",
            promptAccessibilityLabel: "SAN to Board endgame exercise. Play g1 promotes to queen with check.",
            activeSAN: "g1=Q+",
            phase: .endgame,
            perspective: .black,
            exerciseNumber: 3,
            exerciseCount: 3,
            scoresheetRows: [TrainingScoresheetRow(moveNumber: 47, whiteSAN: "Kh2", blackSAN: nil, activeSide: .black)],
            choices: [],
            feedbackKind: nil,
            feedbackTitle: nil,
            feedbackMessage: nil,
            boardAccessibilityLabel: "Interactive Black perspective endgame chessboard. Play g1 promotes to queen with check."
        )
    }

    private static func feedbackEndgameFixture(kind: TrainingFeedbackKind, title: String, message: String) -> TrainingPresentation {
        feedbackFixture(from: endgameFixture(), kind: kind, title: title, message: message)
    }

    private static func feedbackOpeningFixture(kind: TrainingFeedbackKind, title: String, message: String) -> TrainingPresentation {
        let base = openingFixture(
            prompt: "White just played bishop to b5. Write the move in canonical SAN."
        )
        return feedbackFixture(from: base, kind: kind, title: title, message: message)
    }

    private static func feedbackMiddlegameFixture(kind: TrainingFeedbackKind, title: String, message: String) -> TrainingPresentation {
        let base = middlegameFixture(perspective: .white)
        return feedbackFixture(from: base, kind: kind, title: title, message: message)
    }

    private static func feedbackBlackMiddlegameFixture(kind: TrainingFeedbackKind, title: String, message: String) -> TrainingPresentation {
        let base = blackMiddlegameFixture()
        return feedbackFixture(from: base, kind: kind, title: title, message: message)
    }

    private static func feedbackFixture(from base: TrainingPresentation, kind: TrainingFeedbackKind, title: String, message: String) -> TrainingPresentation {
        TrainingPresentation(
            fen: base.fen,
            navigationTitle: base.navigationTitle,
            directionLabel: base.directionLabel,
            prompt: base.prompt,
            promptAccessibilityLabel: base.promptAccessibilityLabel,
            activeSAN: base.activeSAN,
            phase: base.phase,
            perspective: base.perspective,
            exerciseNumber: base.exerciseNumber,
            exerciseCount: base.exerciseCount,
            scoresheetRows: base.scoresheetRows,
            choices: base.choices,
            feedbackKind: kind,
            feedbackTitle: title,
            feedbackMessage: message,
            boardAccessibilityLabel: base.boardAccessibilityLabel
        )
    }

    private static func boardFeedbackFixture(
        kind: TrainingFeedbackKind,
        title: String,
        message: String,
        context: TrainingBoardAttemptContext
    ) -> TrainingPresentation {
        let base = context == .blackEndgame
            ? readAndPlayEndgameFixture()
            : readAndPlayOpeningFixture()
        return TrainingPresentation(
            fen: base.fen,
            navigationTitle: base.navigationTitle,
            directionLabel: base.directionLabel,
            prompt: base.prompt,
            promptAccessibilityLabel: base.promptAccessibilityLabel,
            activeSAN: base.activeSAN,
            phase: base.phase,
            perspective: base.perspective,
            exerciseNumber: base.exerciseNumber,
            exerciseCount: base.exerciseCount,
            scoresheetRows: base.scoresheetRows,
            choices: [],
            feedbackKind: kind,
            feedbackTitle: title,
            feedbackMessage: message,
            boardAccessibilityLabel: base.boardAccessibilityLabel
        )
    }

    private static func boardSuccessFixture(
        context: TrainingBoardAttemptContext
    ) -> TrainingPresentation {
        let isBlackEndgame = context == .blackEndgame
        let base = isBlackEndgame
            ? readAndPlayEndgameFixture()
            : readAndPlayOpeningFixture()

        return TrainingPresentation(
            fen: isBlackEndgame
                ? "8/8/8/8/8/8/5k1K/6q1 w - - 0 48"
                : "r1bqk2r/pppp1ppp/2n2n2/1Bb1p3/4P3/5N2/PPPP1PPP/RNBQ1RK1 b kq - 5 5",
            navigationTitle: base.navigationTitle,
            directionLabel: "Accepted-move preview",
            prompt: base.prompt,
            promptAccessibilityLabel: base.promptAccessibilityLabel,
            activeSAN: base.activeSAN,
            phase: base.phase,
            perspective: base.perspective,
            exerciseNumber: base.exerciseNumber,
            exerciseCount: base.exerciseCount,
            scoresheetRows: isBlackEndgame
                ? [TrainingScoresheetRow(moveNumber: 47, whiteSAN: "Kh2", blackSAN: "g1=Q+", activeSide: nil)]
                : openingScoresheet(activeSide: nil),
            choices: [],
            feedbackKind: .success,
            feedbackTitle: "Correct-state preview",
            feedbackMessage: "This fixture demonstrates the accepted-move response. Matching the played move to \(base.activeSAN ?? "the prompt") begins in Phase 4.",
            boardAccessibilityLabel: isBlackEndgame
                ? "Read-only Black perspective board after g1 promotes to queen with check."
                : "Read-only White perspective board after bishop b5."
        )
    }

    private static func openingScoresheet(activeSide: PracticePerspective?) -> [TrainingScoresheetRow] {
        [
            TrainingScoresheetRow(moveNumber: 3, whiteSAN: "Bc4", blackSAN: "Nf6", activeSide: nil),
            TrainingScoresheetRow(moveNumber: 4, whiteSAN: "O-O", blackSAN: "Bc5", activeSide: nil),
            TrainingScoresheetRow(moveNumber: 5, whiteSAN: activeSide == .white ? nil : "Bb5", blackSAN: nil, activeSide: activeSide),
        ]
    }

    private static func orientationScoresheet() -> [TrainingScoresheetRow] {
        [
            TrainingScoresheetRow(moveNumber: 47, whiteSAN: "Kh2", blackSAN: nil, activeSide: .white),
        ]
    }

    private static func opponentReplyScoresheet() -> [TrainingScoresheetRow] {
        [
            TrainingScoresheetRow(moveNumber: 7, whiteSAN: "O-O", blackSAN: "Be7", activeSide: nil),
            TrainingScoresheetRow(moveNumber: 8, whiteSAN: "Re1", blackSAN: "d6", activeSide: .black),
        ]
    }

    private static func middlegameScoresheet(activeSide: PracticePerspective?) -> [TrainingScoresheetRow] {
        [
            TrainingScoresheetRow(moveNumber: 7, whiteSAN: "O-O", blackSAN: "Be7", activeSide: nil),
            TrainingScoresheetRow(moveNumber: 8, whiteSAN: "Re1", blackSAN: "d6", activeSide: nil),
            TrainingScoresheetRow(moveNumber: 9, whiteSAN: activeSide == .white ? nil : "Rxe7+", blackSAN: nil, activeSide: activeSide),
        ]
    }

    private static func blackMiddlegameScoresheet(activeSide: PracticePerspective?) -> [TrainingScoresheetRow] {
        [
            TrainingScoresheetRow(moveNumber: 7, whiteSAN: "O-O", blackSAN: "O-O", activeSide: nil),
            TrainingScoresheetRow(moveNumber: 8, whiteSAN: "Nc3", blackSAN: activeSide == .black ? nil : "Bxf2+", activeSide: activeSide),
        ]
    }

    private static func endgameScoresheet(activeSide: PracticePerspective?) -> [TrainingScoresheetRow] {
        [
            TrainingScoresheetRow(moveNumber: 45, whiteSAN: "Kd5", blackSAN: "Kg7", activeSide: nil),
            TrainingScoresheetRow(moveNumber: 46, whiteSAN: "Ke6", blackSAN: "Kh7", activeSide: nil),
            TrainingScoresheetRow(moveNumber: 47, whiteSAN: activeSide == .white ? nil : "g8=Q+", blackSAN: nil, activeSide: activeSide),
        ]
    }
}
