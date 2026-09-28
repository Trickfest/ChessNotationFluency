import SwiftUI

#if os(macOS)
import AppKit
#endif

@main
struct ChessNotationFluencyApp: App {
    @State private var prototype = FluencyPrototypeModel()
    @AppStorage(AppDisplayPreferenceKeys.appearance) private var appearance: AppAppearance = .system

    private var effectiveColorScheme: ColorScheme? {
        #if DEBUG
        if prototype.isUsingDesignFixtures,
           let designOverride = prototype.designColorScheme.preferredColorScheme {
            return designOverride
        }
        #endif
        return appearance.colorScheme
    }

    var body: some Scene {
        #if os(macOS)
        Window("Chess Notation Fluency", id: "main") {
            AppFoundationView(model: prototype, preferredColorScheme: effectiveColorScheme)
                .preferredColorScheme(effectiveColorScheme)
        }
        .defaultSize(width: 1180, height: 780)
        .commands {
            ChessNotationFluencyCommands(model: prototype)
        }
        #else
        WindowGroup {
            AppFoundationView(model: prototype, preferredColorScheme: effectiveColorScheme)
                .preferredColorScheme(effectiveColorScheme)
        }
        #endif
    }
}

#if os(macOS)
private struct ChessNotationFluencyCommands: Commands {
    let model: FluencyPrototypeModel
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandGroup(replacing: .appInfo) {
            Button("About Chess Notation Fluency") {
                NSApplication.shared.orderFrontStandardAboutPanel(options: [
                    .credits: NSAttributedString(
                        string: "Built with SwiftChessTools. Training catalog curated from the Lichess open game database."
                    )
                ])
            }
        }

        CommandGroup(replacing: .appSettings) {
            Button("Settings…") {
                openMainWindow()
                model.selectedDestination = .settings
            }
            .keyboardShortcut(",", modifiers: .command)
            .disabled(model.journey != .browsing)
        }

        CommandGroup(replacing: .newItem) {
            Button("Import PGN…") {
                openMainWindow()
                model.presentImportPGN()
            }
            .keyboardShortcut("i", modifiers: [.command, .shift])
            .disabled(!model.isPGNImportUnlocked)

        }

        CommandMenu("Practice") {
            Button("Start Practice") {
                openMainWindow()
                model.startRememberedPractice()
            }
            .keyboardShortcut("p", modifiers: [.command, .shift])
            .disabled(!model.hasProfile || model.journey != .browsing)

            Button("Configure Practice…") {
                openMainWindow()
                model.configurePractice()
            }
            .disabled(!model.hasProfile || model.journey != .browsing)

            Divider()

            Button(model.isPausePresented ? "Resume Practice" : "Pause Practice") {
                if model.isPausePresented {
                    model.resume()
                } else {
                    model.pause()
                }
            }
            .keyboardShortcut(.escape, modifiers: [])
            .disabled(model.journey != .training)

            Button("End Practice…") {
                model.pause()
            }
            .disabled(model.journey != .training)

            Button("Game Info") {
                openMainWindow()
                model.isGameInfoPresented = true
            }
            .keyboardShortcut("i", modifiers: .command)
            .disabled(model.journey == .browsing)

            Divider()

            Button("Replay Move") {
                openMainWindow()
                model.replayLiveMove()
            }
            .keyboardShortcut("r", modifiers: .command)
            .disabled(!model.canReplayLiveMove || model.isReplayingLiveMove)

            Button(model.liveRevealActionTitle) {
                openMainWindow()
                model.revealLiveAnswer()
            }
            .disabled(!model.canRevealLiveAnswer || model.isReplayingLiveMove)

            Divider()

            Button(model.isKeypadVisible ? "Hide Keypad" : "Show Keypad") {
                model.toggleKeypad()
            }
            .disabled(
                model.journey != .training
                    || model.direction != .boardToSAN
                    || model.answerMethod != .type
            )
        }

        CommandMenu("Go") {
            destinationButton(.home, shortcut: "1")
            destinationButton(.practice, shortcut: "2")
            destinationButton(.progress, shortcut: "3")
            destinationButton(.library, shortcut: "4")
            destinationButton(.settings, shortcut: "5")
        }

        #if DEBUG
        CommandMenu("Design") {
            Button("State Browser…") {
                model.showDesignBrowser()
            }
            .keyboardShortcut("d", modifiers: [.command, .shift])

            Divider()

            Button("Previous State") {
                model.selectPreviousDesignScenario()
            }

            Button("Next State") {
                model.selectNextDesignScenario()
            }
        }
        #endif
    }

    private func destinationButton(_ destination: FluencyDestination, shortcut: KeyEquivalent) -> some View {
        Button(destination.title) {
            openMainWindow()
            model.selectedDestination = destination
        }
        .keyboardShortcut(shortcut, modifiers: .command)
        // Keep these commands available even when macOS restores the app with
        // its single main window closed. Opening Home must be able to create
        // that window so profile resolution can begin.
        .disabled(model.journey != .browsing)
    }

    private func openMainWindow() {
        openWindow(id: "main")
    }
}
#endif
