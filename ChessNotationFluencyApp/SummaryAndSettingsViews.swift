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
                        Text("This summary covers the current in-memory session. Profile history is added in the next implementation milestone.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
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
            Section("Profile & Storage") {
                if model.isUsingDesignFixtures {
                    LabeledContent("Active profile", value: "Mark’s Fluency Profile")
                    LabeledContent("Location", value: model.profileLocation.rawValue)
                } else {
                    LabeledContent("Practice history", value: "Not configured")
                    Text("Fluency Profile storage is implemented in the next milestone. Current practice remains in memory only.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Button("Manage Fluency Profile…") {
                    model.isProfileManagementPresented = true
                }
                .disabled(!model.isUsingDesignFixtures)
            }

            Section {
                Button("Reset Statistics…", role: .destructive) {
                    isResetStatisticsConfirmationPresented = true
                }
                .disabled(!model.isUsingDesignFixtures)
                .accessibilityIdentifier("reset-statistics-action")
            } header: {
                Text("Practice Data")
            } footer: {
                Text(model.isUsingDesignFixtures
                    ? "This fixture previews the future active-profile reset. It does not delete data."
                    : "Reset becomes available after profile-backed practice history is implemented.")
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
                    Text("Third-party acknowledgements will be presented here.")
                        .padding()
                }
                NavigationLink("Privacy") {
                    Text("Practice remains local to your chosen profile document.")
                        .padding()
                }
            }

            Section {
                Text(model.isUsingDesignFixtures
                    ? "No settings or profile changes are saved in this design checkpoint."
                    : "Practice choices are remembered on this device; profile and statistics storage are not active yet.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Settings")
        .accessibilityIdentifier("settings-root")
        .sheet(isPresented: $model.isProfileManagementPresented) {
            ProfileManagementPreviewView(model: model)
        }
        .confirmationDialog(
            "Reset statistics for “Mark’s Fluency Profile”?",
            isPresented: $isResetStatisticsConfirmationPresented,
            titleVisibility: .visible
        ) {
            Button("Reset Statistics", role: .destructive) {}
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently deletes all practice history and statistics in this profile. Your profile, games, and practice choices are kept. This can’t be undone. This design fixture does not delete data.")
        }
    }
}

struct ProfileManagementPreviewView: View {
    @Bindable var model: FluencyPrototypeModel
    @Environment(\.dismiss) private var dismiss
    @State private var isMoveConfirmationPresented = false

    var body: some View {
        NavigationStack {
            List {
                Section("Active profile") {
                    LabeledContent("Name", value: "Mark’s Fluency Profile")
                    LabeledContent("Location", value: model.profileLocation.rawValue)
                }

                Section {
                    Button("Choose Existing Profile…") {}
                    Button(
                        model.profileLocation == .local
                            ? "Move to iCloud Drive…"
                            : "Move Profile…"
                    ) {
                        isMoveConfirmationPresented = true
                    }
                } footer: {
                    Text(
                        model.profileLocation == .local
                            ? "Moving this profile to iCloud Drive will make one history available to your iPhone, iPad, and Mac. No file operation occurs in this fixture."
                            : "Profile selection and coordinated file moves are not implemented in this design fixture."
                    )
                }
            }
            .navigationTitle("Profile & Storage")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 390, minHeight: 400)
        #else
        .presentationDetents([.medium, .large])
        #endif
        .confirmationDialog(
            "Move Mark’s Fluency Profile?",
            isPresented: $isMoveConfirmationPresented,
            titleVisibility: .visible
        ) {
            Button("Preview Move") {}
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Completed practice history stays together in one profile document. This design action does not move a file.")
        }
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
