import SwiftUI

/// Pause has already committed the game. Opening setup is reversible
/// until the user confirms the replacement and that save succeeds.
struct SavedGameScreen: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.colorScheme) private var colorScheme
    let model: PlayController
    let game: GameSheet
    let onNew: () -> Void
    let onExit: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FluencyDesign.sectionSpacing) {
                FluencySection {
                    Label("Saved on this device", systemImage: "internaldrive")
                        .font(.subheadline)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(game.mode == .record ? "Recorded game" : "Otter · \(game.mode.title)")
                            .font(.title2.bold())
                            .accessibilityAddTraits(.isHeader)
                        Text(game.resultLabel)
                            .font(.headline)
                        if let last = game.line.moveRecords.last {
                            SANAccessibility.phrase(
                                prefix: "Last move: \(last.fullMoveNumber)\(last.side == .white ? "." : "…") ",
                                san: last.san
                            )
                            .font(.body.monospaced())
                            .accessibilityIdentifier("game-saved-move")
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    Button(action: model.resume) {
                        let title = game.finished ? "View Result" : "Resume Game"
                        if typeSize.isAccessibilitySize {
                            Text(title)
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                        } else {
                            PrimaryActionLabel(title, symbol: game.finished ? "flag.checkered" : "play.fill")
                        }
                    }
                    .fluencyProminentButtonStyle()
                    .accessibilityIdentifier("game-resume")
                    if game.paused {
                        Button(action: onExit) {
                            Label("Save & Exit", systemImage: "house")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                        .accessibilityHint("Returns home and keeps this game on this device.")
                        .accessibilityIdentifier("game-save-exit")
                    }
                }

                Button(action: onNew) {
                    Label("New Game", systemImage: "plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .accessibilityHint("Opens setup without replacing your saved game.")
                .accessibilityIdentifier("game-new")

                Button(role: .destructive, action: model.abandon) {
                    Label(game.finished ? "Remove Saved Game…" : "Abandon Game…", systemImage: "trash")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderless)
                .foregroundStyle(FluencyDesign.destructiveActionColor(in: colorScheme))
                .accessibilityIdentifier("game-abandon")
            }
            .frame(maxWidth: 530)
            .padding(FluencyDesign.pagePadding)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
    }
}
