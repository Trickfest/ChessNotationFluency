import SwiftUI

struct SessionSummaryView: View {
    @Bindable var model: FluencyPrototypeModel
    let endedEarly: Bool
    @AccessibilityFocusState private var isSummaryTitleFocused: Bool

    private var completedMoveCount: Int {
        model.isUsingDesignFixtures ? (endedEarly ? 2 : 3) : model.completedLiveResults.count
    }

    private var completedRounds: Int {
        model.isUsingDesignFixtures ? (endedEarly ? 2 : 3) : model.completedRoundCount
    }

    private var earlyExitProgress: String {
        let requestedRounds = model.isUsingDesignFixtures ? 3 : model.requestedRoundCount
        let requestedExercises = model.isUsingDesignFixtures ? 3 : model.requestedExerciseCount
        let rounds = requestedRounds == 1 ? "round" : "rounds"
        let exercises = requestedExercises == 1 ? "exercise" : "exercises"
        return "\(completedRounds) of \(requestedRounds) \(rounds) completed · \(completedMoveCount) of \(requestedExercises) \(exercises) completed"
    }

    private var firstTryCount: Int {
        model.isUsingDesignFixtures
            ? (endedEarly ? 1 : 2)
            : model.completedLiveResults.filter(\.firstAttemptWasCorrect).count
    }

    private var attemptCount: Int {
        model.isUsingDesignFixtures
            ? 3
            : model.completedLiveResults.reduce(0) { $0 + $1.attempts.count }
    }

    private var revealedCount: Int {
        model.isUsingDesignFixtures
            ? 0
            : model.completedLiveResults.filter(\.answerWasRevealed).count
    }

    private var summaryMetrics: [FluencyMetricValue] {
        [
            FluencyMetricValue("\(completedRounds)", label: "Rounds"),
            FluencyMetricValue("\(completedMoveCount)", label: "Exercises"),
            FluencyMetricValue("\(firstTryCount)", label: "First try"),
            FluencyMetricValue("\(attemptCount)", label: "Attempts"),
            FluencyMetricValue("\(revealedCount)", label: "Revealed"),
        ]
    }

    private var summaryAccessibilityValue: String {
        "\(completedRounds) rounds, \(completedMoveCount) exercises, \(firstTryCount) first try, \(attemptCount) attempts, \(revealedCount) revealed"
    }

    private var savedProfileHistoryDescription: String {
        let exerciseCount = model.activeProfile.statistics.completedExerciseCount
        let sessionCount = model.activeProfile.recentSessions.count
        let sessionLabel = sessionCount == 1 ? "session" : "sessions"
        return "Your Fluency Profile now contains \(exerciseCount) completed exercises across \(sessionCount) \(sessionLabel). This history has been saved."
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 26) {
                    Image(systemName: endedEarly ? "flag.checkered" : "checkmark.circle.fill")
                        .font(.system(size: 52))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)

                    VStack(spacing: 8) {
                        Text(endedEarly
                            ? "Practice ended"
                            : (model.completedSessionWasFullGame
                                ? "Full game complete"
                                : "\(completedRounds) rounds complete"))
                            .font(.largeTitle.bold())
                            .multilineTextAlignment(.center)
                            .accessibilityAddTraits(.isHeader)
                            .accessibilityFocused($isSummaryTitleFocused)
                            .accessibilityIdentifier("summary-title")
                        Text(endedEarly ? earlyExitProgress : "A focused minute, well spent.")
                            .font(.title3)
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.center)
                            .accessibilityIdentifier("summary-progress")
                    }

                    FluencySection("This session") {
                        AdaptiveMetricRow(metrics: summaryMetrics)
                    }
                    .frame(maxWidth: FluencyDesign.contentWidth)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Session summary metrics")
                    .accessibilityValue(summaryAccessibilityValue)
                    .accessibilityIdentifier("session-summary-metrics")

                    if let breakdown = model.completedDirectionBreakdown {
                        Text(breakdown)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.primary)
                            .accessibilityIdentifier("session-direction-breakdown")
                    }

                    VStack(spacing: 10) {
                        Button {
                            model.finishSummary()
                        } label: {
                            Text("Done")
                                .frame(maxWidth: .infinity, minHeight: 22)
                        }
                        .fluencyProminentButtonStyle()
                        .controlSize(.large)
                        .accessibilityIdentifier("summary-done")

                        Button {
                            model.practiceAgain()
                        } label: {
                            Text("Practice Again")
                                .frame(maxWidth: .infinity, minHeight: 22)
                        }
                        .fluencySecondaryButtonStyle()
                        .controlSize(.large)
                        .accessibilityIdentifier("summary-practice-again")

                        Button("View Progress") {
                            model.showProgress()
                        }
                        .buttonStyle(.plain)
                    }
                    .frame(maxWidth: 240)

                    if model.isUsingDesignFixtures {
                        Text("All values shown here are fixed design fixtures.")
                            .font(.footnote)
                            .foregroundStyle(.primary)
                    } else {
                        Text(savedProfileHistoryDescription)
                            .font(.footnote)
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.center)
                            .accessibilityIdentifier("profile-saved-history")
                    }
                }
                .padding(FluencyDesign.pagePadding)
                .frame(maxWidth: .infinity)
            }
            .navigationTitle("Session Summary")
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    FixtureBadge(action: model.showDesignBrowser)
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("Game Info", systemImage: "info.circle") {
                        model.isGameInfoPresented = true
                    }
                }
            }
        }
        .sheet(isPresented: $model.isGameInfoPresented) {
            GameInfoView(catalogGame: model.activeCatalogGame)
        }
        .task {
            // This replaces the training surface in place, so explicitly move
            // assistive focus to the useful result instead of leaving it on a
            // control from the previous screen.
            await Task.yield()
            isSummaryTitleFocused = true
        }
    }
}
