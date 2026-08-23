import SwiftUI

struct SessionSummaryView: View {
    @Bindable var model: FluencyPrototypeModel
    let endedEarly: Bool

    private var completedMoveCount: Int {
        model.isUsingDesignFixtures ? (endedEarly ? 2 : 3) : model.completedLiveResults.count
    }

    private var completedRounds: Int {
        model.isUsingDesignFixtures ? (endedEarly ? 2 : 3) : model.completedRoundCount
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

                    VStack(spacing: 8) {
                        Text(endedEarly
                            ? "Practice ended"
                            : (model.completedSessionWasFullGame
                                ? "Full game complete"
                                : "\(completedRounds) rounds complete"))
                            .font(.largeTitle.bold())
                            .multilineTextAlignment(.center)
                            .accessibilityIdentifier("summary-title")
                        Text(endedEarly ? "A short session still counts." : "A focused minute, well spent.")
                            .font(.title3)
                            .foregroundStyle(.secondary)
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
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("session-direction-breakdown")
                    }

                    VStack(spacing: 10) {
                        Button {
                            model.finishSummary()
                        } label: {
                            Text("Done")
                                .frame(maxWidth: .infinity, minHeight: 22)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .accessibilityIdentifier("summary-done")

                        Button {
                            model.practiceAgain()
                        } label: {
                            Text("Practice Again")
                                .frame(maxWidth: .infinity, minHeight: 22)
                        }
                        .buttonStyle(.bordered)
                        .tint(FluencyDesign.accent)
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
                            .foregroundStyle(.secondary)
                    } else {
                        Text(savedProfileHistoryDescription)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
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
            GameInfoPreviewView(catalogGame: model.activeCatalogGame)
        }
    }
}

struct PrototypeSettingsView: View {
    @Bindable var model: FluencyPrototypeModel
    @State private var isResetStatisticsConfirmationPresented = false
    private let buildIdentity = ApplicationBuildIdentity.current

