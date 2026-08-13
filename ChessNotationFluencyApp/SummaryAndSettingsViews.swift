import SwiftUI

struct SessionSummaryView: View {
    @Bindable var model: FluencyPrototypeModel
    let endedEarly: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 26) {
                    Image(systemName: endedEarly ? "flag.checkered" : "checkmark.circle.fill")
                        .font(.system(size: 52))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.tint)

                    VStack(spacing: 8) {
                        Text(endedEarly ? "Practice saved" : "Three moves complete")
                            .font(.largeTitle.bold())
                            .multilineTextAlignment(.center)
                            .accessibilityIdentifier("summary-title")
                        Text(endedEarly ? "A short session still counts." : "A focused minute, well spent.")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                    }

                    FluencySection("This session") {
                        AdaptiveMetricRow(metrics: [
                            FluencyMetricValue(endedEarly ? "2" : "3", label: "Moves"),
                            FluencyMetricValue(endedEarly ? "1" : "2", label: "First try"),
                            FluencyMetricValue("4.2s", label: "Median"),
                        ])
                    }
                    .frame(maxWidth: 560)

                    VStack(spacing: 10) {
                        Button("Done") {
                            model.finishSummary()
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .frame(maxWidth: 420)
                        .accessibilityIdentifier("summary-done")

                        Button("Practice Again") {
                            model.startPractice()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                        .frame(maxWidth: 420)

                        Button("View Progress") {
                            model.showProgress()
                        }
                        .buttonStyle(.plain)
                    }

                    Text("All values shown here are fixed design fixtures.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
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
            GameInfoPreviewView()
        }
    }
}

struct PrototypeSettingsView: View {
    @Bindable var model: FluencyPrototypeModel

    var body: some View {
        Form {
            Section("Profile & Storage") {
                LabeledContent("Active profile", value: "Mark’s Fluency Profile")
                LabeledContent("Location", value: model.profileLocation.rawValue)

                Button("Manage Fluency Profile…") {
                    model.isProfileManagementPresented = true
                }
            }

            Section("About") {
                LabeledContent("Version", value: "Design Prototype")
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
                Text("No settings or profile changes are saved in this design checkpoint.")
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
