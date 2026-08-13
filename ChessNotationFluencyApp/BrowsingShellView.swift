import SwiftUI

struct BrowsingShellView: View {
    @Bindable var model: FluencyPrototypeModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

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
        NavigationSplitView {
            List(selection: sidebarSelection) {
                Section {
                    ForEach(FluencyDestination.allCases.filter { $0 != .settings }) { destination in
                        Label(destination.title, systemImage: destination.symbol)
                            .tag(destination)
                    }
                }

                #if !os(macOS)
                Section {
                    Label(FluencyDestination.settings.title, systemImage: FluencyDestination.settings.symbol)
                        .tag(FluencyDestination.settings)
                }
                #endif
            }
            .navigationTitle("Fluency")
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
                                    model.isImportExplanationPresented = true
                                }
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
    func compactRootToolbar(model: FluencyPrototypeModel, showsImport: Bool = false) -> some View {
        toolbar {
            ToolbarItem(placement: .navigation) {
                FixtureBadge(action: model.showDesignBrowser)
            }

            if showsImport {
                ToolbarItem(placement: .primaryAction) {
                    Button("Import PGN", systemImage: "square.and.arrow.down") {
                        model.isImportExplanationPresented = true
                    }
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