    var body: some View {
        Form {
            Section("Full Game Library") {
                LabeledContent(
                    "Access",
                    value: model.fullGameLibraryStore.statusDescription
                )

                if model.fullGameLibraryStore.isUnlocked {
                    Label(
                        "All \(model.trainingCatalog?.games.count ?? 0) games are available offline.",
                        systemImage: "checkmark.seal.fill"
                    )
                    .foregroundStyle(.tint)
                } else {
                    Text("The two starter games keep every practice option functional. Unlock the complete offline catalog for much greater variety.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    if model.fullGameLibraryStore.canRetryAvailability {
                        Button("Try Again") {
                            Task { await model.fullGameLibraryStore.retryAvailability() }
                        }
                        .accessibilityIdentifier("retry-full-game-library")
                    } else {
                        Button {
                            Task { await model.fullGameLibraryStore.purchase() }
                        } label: {
                            if let price = model.fullGameLibraryStore.displayPrice {
                                Text("Unlock Full Game Library · \(price)")
                            } else {
                                Text("Unlock Full Game Library")
                            }
                        }
                        .disabled(!model.fullGameLibraryStore.canPurchase)
                        .accessibilityIdentifier("purchase-full-game-library")
                    }
                }

                Button("Restore Purchases") {
                    Task { await model.fullGameLibraryStore.restorePurchases() }
                }
                .disabled(model.fullGameLibraryStore.isWorking)
                .accessibilityIdentifier("restore-full-game-library")
            }

            Section("Profile & Storage") {
                if model.isUsingDesignFixtures {
                    LabeledContent("Active profile", value: "Mark’s Fluency Profile")
                    LabeledContent("Location", value: model.profileLocation.rawValue)
                } else {
                    LabeledContent("Active profile", value: model.activeProfile.displayName)
                    LabeledContent("Location", value: model.profileStorageDescription)
                    LabeledContent(
                        "Practice history",
                        value: "\(model.activeProfile.statistics.completedExerciseCount) exercises"
                    )
                    LabeledContent(
                        "Recent sessions",
                        value: "\(model.activeProfile.recentSessions.count)"
                    )
                    LabeledContent(
                        "Profile format",
                        value: "Version \(model.activeProfile.schemaVersion)"
                    )
                    Text(model.profileStorageDetail)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            Section {
                Button(role: .destructive) {
                    isResetStatisticsConfirmationPresented = true
                } label: {
                    if model.isResettingStatistics {
                        Label("Resetting Statistics…", systemImage: "arrow.triangle.2.circlepath")
                    } else {
                        Text("Reset Statistics…")
                    }
                }
                .disabled(!model.canResetStatistics)
                .accessibilityIdentifier("reset-statistics-action")
            } header: {
                Text("Practice Data")
            } footer: {
                Text(model.resetStatisticsAvailabilityDetail)
            }

            Section("About") {
                LabeledContent("Version", value: buildIdentity.canonicalDescription)
                    .accessibilityIdentifier("about-version")

                if let development = buildIdentity.development {
                    LabeledContent("Development build") {
                        Text(development.fullDescription)
                            .monospacedDigit()
                            .textSelection(.enabled)
                    }
                    .accessibilityIdentifier("about-development-build")
                }

                NavigationLink("Acknowledgements") {
                    ThirdPartyAcknowledgementsView()
                }
                NavigationLink("Privacy") {
                    Text("Practice data stays in one app-managed Fluency Profile. It is stored privately in iCloud when available, or privately on this device when iCloud is disabled. The profile is not exposed in Files or Finder.")
                        .padding()
                }
            }

            Section {
                Text(model.isUsingDesignFixtures
                    ? "No settings or profile changes are saved in this design checkpoint."
                    : "Practice choices, detailed exercise history, and recent sessions are saved after each completed exercise. There is no profile file to manage manually.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Settings")
        .accessibilityIdentifier("settings-root")
        .confirmationDialog(
            "Reset statistics for “\(model.isUsingDesignFixtures ? "Mark’s Fluency Profile" : model.activeProfile.displayName)”?",
            isPresented: $isResetStatisticsConfirmationPresented,
            titleVisibility: .visible
        ) {
            Button("Reset Statistics", role: .destructive) {
                Task { await model.resetStatistics() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(model.isUsingDesignFixtures
                ? "This permanently deletes all practice history and statistics in this profile. Your profile, games, and practice choices are kept. This can’t be undone. This design fixture does not delete data."
                : "This permanently deletes all practice history and statistics in this profile. Your profile, games, and practice choices are kept. This can’t be undone.")
        }
        .alert(
            "Statistics Couldn’t Be Reset",
            isPresented: Binding(
                get: { model.resetStatisticsFailureMessage != nil },
                set: { if !$0 { model.clearResetStatisticsFailure() } }
            )
        ) {
            Button("Try Again") {
                model.retryResetStatistics()
            }
            Button("Cancel", role: .cancel) {
                model.clearResetStatisticsFailure()
            }
        } message: {
            Text(model.resetStatisticsFailureMessage ?? "No practice history was deleted.")
        }
    }
}

private struct ThirdPartyAcknowledgementsView: View {
    var body: some View {
        List {
            Section("Lichess game database") {
                Text("The bundled training catalog was curated from the Lichess open game database. Player names are omitted from the app's catalog, while source identifiers are retained privately for provenance and catalog maintenance.")
                    .fixedSize(horizontal: false, vertical: true)

                Text("Lichess database exports are released under the Creative Commons CC0 1.0 Universal public-domain dedication.")
                    .fixedSize(horizontal: false, vertical: true)

                Link("Lichess open database", destination: URL(string: "https://database.lichess.org/")!)
                Link("CC0 1.0 Universal", destination: URL(string: "https://creativecommons.org/publicdomain/zero/1.0/")!)
            }

            Section {
                Text("Chess Notation Fluency is not affiliated with or endorsed by Lichess.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Acknowledgements")
        .accessibilityIdentifier("acknowledgements-root")
    }
}

#if os(macOS)
struct MacSettingsSceneView: View {
    @Bindable var model: FluencyPrototypeModel

    var body: some View {
        TabView {
            NavigationStack {
                PrototypeSettingsView(model: model)
            }
            .tabItem { Label("General", systemImage: "gearshape") }
        }
        .frame(minWidth: 420, idealWidth: 560, minHeight: 420, idealHeight: 560)
    }
}
#endif
