import ChessNotationFluencyCore
import SwiftUI

struct GameInfoView: View {
    @Environment(\.dismiss) private var dismiss
    let gameID: Int?
    let showsDismissButton: Bool
    let catalogGame: TrainingCatalogGame?
    let practiceConfigurationSummary: String?
    let onStartPractice: (() -> Void)?
    let onCustomizePractice: (() -> Void)?
    let onDeleteImportedGame: (() -> Void)?

    init(
        gameID: Int? = nil,
        showsDismissButton: Bool = true,
        catalogGame: TrainingCatalogGame? = nil,
        practiceConfigurationSummary: String? = nil,
        onStartPractice: (() -> Void)? = nil,
        onCustomizePractice: (() -> Void)? = nil,
        onDeleteImportedGame: (() -> Void)? = nil
    ) {
        self.gameID = gameID
        self.showsDismissButton = showsDismissButton
        self.catalogGame = catalogGame
        self.practiceConfigurationSummary = practiceConfigurationSummary
        self.onStartPractice = onStartPractice
        self.onCustomizePractice = onCustomizePractice
        self.onDeleteImportedGame = onDeleteImportedGame
    }

    private var game: GameFixture {
        GameFixture.game(withID: gameID)
    }

    var body: some View {
        Group {
            if showsDismissButton {
                contextualPresentation
            } else {
                gameInfoContent
            }
        }
        .overlay(alignment: .topLeading) {
            Text("Game Info")
                .font(.caption2)
                .frame(width: 1, height: 1)
                .opacity(0.01)
                .allowsHitTesting(false)
                .accessibilityIdentifier("game-info-root")
        }
    }

    private var contextualPresentation: some View {
        NavigationStack {
            gameInfoContent
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                            .accessibilityIdentifier("game-info-done")
                    }
                }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 440)
        #else
        .presentationDetents([.medium, .large])
        #endif
    }

    private var gameInfoContent: some View {
        List {
            if let catalogGame {
                Section(catalogGame.isImported ? "Players" : "Game") {
                    if catalogGame.isImported {
                        LabeledContent("White", value: catalogGame.white)
                        LabeledContent("Black", value: catalogGame.black)
                    } else {
                        LabeledContent("Catalog entry", value: catalogGame.gameNumberLabel)
                    }
                    if let rating = catalogGame.whiteRating {
                        LabeledContent("White rating", value: rating)
                    }
                    if let rating = catalogGame.blackRating {
                        LabeledContent("Black rating", value: rating)
                    }
                    LabeledContent("Result", value: catalogGame.result)
                }
            } else {
                Section("Players") {
                    LabeledContent("White", value: game.white)
                    LabeledContent("Black", value: game.black)
                    LabeledContent("Result", value: game.result)
                }
            }

            Section(catalogGame == nil ? "Game" : "Details") {
                LabeledContent("Event", value: catalogGame?.event ?? game.event)
                LabeledContent("Date", value: catalogGame?.date ?? game.date)
                LabeledContent("Opening", value: catalogGame?.opening ?? "Not listed")
                if let catalogGame {
                    LabeledContent("Time control", value: catalogGame.timeControl)
                } else {
                    LabeledContent("Source", value: game.source)
                }
            }

            if catalogGame?.isImported == true, let onDeleteImportedGame {
                Section {
                    Button("Delete Imported Game…", role: .destructive) {
                        onDeleteImportedGame()
                    }
                    .accessibilityIdentifier("delete-imported-game")
                }
            }

            Section("Notation coverage") {
                Text(catalogGame.map(catalogCoverageDescription) ?? game.coverageDetail)
                    .fixedSize(horizontal: false, vertical: true)
                if let catalogGame {
                    Text(catalogPhaseDescription(catalogGame))
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if catalogGame == nil {
                Section {
                    Text("All metadata on this screen is a design fixture.")
                        .font(.footnote)
                        .foregroundStyle(.primary)
                }
            }
        }
        .navigationTitle("Game Info")
        .safeAreaInset(edge: .bottom, spacing: 0) {
            practiceActions
        }
    }

    @ViewBuilder
    private var practiceActions: some View {
        if let practiceConfigurationSummary,
           let onStartPractice,
           let onCustomizePractice {
            VStack(spacing: 8) {
                Button(action: onStartPractice) {
                    PrimaryActionLabel(
                        "Practice This Game",
                        subtitle: practiceConfigurationSummary,
                        symbol: "play.fill"
                    )
                }
                .fluencyProminentButtonStyle()
                .controlSize(.large)
                .accessibilityIdentifier("practice-this-game")

                Button(action: onCustomizePractice) {
#if os(macOS)
                    Label("Customize…", systemImage: "slider.horizontal.3")
                        .font(.body.weight(.semibold))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
#else
                    Label("Customize…", systemImage: "slider.horizontal.3")
                        .font(.subheadline.weight(.semibold))
#endif
                }
                .buttonStyle(.plain)
                .foregroundStyle(.tint)
                .accessibilityIdentifier("customize-this-game")
            }
            .frame(maxWidth: 560)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(.bar)
            .overlay(alignment: .top) {
                Divider()
            }
        }
    }

    private func catalogCoverageDescription(_ game: TrainingCatalogGame) -> String {
        game.featureTags
            .map(\.rawValue)
            .sorted()
            .joined(separator: ", ")
    }

    private func catalogPhaseDescription(_ game: TrainingCatalogGame) -> String {
        let phases = Set(game.checkpoints.map(\.phase))
        let labels = [
            phases.contains(.opening) ? "Opening" : nil,
            phases.contains(.middlegame) ? "Middlegame" : nil,
            phases.contains(.endgame) ? "Endgame" : nil,
        ].compactMap { $0 }
        return "Practice starts: \(labels.joined(separator: ", "))"
    }
}
