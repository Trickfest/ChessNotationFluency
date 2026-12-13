import SwiftUI

struct GameSetup: View {
    let model: PlayController
    @State private var recording = false
    @State private var side: Side = .random
    @State private var settings = GameSettings()

    private enum Side: String, CaseIterable {
        case random = "Random", white = "White", black = "Black"

        var resolved: GameMode {
            switch self {
            case .random: Bool.random() ? .white : .black
            case .white: .white
            case .black: .black
            }
        }
    }

    var body: some View {
        Form {
            if let saved = model.sheet {
                Section("Saved on this device") {
                    LabeledContent(saved.mode.title, value: saved.resultLabel)
                    Text(saved.line.moveRecords.suffix(6).map(\.san).joined(separator: "  "))
                        .font(.body.monospaced())
                    Button(saved.finished ? "View Result" : "Resume Game", action: model.resume)
                        .buttonStyle(.borderedProminent)
                    Button("Abandon Game…", role: .destructive, action: model.abandon)
                }
            }

            Section("New game") {
                Picker("Mode", selection: $recording) {
                    Text("Play Against Maia").tag(false)
                    Text("Record a Game").tag(true)
                }
                .pickerStyle(.segmented)
                if !recording {
                    Picker("Play as", selection: $side) {
                        ForEach(Side.allCases, id: \.self) { Text($0.rawValue) }
                    }
                }
                GameOptions(settings: $settings, recording: recording)
                Text(recording
                     ? "Enter moves for both sides by notation or on the board. No engine or hints."
                     : "Use your own board. Enter your moves in SAN and play Maia’s replies. Verify Position shows the board when needed.")
                    .foregroundStyle(.secondary)
            }
            Section {
                Button {
                    let options = recording ? GameSettings(style: settings.style) : settings
                    model.start(recording ? .record : side.resolved, settings: options)
                } label: {
                    Label(recording ? "Start Recording" : "Play Against Maia",
                          systemImage: recording ? "pencil.line" : "play.fill")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityIdentifier("start-game")
            } footer: {
                Text("Private prototype · One local game · Both models included · No iCloud sync")
            }
        }
        .formStyle(.grouped)
        .disabled(model.busy)
    }
}

struct GameOptions: View {
    @Binding var settings: GameSettings
    let recording: Bool
    var allowRating = true

    var body: some View {
        Picker("SAN", selection: $settings.style) {
            ForEach(EntryStyle.allCases, id: \.self) { Text($0.rawValue) }
        }
        Text(settings.style == .relaxed
             ? "You can omit + or #. All other notation must be exact."
             : "Enter exact notation, including + or #.")
            .font(.callout).foregroundStyle(.secondary)

        if !recording {
            Stepper("Maia rating: \(settings.maia.rating.formatted(.number.grouping(.never)))",
                    value: $settings.maia.rating, in: MaiaSettings.ratingRange, step: 100)
                .disabled(!allowRating)
            Toggle("Speak Maia’s moves", isOn: $settings.speech)
            Picker("Stockfish score", selection: $settings.score) {
                ForEach(ScoreMode.allCases, id: \.self) { Text($0.rawValue) }
            }
        }
    }
}
