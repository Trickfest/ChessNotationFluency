import ChessCore
import ChessNotationFluencyCore

extension FluencyPrototypeModel {
    var liveTrainingFixture: TrainingDesignFixture? {
        guard let engine = liveEngine else { return nil }

        let livePerspective: PracticePerspective = engine.configuration.perspective == .white
            ? .white
            : .black
        let livePhase = liveSelection.map { practicePhase($0.checkpoint.phase) } ?? phase
        let currentExercise = engine.currentExercise
        let exerciseNumber = engine.phase == .completedExercise
            ? max(1, engine.results.count)
            : min(engine.results.count + 1, engine.requestedExerciseCount)
        let currentDirection = currentExercise?.direction ?? engine.currentDirection ?? .boardToSAN
        let feedbackPresentation = liveFeedbackPresentation(engine.feedback)

        return TrainingDesignFixture(
            state: fixtureState(for: engine),
            fen: liveBoardFENOverride ?? FENSerializer().fen(from: engine.position),
            navigationTitle: currentDirection == .boardToSAN
                ? "Watch & Write"
                : "Read & Play",
            directionLabel: liveDirectionLabel(for: engine),
            prompt: livePrompt(for: engine),
            promptAccessibilityLabel: livePrompt(for: engine),
            activeSAN: currentExercise?.record.canonicalSAN,
            phase: livePhase,
            perspective: livePerspective,
            exerciseNumber: exerciseNumber,
            exerciseCount: engine.requestedExerciseCount,
            scoresheetRows: scoresheetRows(from: engine.scoresheet),
            choices: liveChoiceSet?.choices ?? [],
            feedbackKind: feedbackPresentation?.kind,
            feedbackTitle: feedbackPresentation?.title,
            feedbackMessage: feedbackPresentation?.message,
            boardAccessibilityLabel: "\(livePerspective.rawValue) perspective chessboard for a live \(livePhase.rawValue.lowercased()) notation exercise."
        )
    }

    var isLiveBoardInputEnabled: Bool {
        guard let engine = liveEngine,
              engine.currentDirection == .sanToBoard
        else { return false }
        return engine.phase == .awaitingBoardMove || engine.phase == .showingCorrection
    }

    var isLiveTypedSANInput: Bool {
        guard let engine = liveEngine else { return false }
        return engine.currentDirection == .boardToSAN
            && engine.currentExercise?.answerMethod == .typed
            && (engine.phase == .awaitingSAN || engine.phase == .showingCorrection)
    }

    var isLiveMultipleChoiceInput: Bool {
        guard let engine = liveEngine else { return false }
        return engine.currentDirection == .boardToSAN
            && engine.currentExercise?.answerMethod == .multipleChoice
            && (engine.phase == .awaitingSAN || engine.phase == .showingCorrection)
    }

    var isLiveAutomaticPresentation: Bool {
        guard let phase = liveEngine?.phase else { return false }
        return phase == .orienting || phase == .presentingLearnerMove || phase == .replayingOpponent
    }

    var isLiveCompletedExercise: Bool {
        liveEngine?.phase == .completedExercise
    }

    var liveAutomaticStatus: (symbol: String, title: String, detail: String) {
        guard let engine = liveEngine else {
            return ("ellipsis", "Preparing practice", "Your next exercise is getting ready.")
        }

        switch engine.phase {
        case .orienting:
            return (
                "eye.fill",
                "Get oriented",
                "Watch the preceding opponent move before your first prompt."
            )
        case .replayingOpponent:
            return (
                "ellipsis",
                "Opponent reply",
                "The opponent’s source-game move is playing automatically."
            )
        case .presentingLearnerMove where engine.currentDirection == .sanToBoard:
            return (
                "hand.tap",
                "Read & Play",
                "The next notation prompt is ready for you to play on the board."
            )
        default:
            return (
                "ellipsis",
                "Your move is playing",
                "Watch the source-game move, then write its canonical SAN."
            )
        }
    }

