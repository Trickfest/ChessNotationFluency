import SwiftUI

struct FluencySettingsView: View {
    @Bindable var model: FluencyAppModel
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage(AppDisplayPreferenceKeys.appearance) private var appearance: AppAppearance = .system
    @AppStorage(AppDisplayPreferenceKeys.boardCoordinates) private var coordinateDisplay: BoardCoordinateDisplay = .outside
    @State private var isResetStatisticsConfirmationPresented = false
    private let buildIdentity = ApplicationBuildIdentity.current

    var body: some View {
        Form {
            Section {
                if let catalog = model.trainingCatalog {
                    LabeledContent("Included games", value: catalog.games.count.formatted())
                        .accessibilityIdentifier("settings-included-game-count")
                }
                Text("The included catalog is available offline. Add your own games with Import PGN in the Library.")
                    .font(.footnote)
                    .foregroundStyle(.primary)
            } header: {
                settingsSectionHeader("Game Library")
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
    let model: FluencyAppModel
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

            Section("Play & Record") {
                Text("Maia-3 plays by notation. Stockfish provides optional position scores. Both run on this device.")
                NavigationLink("Licenses & Source") {
                    LicenseNoticesView()
                }
                .accessibilityIdentifier("open-license-notices")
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
                Text("Practice choices, exercise history, and imported games stay in app-managed local storage or your private iCloud storage. Chess Notation Fluency has no advertising, analytics, or developer account system.")
                    .fixedSize(horizontal: false, vertical: true)

                Text("Your Play & Record game stays on this device. Save to Library makes a separate copy that may sync via iCloud. Export PGN writes to a location you choose.")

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
