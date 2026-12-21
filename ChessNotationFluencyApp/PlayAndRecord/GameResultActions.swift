import Accessibility
import ChessCore
import SwiftUI
import UniformTypeIdentifiers
#if os(iOS)
import UIKit
#else
import AppKit
#endif

struct GameResultActions: View {
    let model: PlayController
    let game: GameSheet
    @Binding var copying: Bool
    let onSaveToLibrary: (String) async throws -> String
    var resultActionsInToolbar = false

    @State private var verified: ScoresheetPGN?
    @Environment(\.dynamicTypeSize) private var typeSize

    private var document: ScoresheetPGN? {
        verified?.revision == game.revision ? verified : nil
    }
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
        VStack(spacing: game.mode == .record ? 8 : 14) {
            VStack(spacing: 5) {
                Text(outcome).font(game.mode == .record ? .title2.bold() : .largeTitle.bold())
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

            let arrangement = typeSize >= .xLarge
                ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
            arrangement {
                Button {
                    exporting = true
                } label: {
                    Label("Export PGN", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity)
                }
                .accessibilityIdentifier("game-export")
                if game.mode == .record {
                    Button(action: copyPGN) {
                        Label("Copy PGN", systemImage: "doc.on.doc").frame(maxWidth: .infinity)
                    }
                    .accessibilityIdentifier("game-copy-pgn")
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .disabled(document == nil)

            if game.mode != .record {
                Button("Rematch as \(game.mode == .white ? "Black" : "White")…") {
                    model.start(game.mode == .white ? .black : .white, settings: game.settings)
                }
                .accessibilityIdentifier("game-rematch")
            } else if game.declared != nil && !resultActionsInToolbar {
                Button("Correct Result…") { model.submit(.reopen) }
                    .accessibilityIdentifier("game-reopen")
            }
        }
        .onChange(of: failure ?? report) { _, message in
            if let message { AccessibilityNotification.Announcement(message).post() }
        }
        .task(id: game.revision) {
            verified = nil
            report = nil
            failure = nil
            do {
                let document = try await Task.detached { try ScoresheetPGN(game) }.value
                if !Task.isCancelled { verified = document }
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

    private func copyPGN() {
        guard let document, !copying else { return }
        let success = document.copy(using: writeToClipboard)
        failure = success ? nil : "The clipboard wasn’t updated. Try Copy PGN again or use Export PGN."
        report = success ? "PGN copied." : nil
    }

    private func writeToClipboard(_ text: String) -> Bool {
        #if os(iOS)
        let board = UIPasteboard.general
        let before = board.changeCount
        board.string = text
        return board.changeCount != before
        #else
        let board = NSPasteboard.general
        board.clearContents()
        return board.setString(text, forType: .string)
        #endif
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
