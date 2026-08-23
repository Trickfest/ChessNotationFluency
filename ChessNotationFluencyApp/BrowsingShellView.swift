import SwiftUI

struct BrowsingShellView: View {
    @Bindable var model: FluencyPrototypeModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #if os(macOS)
    @Environment(\.openSettings) private var openSettings
    #endif
    @State private var regularColumnVisibility: NavigationSplitViewVisibility = .all

    private var usesCompactTabs: Bool {
        #if os(macOS)
        false
        #else
        horizontalSizeClass == .compact
        #endif
    }

    private var sidebarSelection: Binding<FluencyDestination?> {
        Binding(
            get: { model.selectedDestination },
            set: { destination in
                if let destination {
                    model.selectedDestination = destination
                }
            }
        )
    }

    var body: some View {
        Group {
            if usesCompactTabs {
                compactTabs
            } else {
                regularSidebar
            }
        }
        .sheet(isPresented: $model.isMobileSettingsPresented) {
            NavigationStack {
                PrototypeSettingsView(model: model)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") {
                                model.isMobileSettingsPresented = false
                            }
                        }
                    }
            }
        }
        .onChange(of: usesCompactTabs) { _, isCompact in
            if isCompact, model.selectedDestination == .settings {
                model.selectedDestination = .home
                model.isMobileSettingsPresented = true
            }
        }
        .onAppear {
            if usesCompactTabs, model.selectedDestination == .settings {
                model.selectedDestination = .home
                model.isMobileSettingsPresented = true
            }
        }
    }

    private var compactTabs: some View {
        TabView(selection: $model.selectedDestination) {
            NavigationStack {
                HomeView(model: model)
                    .compactRootToolbar(model: model)
            }
            .tabItem { Label("Home", systemImage: FluencyDestination.home.symbol) }
            .tag(FluencyDestination.home)

            NavigationStack {
                PracticeConfigurationView(model: model)
                    .compactRootToolbar(model: model)
            }
            .tabItem { Label("Practice", systemImage: FluencyDestination.practice.symbol) }
            .tag(FluencyDestination.practice)

            NavigationStack {
                ProgressPreviewView(model: model)
                    .compactRootToolbar(model: model)
            }
            .tabItem { Label("Progress", systemImage: FluencyDestination.progress.symbol) }
            .tag(FluencyDestination.progress)

            NavigationStack {
                LibraryPreviewView(model: model)
                    .compactRootToolbar(model: model, showsImport: true)
            }
            .tabItem { Label("Library", systemImage: FluencyDestination.library.symbol) }
            .tag(FluencyDestination.library)
        }
        .accessibilityIdentifier("compact-tab-shell")
    }

    private var regularSidebar: some View {
        NavigationSplitView(columnVisibility: $regularColumnVisibility) {
            List(selection: sidebarSelection) {
                Section {
                    ForEach(FluencyDestination.allCases.filter { $0 != .settings }) { destination in
                        Label(destination.title, systemImage: destination.symbol)
                            .tag(destination)
                    }
                }

                #if os(macOS)
                Section {
                    Button {
                        openSettings()
                    } label: {
                        Label(FluencyDestination.settings.title, systemImage: FluencyDestination.settings.symbol)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("sidebar-settings")
                }
                #else
                Section {
                    Label(FluencyDestination.settings.title, systemImage: FluencyDestination.settings.symbol)
                        .tag(FluencyDestination.settings)
                }
                #endif
            }
            .navigationTitle("Fluency")
            .mainSidebarColumnWidth()
            .accessibilityIdentifier("regular-sidebar")
        } detail: {
            NavigationStack {
                destinationView
                    .toolbar {
                        ToolbarItem(placement: .automatic) {
                            FixtureBadge(action: model.showDesignBrowser)
                        }

                        if model.selectedDestination == .library {
                            ToolbarItem(placement: .primaryAction) {
                                Button("Import PGN", systemImage: "square.and.arrow.down") {
                                    model.presentImportPGNExplanation()
                                }
                                .disabled(!model.isPGNImportUnlocked)
                                .help(model.pgnImportAvailabilityDescription)
                            }
                        }
                    }
            }
        }
        .navigationSplitViewStyle(.balanced)
    }

    @ViewBuilder
    private var destinationView: some View {
        switch model.selectedDestination {
        case .home:
            HomeView(model: model)
        case .practice:
            PracticeConfigurationView(model: model)
        case .progress:
            ProgressPreviewView(model: model)
        case .library:
            LibraryPreviewView(model: model)
        case .settings:
            PrototypeSettingsView(model: model)
        }
    }
}

private extension View {
    @ViewBuilder
    func mainSidebarColumnWidth() -> some View {
        #if os(macOS)
        navigationSplitViewColumnWidth(min: 180, ideal: 220, max: 260)
        #else
        navigationSplitViewColumnWidth(320)
        #endif
    }

    func compactRootToolbar(model: FluencyPrototypeModel, showsImport: Bool = false) -> some View {
        toolbar {
            ToolbarItem(placement: .navigation) {
                FixtureBadge(action: model.showDesignBrowser)
            }

            if showsImport {
                ToolbarItem(placement: .primaryAction) {
                    Button("Import PGN", systemImage: "square.and.arrow.down") {
                        model.presentImportPGNExplanation()
                    }
                    .disabled(!model.isPGNImportUnlocked)
                    .help(model.pgnImportAvailabilityDescription)
                }
            }

            ToolbarItem(placement: .primaryAction) {
                Button("Settings", systemImage: "gearshape") {
                    model.isMobileSettingsPresented = true
                }
            }
        }
    }
}
