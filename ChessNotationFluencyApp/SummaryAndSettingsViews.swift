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
                        Text(endedEarly ? "A short session still counts." : "A focused minute, well spent.")
                            .font(.title3)
                            .foregroundStyle(.primary)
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
            GameInfoPreviewView(catalogGame: model.activeCatalogGame)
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

struct PrototypeSettingsView: View {
    @Bindable var model: FluencyPrototypeModel
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage(AppDisplayPreferenceKeys.appearance) private var appearance: AppAppearance = .system
    @AppStorage(AppDisplayPreferenceKeys.boardCoordinates) private var coordinateDisplay: BoardCoordinateDisplay = .outside
    @State private var isResetStatisticsConfirmationPresented = false
    private let buildIdentity = ApplicationBuildIdentity.current

    var body: some View {
        Form {
            Section {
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
                        .foregroundStyle(.primary)

                    if model.fullGameLibraryStore.canRetryAvailability {
                        Button {
                            Task { await model.fullGameLibraryStore.retryAvailability() }
                        } label: {
                            Text("Try Again")
                        }
                        .fluencySecondaryButtonStyle()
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
                        .fluencyProminentButtonStyle()
                        .disabled(!model.fullGameLibraryStore.canPurchase)
                        .accessibilityIdentifier("purchase-full-game-library")
                    }
                }

                Button {
                    Task { await model.fullGameLibraryStore.restorePurchases() }
                } label: {
                    Text("Restore Purchases")
                }
                .fluencySecondaryButtonStyle()
                .disabled(model.fullGameLibraryStore.isWorking)
                .accessibilityIdentifier("restore-full-game-library")
            } header: {
                settingsSectionHeader("Full Game Library")
            }

            Section {
                if model.isUsingDesignFixtures {
                    LabeledContent("Location", value: model.profileLocation.rawValue)
                        .font(.body)
                } else {
                    LabeledContent("Location", value: model.profileStorageDescription)
                        .font(.body)
                    LabeledContent(
                        "Practice history",
                        value: "\(model.activeProfile.statistics.completedExerciseCount) exercises"
                    )
                    LabeledContent(
                        "Recent sessions",
                        value: "\(model.activeProfile.recentSessions.count)"
                    )
                    Text(model.profileStorageDetail)
                        .font(.footnote)
                        .foregroundStyle(.primary)
                }
            } header: {
                settingsSectionHeader("Storage")
            }

            Section {
                Picker("Appearance", selection: $appearance) {
                    ForEach(AppAppearance.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .accessibilityIdentifier("appearance-preference")

                Picker("Board Coordinates", selection: $coordinateDisplay) {
                    ForEach(BoardCoordinateDisplay.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .accessibilityIdentifier("board-coordinates-preference")

                Text("These display choices are saved on this device, not synchronized through iCloud.")
                    .font(.footnote)
                    .foregroundStyle(.primary)
            } header: {
                settingsSectionHeader("Display")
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
                .foregroundStyle(destructiveActionColor)
                .accessibilityIdentifier("reset-statistics-action")
                .modifier(
                    ResetStatisticsConfirmationModifier(
                        model: model,
                        isPresented: $isResetStatisticsConfirmationPresented
                    )
                )

                Text(model.resetStatisticsAvailabilityDetail)
                    .font(.body)
                    .foregroundStyle(.primary)
            } header: {
                settingsSectionHeader("Practice Data")
            }

            Section {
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
                    PrivacySettingsView()
                }

                Link("Support", destination: AppWebsite.supportURL)
                    .accessibilityIdentifier("support-link")
            } header: {
                settingsSectionHeader("About")
            }

            Section {
                Text(model.isUsingDesignFixtures
                    ? "Practice and profile changes are not saved in this design checkpoint. Display choices are saved on this device."
                    : "Practice choices, detailed exercise history, and recent sessions are saved after each completed exercise. Display choices are saved on this device. There is no profile file to manage manually.")
                    .font(.footnote)
                    .foregroundStyle(.primary)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Settings")
        .accessibilityIdentifier("settings-root")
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

    private func settingsSectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.headline)
            .foregroundColor(.primary)
            .accessibilityAddTraits(.isHeader)
    }

    private var destructiveActionColor: Color {
        // The system destructive red is slightly below the text-contrast
        // threshold on the light grouped Form. Keep the destructive meaning,
        // but use a shade that remains legible in either appearance.
        colorScheme == .dark
            ? Color(red: 1, green: 0.42, blue: 0.38)
            : Color(red: 0.68, green: 0, blue: 0)
    }
}

private struct ResetStatisticsConfirmationModifier: ViewModifier {
    let model: FluencyPrototypeModel
    @Binding var isPresented: Bool

    private var title: String {
        "Reset statistics for “\(model.isUsingDesignFixtures ? "Fluency Profile" : model.activeProfile.displayName)”?"
    }

    func body(content: Content) -> some View {
        #if os(iOS)
        // iPad presents confirmationDialog's Cancel as an implicit popover
        // dismissal. An alert keeps the destructive action and an explicit,
        // accessible Cancel visible on both mobile form factors.
        content.alert(title, isPresented: $isPresented) {
            actions
        } message: {
            message
        }
        #else
        content.confirmationDialog(
            title,
            isPresented: $isPresented,
            titleVisibility: .visible
        ) {
            actions
        } message: {
            message
        }
        #endif
    }

    @ViewBuilder
    private var actions: some View {
        Button("Reset Statistics", role: .destructive) {
            Task { await model.resetStatistics() }
        }
        Button("Cancel", role: .cancel) {}
    }

    private var message: some View {
        Text(model.isUsingDesignFixtures
            ? "This permanently deletes all practice history and statistics in this profile. Your profile, games, and practice choices are kept. This can’t be undone. This design fixture does not delete data."
            : "This permanently deletes all practice history and statistics in this profile. Your profile, games, and practice choices are kept. This can’t be undone.")
    }
}

private struct ThirdPartyAcknowledgementsView: View {
    var body: some View {
        List {
            Section("Lichess game database") {
                Text("The bundled training catalog was curated from the Lichess open game database. A monthly donation is also made to support Lichess.")
                    .fixedSize(horizontal: false, vertical: true)

                Text("Lichess database exports are released under the Creative Commons CC0 1.0 Universal public-domain dedication.")
                    .fixedSize(horizontal: false, vertical: true)

                Link("Lichess open database", destination: URL(string: "https://database.lichess.org/")!)
                Link("CC0 1.0 Universal", destination: URL(string: "https://creativecommons.org/publicdomain/zero/1.0/")!)
                Link("Support Lichess", destination: URL(string: "https://lichess.org/patron")!)
            }

            Section("SwiftChessTools") {
                Text("Chess Notation Fluency uses SwiftChessTools for chess rules, notation, and its interactive chessboard.")
                    .fixedSize(horizontal: false, vertical: true)

                Link("Swift Package Index", destination: URL(string: "https://swiftpackageindex.com/Trickfest/SwiftChessTools")!)
                Link("GitHub repository", destination: URL(string: "https://github.com/Trickfest/SwiftChessTools")!)
            }

            Section {
                Text("Chess Notation Fluency is not affiliated with or endorsed by Lichess.")
                    .font(.footnote)
                    .foregroundStyle(.primary)
            }
        }
        .accessibilityIdentifier("acknowledgements-root")
        .navigationTitle("Acknowledgements")
    }
}

private struct PrivacySettingsView: View {
    var body: some View {
        List {
            Section {
                Text("Practice choices, exercise history, and imported games stay in app-managed local storage or your private iCloud storage. Purchases are processed by Apple. Chess Notation Fluency has no advertising, analytics, or developer account system.")
                    .fixedSize(horizontal: false, vertical: true)

                Link("View Privacy Policy", destination: AppWebsite.privacyPolicyURL)
                    .accessibilityIdentifier("privacy-policy-link")
            }
        }
        .navigationTitle("Privacy")
        .accessibilityIdentifier("privacy-root")
    }
}

private enum AppWebsite {
    static let privacyPolicyURL = URL(
        string: "https://www.marktharris.com/apps/chess-notation-fluency/privacy/"
    )!
    static let supportURL = URL(
        string: "https://www.marktharris.com/apps/chess-notation-fluency/support/"
    )!
}
