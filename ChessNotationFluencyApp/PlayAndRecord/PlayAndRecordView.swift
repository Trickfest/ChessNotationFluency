import SwiftUI

/// This is a focused journey, like Practice. The app shell owns the single
/// controller across navigation, resizing, and scene activation.
struct PlayAndRecordView: View {
    let model: PlayController
    let onExit: () -> Void
    let onSaveToLibrary: (String) async throws -> String
    @State private var confirmSetAside = false
    @State private var startingNew = false
    @Environment(\.colorScheme) private var colorScheme
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    #endif

    var body: some View {
        NavigationStack {
            Group {
                if model.playing, let game = model.sheet {
                    ScoresheetScreen(model: model, game: game, onSaveToLibrary: onSaveToLibrary)
                        .id(game.revision.id)
                } else {
                    setup
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                if startingNew {
                                    Button("Cancel", role: .cancel) { startingNew = false }
                                        .disabled(model.busy)
                                        .accessibilityIdentifier("game-cancel-new")
                                } else if model.sheet?.paused != true {
                                    Button("Home", systemImage: "chevron.backward", action: onExit)
                                        .labelStyle(.titleAndIcon)
                                        .disabled(model.saving || model.failedSave || model.replacing)
                                        .accessibilityIdentifier("game-home")
                                }
                            }
                        }
                }
            }
            .navigationTitle(title)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
        }
        .tint(colorScheme == .dark ? FluencyDesign.accent : FluencyDesign.prominentActionTint)
        .onChange(of: model.sheet?.revision.id) { _, _ in startingNew = false }
        .alert(model.confirmationTitle, isPresented: Binding(
            get: { model.replacing }, set: { _ in }
        )) {
            Button("Cancel", role: .cancel) { model.confirmChange(false) }
            Button(model.confirmationAction, role: .destructive) { model.confirmChange(true) }
                .accessibilityIdentifier("game-confirm")
        } message: {
            Text(model.confirmation ?? "")
        }
        .alert("Couldn’t save this change", isPresented: Binding(
            get: { model.failedSave }, set: { _ in }
        )) {
            if model.staleSave {
                Button("Discard and Reload Saved Game", role: .destructive, action: model.discard)
            } else {
                Button("Retry Save", action: model.retrySave)
                Button(model.editor == nil ? "Discard Change" : "Keep Editing", role: .cancel, action: model.discard)
            }
        } message: {
            Text(model.error ?? "The last saved position is unchanged.")
        }
    }

    private var title: String {
        guard model.playing, let game = model.sheet else {
            if startingNew { return "New Game" }
            if model.sheet?.paused == true { return "Game Paused" }
            return "Play & Record"
        }
        if let editor = model.editor { return editor.title }
        if model.reviewPly != nil { return game.mode == .record ? "Review Move" : "Verify Position" }
        if game.finished { return "Game Result" }
        if game.mode == .record { return "Record a Game" }
        #if os(iOS)
        if horizontalSizeClass == .compact && verticalSizeClass != .compact { return "Play Otter" }
        #endif
        return "Play Against Otter"
    }

    @ViewBuilder private var setup: some View {
        switch model.loadState {
        case .ready:
            if let game = model.sheet, !startingNew {
                SavedGameScreen(model: model, game: game, onNew: { startingNew = true }, onExit: onExit)
                    .disabled(model.busy)
            } else {
                ScoresheetSetup(model: model).disabled(model.busy)
            }
        case .loading:
            ProgressView("Opening local game…")
        case .newer:
            ContentUnavailableView(
                "Update needed", systemImage: "arrow.down.app",
                description: Text("This game was saved by a newer version of Chess Notation Fluency. Your moves are unchanged.")
            )
        case .failed(let message):
            ContentUnavailableView {
                Label("Couldn’t open the saved game", systemImage: "exclamationmark.triangle")
            } description: {
                Text(message)
            } actions: {
                Button("Try Again") { Task { await model.load() } }
                    .fluencyProminentButtonStyle()
            }
        case .damaged(let canRecover):
            ContentUnavailableView {
                Label("Can’t read the saved game", systemImage: "exclamationmark.triangle")
            } description: {
                Text("The original file will be set aside on this device.")
            } actions: {
                if canRecover {
                    Button("Recover Previous Save") { model.recover(useBackup: true) }
                        .fluencyProminentButtonStyle()
                }
                Button("Set Aside Game…", role: .destructive) { confirmSetAside = true }
                    .confirmationDialog("Start with an empty scoresheet?", isPresented: $confirmSetAside,
                                        titleVisibility: .visible) {
                        Button("Set Aside Game", role: .destructive) { model.recover(useBackup: false) }
                        Button("Cancel", role: .cancel) {}
                    }
            }
        }
    }
}
