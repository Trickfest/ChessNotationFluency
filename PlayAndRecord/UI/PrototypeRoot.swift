import SwiftUI

struct PrototypeRoot: View {
    let model: PlayController
    @State private var showReadings = false
    @State private var confirmRetirement = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if model.failedSave {
                    VStack {
                        Text(model.error ?? "Not saved").foregroundStyle(.red)
                        HStack {
                            Button("Retry Save", action: model.retrySave)
                            Button("Discard Change", role: .destructive, action: model.discard)
                        }
                    }
                    .padding()
                }
                if model.playing, let sheet = model.sheet {
                    GameScreen(model: model, game: sheet)
                        .id(sheet.revision.id)
                } else {
                    home
                }
            }
            .navigationTitle(model.playing ? (model.sheet?.mode.title ?? "") : "Play & Record")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                if model.playing {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(model.sheet?.finished == true ? "Done" : "Pause", action: model.leave)
                            .disabled(model.busy)
                    }
                }
                ToolbarItem {
                    Button("Measurements", systemImage: "gauge.with.dots.needle.50percent") {
                        showReadings = true
                    }
                }
            }
        }
        .sheet(isPresented: $showReadings) {
            NavigationStack {
                ScrollView {
                    TimelineView(.periodic(from: .now, by: 2)) { _ in
                        Text(model.metrics.report)
                            .font(.body.monospacedDigit())
                            .textSelection(.enabled)
                            .padding()
                    }
                }
                .navigationTitle("Measurements")
                .toolbar { Button("Done") { showReadings = false } }
            }
            .frame(minWidth: 300, minHeight: 300)
            .presentationDetents([.medium, .large])
        }
        .alert("Confirm change", isPresented: Binding(
            get: { model.replacing }, set: { _ in }
        )) {
            Button("Cancel", role: .cancel) { model.confirmChange(false) }
            Button("Confirm", role: .destructive) { model.confirmChange(true) }
        } message: { Text(model.confirmation ?? "") }
    }

    @ViewBuilder private var home: some View {
        switch model.loadState {
        case .loading:
            ProgressView("Opening local game…")
        case .ready:
            GameSetup(model: model)
        case .newer:
            Text("This game requires a newer version of Play & Record. It hasn’t been changed.")
                .padding()
        case .failed(let message):
            VStack {
                Text(message)
                Button("Try Again") { Task { await model.load() } }
            }.padding()
        case .damaged(let canRecover):
            VStack(spacing: 16) {
                Text("This local game can’t be read. The damaged file will be kept for inspection.")
                if canRecover {
                    Button("Recover Previous Save") { model.recover(useBackup: true) }
                }
                Button("Set Aside Damaged Game", role: .destructive) { confirmRetirement = true }
                    .confirmationDialog("Start with an empty scoresheet?", isPresented: $confirmRetirement) {
                        Button("Set Aside", role: .destructive) { model.recover(useBackup: false) }
                    }
            }.padding()
        }
    }
}