    private func fixtureState(for engine: TrainingSessionEngine) -> TrainingDesignState {
        switch engine.phase {
        case .orienting: .orientation
        case .presentingLearnerMove, .replayingOpponent: .opponentMoving
        case .awaitingSAN:
            engine.currentExercise?.answerMethod == .multipleChoice
                ? .choiceWhiteEndgame
                : .keypadWhiteMiddlegame
        case .awaitingBoardMove:
            engine.configuration.perspective == .white
                ? .sanBoardWhiteOpening
                : .sanBoardBlackEndgame
        case .showingCorrection:
            switch engine.feedback {
            case .sanCorrection:
                engine.currentExercise?.answerMethod == .multipleChoice ? .incorrect : .correction
            case .wrongBoardMove: .wrongMove
            case .illegalBoardMove: .illegalMove
            case .correct, .answerRevealed, .none: .correction
            }
        case .completedExercise: .correct
        case .paused: .opponentMoving
        case .completed: .exerciseComplete
        }
    }

    private func liveDirectionLabel(for engine: TrainingSessionEngine) -> String {
        switch engine.phase {
        case .orienting: "Get oriented"
        case .presentingLearnerMove:
            engine.currentDirection == .boardToSAN
                ? "Your move is playing"
                : "Read & Play"
        case .replayingOpponent: "Opponent reply"
        case .completedExercise:
            if engine.feedback?.isAnswerReveal == true {
                engine.currentDirection == .boardToSAN
                    ? "Answer shown"
                    : "Move shown"
            } else {
                "Move complete"
            }
        default:
            engine.currentDirection == .boardToSAN
                ? "Write the move"
                : "Play the notation"
        }
    }

    private func livePrompt(for engine: TrainingSessionEngine) -> String {
        switch engine.phase {
        case .orienting:
            "Watch the preceding opponent move to get oriented in this position."
        case .presentingLearnerMove:
            if engine.currentDirection == .boardToSAN {
                "Watch your source-game move, then write its canonical SAN."
            } else {
                engine.currentExercise?.record.canonicalSAN ?? "Play the displayed move."
            }
        case .replayingOpponent:
            "The opponent’s source-game reply is playing."
        case .awaitingSAN:
            "Write the move you just watched in canonical SAN."
        case .showingCorrection where engine.currentDirection == .boardToSAN:
            "Write the move you just watched in canonical SAN."
        case .awaitingBoardMove, .showingCorrection:
            engine.currentExercise?.record.canonicalSAN ?? "Play the displayed move."
        case .completedExercise:
            if case let .answerRevealed(canonicalSAN) = engine.feedback {
                engine.currentDirection == .boardToSAN
                    ? "Answer: \(canonicalSAN)"
                    : "Move shown: \(canonicalSAN)"
            } else {
                "Correct"
            }
        case .paused:
            "Practice is paused."
        case .completed:
            "Session complete."
        }
    }

    private func liveFeedbackPresentation(
        _ feedback: TrainingFeedback?
    ) -> (kind: TrainingFeedbackKind, title: String, message: String)? {
        switch feedback {
        case let .sanCorrection(assessment):
            return (
                .correction,
                "Incorrect",
                assessment.diagnostics.first?.message
                    ?? "Enter the move exactly as canonical SAN."
            )
        case .wrongBoardMove:
            return (
                .wrongMove,
                "Incorrect",
                "That move is legal, but it doesn’t match the notation."
            )
        case .illegalBoardMove:
            return (
                .illegalMove,
                "Illegal move",
                "Try another move."
            )
        case .correct:
            return nil
        case .answerRevealed:
            return nil
        case .none:
            if let liveSessionError {
                return (.illegalMove, "Practice needs attention", liveSessionError)
            }
            return nil
        }
    }

    private func scoresheetRows(
        from entries: [TrainingScoresheetEntry]
    ) -> [TrainingScoresheetRow] {
        struct Builder {
            var whiteSAN: String?
            var blackSAN: String?
            var activeSide: PracticePerspective?
        }

        var rows: [Int: Builder] = [:]
        for entry in entries {
            var row = rows[entry.record.fullMoveNumber] ?? Builder()
            if entry.record.side == .white {
                row.whiteSAN = entry.displayedSAN
                if entry.isCurrent { row.activeSide = .white }
            } else {
                row.blackSAN = entry.displayedSAN
                if entry.isCurrent { row.activeSide = .black }
            }
            rows[entry.record.fullMoveNumber] = row
        }

        return rows.keys.sorted().map { moveNumber in
            let row = rows[moveNumber]!
            return TrainingScoresheetRow(
                moveNumber: moveNumber,
                whiteSAN: row.whiteSAN,
                blackSAN: row.blackSAN,
                activeSide: row.activeSide
            )
        }
    }
}

private extension TrainingFeedback {
    var isAnswerReveal: Bool {
        if case .answerRevealed = self { return true }
        return false
    }
}
