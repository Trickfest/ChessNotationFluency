import SwiftUI

struct ScoresheetSetup: View {
    let model: PlayController
    @State private var recording = false
    @State private var color: Side = .random
    @State private var settings: GameSettings
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.colorScheme) private var scheme

    init(model: PlayController) {
        self.model = model
        _settings = State(initialValue: GameSettings(otter: model.otterDefaults))
    }

    private enum Side: String, CaseIterable {
        case white = "White", black = "Black", random = "Random"

        // Resolve Random only on Start. The chosen side becomes part of the save.
        var resolved: GameMode {
            switch self {
            case .white: .white
            case .black: .black
            case .random: Bool.random() ? .white : .black
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FluencyDesign.sectionSpacing) {
                if let saved = model.sheet {
                    savedGame(saved)
                    Text("New game")
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                }

                VStack(alignment: .leading, spacing: 12) {
                    modeLayout {
                        modeChoice(false)
                        modeChoice(true)
                    }
                    Text(recording
                         ? "Record both players’ moves by notation or on the board. For casual games only, without engine assistance."
                         : "Use your own board or visualize the game. Enter your moves in notation and play Otter’s replies on your board.")
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                }

                ScoresheetOptions(settings: $settings, recording: recording) {
                    if !recording { chooseSide }
                }

                if let error = model.error, !model.failedSave {
                    FeedbackBanner(kind: .error, title: "Couldn’t start the game", message: error)
                }

                VStack(spacing: 10) {
                    Button {
                        if recording {
                            model.start(.record, settings: GameSettings(style: settings.style))
                        } else {
                            model.start(color.resolved, settings: settings)
                        }
                    } label: {
                        PrimaryActionLabel(recording ? "Start Recording" : "Start Game",
                                           symbol: recording ? "pencil.line" : "play.fill")
                    }
                    .fluencyProminentButtonStyle(tint: model.sheet == nil
                                                  ? FluencyDesign.prominentActionTint : FluencyDesign.secondaryActionTint)
                    .accessibilityIdentifier("game-start")

                    Label("One game autosaves on this device. Practice statistics stay separate.",
                          systemImage: "internaldrive")
                        .font(.footnote)
                        .foregroundStyle(Color.primary.opacity(0.72))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: 610)
            .padding(FluencyDesign.pagePadding)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    private var modeLayout: AnyLayout {
        typeSize >= .xxLarge
            ? AnyLayout(VStackLayout(spacing: 8))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 10))
    }

    private func modeChoice(_ recorder: Bool) -> some View {
        let selected = recording == recorder
        let tint = scheme == .dark ? FluencyDesign.accent : FluencyDesign.prominentActionTint
        let title = recorder ? "Record a Game" : "Play Against Otter"
        let shape = RoundedRectangle(cornerRadius: FluencyDesign.compactRadius)

        return Button {
            recording = recorder
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: recorder ? "pencil.line" : "cpu")
                    Spacer()
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                }
                .font(.title3.weight(.medium))
                .foregroundStyle(selected ? tint : .secondary)
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(tint.opacity(selected ? 0.12 : 0), in: shape)
            .background(.background.secondary, in: shape)
            .overlay {
                shape.stroke(selected ? tint : Color.secondary.opacity(0.25), lineWidth: selected ? 1.5 : 0.5)
            }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(recorder ? "game-mode-record" : "game-mode-otter")
    }

    @ViewBuilder private var chooseSide: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Play as").font(.headline).accessibilityAddTraits(.isHeader)
            if typeSize.isAccessibilitySize {
                sidePicker.pickerStyle(.menu)
            } else {
                sidePicker.pickerStyle(.segmented)
            }
        }
        Divider()
    }

    private var sidePicker: some View {
        Picker("Play as", selection: $color) {
            ForEach(Side.allCases, id: \.self) { side in
                Text(side.rawValue)
                    .tag(side)
                    .accessibilityIdentifier("game-side-\(side.rawValue.lowercased())")
            }
        }
        .labelsHidden()
        .accessibilityLabel("Play as")
        .accessibilityIdentifier("game-side")
    }

    private func savedGame(_ game: GameSheet) -> some View {
        FluencySection("Saved on this device") {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text(game.mode == .record ? "Recorded game" : "Otter · \(game.mode.title)")
                        .font(.title3.bold())
                    Text(game.resultLabel).font(.subheadline)
                }
                Spacer()
                Menu {
                    Button("Abandon Game…", role: .destructive, action: model.abandon)
                        .accessibilityIdentifier("game-abandon")
                } label: {
                    Label("Saved game actions", systemImage: "ellipsis.circle")
                        .labelStyle(.iconOnly)
                        .frame(minWidth: 36, minHeight: 36)
                }
                .accessibilityIdentifier("game-saved-menu")
            }
            Button(action: model.resume) {
                PrimaryActionLabel(game.finished ? "View Result" : "Resume Game",
                                   symbol: game.finished ? "flag.checkered" : "play.fill")
            }
            .fluencyProminentButtonStyle()
            .accessibilityIdentifier("game-resume")
        }
    }
}

