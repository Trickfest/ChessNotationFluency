import Accessibility
import ChessCore
import SwiftUI
import UniformTypeIdentifiers

struct GameResultActions: View {
    let model: PlayController
    let game: GameSheet
    @Binding var copying: Bool
    let onSaveToLibrary: (String) async throws -> String

    @State private var document: ScoresheetPGN?
    @State private var exporting = false
    @State private var confirmingCopy = false
    @State private var report: String?
    @State private var failure: String?

    private var outcome: String {
        switch game.result {
        case .whiteWins: "White wins"
        case .blackWins: "Black wins"
        case .draw: "Draw"
        case .unfinished: "Unfinished"
        }
    }

    var body: some View {
        VStack(spacing: 14) {
            VStack(spacing: 5) {
                Text(outcome).font(.largeTitle.bold())
                Text(game.resultLabel).font(.headline).foregroundStyle(Color.primary.opacity(0.72))
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("game-result")

            if let failure {
                FeedbackBanner(kind: .error, title: "Couldn’t save a copy", message: failure)
                    .accessibilityIdentifier("game-copy-error")
            } else if let report {
                Label(report, systemImage: "checkmark.circle.fill")
                    .font(.headline)
                    .foregroundStyle(.primary, .green)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("game-copy-report")
            }
            if copying {
                ProgressView("Saving to Library…")
            } else if game.ply > 0 {
                Button {
                    confirmingCopy = true
                } label: {
                    Label("Save to Library", systemImage: "books.vertical")
                        .frame(maxWidth: .infinity)
                }
                .fluencyProminentButtonStyle()
                .disabled(document == nil)
                .accessibilityIdentifier("game-library")
            }

            Button {
                exporting = true
            } label: {
                Label("Export PGN", systemImage: "square.and.arrow.up")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .disabled(document == nil)
            .accessibilityIdentifier("game-export")

            if game.mode != .record {
                Button("Rematch as \(game.mode == .white ? "Black" : "White")…") {
                    model.start(game.mode == .white ? .black : .white, settings: game.settings)
                }
                .accessibilityIdentifier("game-rematch")
            } else if game.declared != nil {
                Button("Correct Result…") { model.submit(.reopen) }
                    .accessibilityIdentifier("game-reopen")
            }
        }
        .onChange(of: failure ?? report) { _, message in
            if let message { AccessibilityNotification.Announcement(message).post() }
        }
        .task(id: game.revision) {
            document = nil
            do {
                let text = try await Task.detached { try game.pgn() }.value
                if !Task.isCancelled { document = ScoresheetPGN(text: text) }
            } catch {
                if !Task.isCancelled { failure = error.localizedDescription }
            }
        }
        .alert("Save a copy to Library?", isPresented: $confirmingCopy) {
            Button("Cancel", role: .cancel) {}
            Button("Save to Library", action: saveToLibrary)
                .accessibilityIdentifier("game-library-confirm")
        } message: {
            Text("This copy will appear in Imported games and may sync to your other devices through private iCloud storage. Your local game stays on this device.")
        }
        .fileExporter(isPresented: $exporting, document: document, contentType: ScoresheetPGN.type,
                      defaultFilename: game.mode == .record ? "Recorded Game.pgn" : "Game Against Otter.pgn") { result in
            switch result {
            case .success:
                failure = nil
                report = "PGN exported."
            case .failure(let error):
                if (error as? CocoaError)?.code != .userCancelled { failure = error.localizedDescription }
            }
        }
    }

    private func saveToLibrary() {
        guard let document, !copying else { return }
        copying = true
        failure = nil
        report = nil
        Task {
            defer { copying = false }
            do {
                report = try await onSaveToLibrary(document.text)
            } catch {
                failure = error.localizedDescription
            }
        }
    }
}

/// Resolve the PGN extension without claiming ownership of a third-party format.
private nonisolated struct ScoresheetPGN: FileDocument {
    // A dynamic type works when no reader is registered. Generic data has
    // no default extension, so even the fallback won't append ".txt".
    static let type = UTType(filenameExtension: "pgn", conformingTo: .plainText) ?? .data
    static var readableContentTypes: [UTType] { [type] }
    let text: String

    init(text: String) { self.text = text }

    init(configuration: ReadConfiguration) throws {
        guard let bytes = configuration.file.regularFileContents, let text = String(data: bytes, encoding: .utf8)
        else { throw CocoaError(.fileReadCorruptFile) }
        self.text = text
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}