/// Only the new-game form includes a side picker. Midgame changes cannot
/// change colors, and Otter changes apply on the player's turn.
struct ScoresheetOptions<Header: View>: View {
    @Binding var settings: GameSettings
    let recording: Bool
    var allowOtterChanges = true
    @ViewBuilder let header: () -> Header

    var body: some View {
        FluencySection {
            header()

            if !recording {
                VStack(alignment: .leading, spacing: 3) {
                    Stepper(value: $settings.otter.rating, in: OtterSettings.ratingRange, step: OtterSettings.ratingStep) {
                        Text("Otter rating: \(settings.otter.ratingLabel)")
                            .monospacedDigit()
                    }
                    .disabled(!allowOtterChanges)
                    .accessibilityLabel("Otter rating")
                    .accessibilityValue(settings.otter.ratingLabel)
                    .accessibilityIdentifier("game-rating")
                    Text(allowOtterChanges ? "Choose a range of human playing strength." : "Change Otter’s settings on your turn.")
                        .font(.footnote)
                        .foregroundStyle(Color.primary.opacity(0.72))
                }
                Divider()
                OtterAdvancedOptions(otter: $settings.otter, editable: allowOtterChanges)
                Divider()
                Toggle("Speak Otter’s moves", isOn: $settings.speech)
                    .accessibilityIdentifier("game-speech")
                Divider()
                LabeledContent("Arasan score") {
                    Picker("Arasan score", selection: $settings.score) {
                        ForEach(ScoreMode.allCases, id: \.self) { score in
                            Text(score.rawValue).tag(score)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .accessibilityIdentifier("game-score-mode")
                }
                Divider()
            }

            VStack(alignment: .leading, spacing: 5) {
                LabeledContent("Notation") {
                    Picker("Notation", selection: $settings.style) {
                        ForEach(EntryStyle.allCases, id: \.self) { style in
                            Text(style.rawValue).tag(style)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .accessibilityIdentifier("game-entry-style")
                }
                Text(settings.style == .relaxed
                     ? "You may omit check (+) or checkmate (#). All other notation must be exact."
                     : "Enter exact notation, including check (+) or checkmate (#).")
                    .font(.footnote)
                    .foregroundStyle(Color.primary.opacity(0.72))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private struct OtterAdvancedOptions: View {
    @Binding var otter: OtterSettings
    let editable: Bool

    var body: some View {
        DisclosureGroup("Advanced Options") {
            VStack(alignment: .leading, spacing: 12) {
                Toggle("Match Otter’s rating", isOn: $otter.matchRating)
                    .accessibilityIdentifier("game-match-rating")
                Stepper(value: $otter.opponentRating, in: OtterSettings.ratingRange, step: OtterSettings.ratingStep) {
                    Text("Your rating: \(otter.opponentRatingLabel)")
                        .monospacedDigit()
                }
                .disabled(otter.matchRating)
                .accessibilityLabel("Your rating")
                .accessibilityValue(otter.opponentRatingLabel)
                .accessibilityIdentifier("game-player-rating")
                Text("Otter uses your rating to model the opponent it’s playing against.")
                    .font(.footnote)
                    .foregroundStyle(Color.primary.opacity(0.72))
                    .fixedSize(horizontal: false, vertical: true)
                Divider()
                LabeledContent("Move variety") {
                    Picker("", selection: $otter.variety) {
                        ForEach(OtterSettings.Variety.allCases, id: \.self) { variety in
                            Text(variety.label).tag(variety)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .accessibilityIdentifier("game-move-variety")
                }
                Text("Consistent favors common moves. Balanced uses Otter’s usual mix. Adventurous chooses unusual moves more often.")
                    .font(.footnote)
                    .foregroundStyle(Color.primary.opacity(0.72))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 10)
            .disabled(!editable)
        }
    }
}
