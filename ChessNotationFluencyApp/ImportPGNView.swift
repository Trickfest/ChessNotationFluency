import Accessibility
import SwiftUI
import UniformTypeIdentifiers

struct ImportPGNView: View {
    @Bindable var model: FluencyPrototypeModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverEnabled
    @State private var pgnText = ""
    @State private var isFileImporterPresented = false

    private var pgnType: UTType {
        UTType(filenameExtension: "pgn") ?? .plainText
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    Image(systemName: "square.and.arrow.down")
                        .font(.system(size: 40, weight: .medium))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)

                    VStack(spacing: 8) {
                        Text("Import PGN")
                            .font(.title2.bold())
                            .multilineTextAlignment(.center)
                            .accessibilityAddTraits(.isHeader)
                            .accessibilityIdentifier("import-pgn-title")
                        Text("Paste one or more games, or choose a PGN file. Each game is validated before it is saved.")
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    FluencySection("PGN text") {
                        VStack(alignment: .leading, spacing: 12) {
                            TextEditor(text: $pgnText)
                                .font(.system(.body, design: .monospaced))
                                .frame(height: 180)
                                .padding(8)
                                .background(.background, in: RoundedRectangle(cornerRadius: 8))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(.separator)
                                }
                                .accessibilityLabel("PGN text")
                                .accessibilityIdentifier("import-pgn-text")
                                .onChange(of: pgnText) { _, newValue in
                                    if !newValue.isEmpty {
                                        model.resetPGNImportStatus()
                                    }
                                }

                            HStack {
                                Button("Choose PGN File…") {
                                    isFileImporterPresented = true
                                }
                                .fluencySecondaryButtonStyle()
                                .accessibilityIdentifier("choose-pgn-file")

                                Spacer()

                                Button("Import") {
                                    Task {
                                        await model.importPGN(text: pgnText)
                                        if case .succeeded = model.pgnImportStatus {
                                            pgnText = ""
                                        }
                                    }
                                }
                                .fluencyProminentButtonStyle()
                                .disabled(!canSubmitImport)
                                .accessibilityRespondsToUserInteraction(
                                    canSubmitImport,
                                    isEnabled: canSubmitImport
                                )
                                .accessibilityIdentifier("import-pgn-submit")
                            }
                        }
                    }

                    importStatus

                    Text("Imported games are private, survive Reset Statistics, and synchronize across your devices through the app’s iCloud storage.")
                        .font(.footnote)
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: 560)
                .padding(FluencyDesign.pagePadding)
                .frame(maxWidth: .infinity)
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        dismiss()
                    } label: {
                        #if os(macOS)
                        Text("Done")
                        #else
                        Image(systemName: "checkmark")
                            .font(.title3.bold())
                            .frame(minWidth: 36, minHeight: 30)
                        #endif
                    }
                    .fluencyProminentButtonStyle()
                    .accessibilityLabel("Done")
                    .accessibilityIdentifier("import-pgn-close")
                }
            }
            .navigationTitle("Import PGN")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
        }
        #if os(macOS)
        .frame(minWidth: 440, minHeight: 470)
        #else
        .presentationDetents([.large])
        #endif
        .fileImporter(
            isPresented: $isFileImporterPresented,
            allowedContentTypes: [pgnType],
            allowsMultipleSelection: false
        ) { result in
            guard case let .success(urls) = result, let url = urls.first else {
                if case let .failure(error) = result {
                    model.reportPGNImportFailure(error.localizedDescription)
                }
                return
            }
            Task {
                if let selectedText = await model.loadPGNText(from: url) {
                    pgnText = selectedText
                }
            }
        }
        .accessibilityIdentifier("import-pgn-sheet")
        .onChange(of: model.pgnImportStatus) { _, status in
            guard isVoiceOverEnabled,
                  let message = importAnnouncement(for: status)
            else { return }
            AccessibilityNotification.Announcement(message).post()
        }
    }

    @ViewBuilder
    private var importStatus: some View {
        switch model.pgnImportStatus {
        case .idle:
            EmptyView()
        case .importing:
            HStack(spacing: 10) {
                ProgressView()
                Text("Validating and saving…")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("import-pgn-status")
        case let .succeeded(addedCount, duplicateCount):
            Label(successMessage(addedCount: addedCount, duplicateCount: duplicateCount), systemImage: "checkmark.circle.fill")
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("import-pgn-status")
        case let .failed(message):
            Label(message, systemImage: "exclamationmark.triangle.fill")
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("import-pgn-status")
        }
    }

    private func importAnnouncement(for status: PGNImportStatus) -> String? {
        switch status {
        case .idle, .importing:
            nil
        case let .succeeded(addedCount, duplicateCount):
            successMessage(addedCount: addedCount, duplicateCount: duplicateCount)
        case let .failed(message):
            "Import failed. \(message)"
        }
    }

    private func successMessage(addedCount: Int, duplicateCount: Int) -> String {
        if addedCount == 0 {
            return duplicateCount == 1
                ? "That game is already in your library."
                : "Those \(duplicateCount) games are already in your library."
        }
        let added = addedCount == 1 ? "1 game imported." : "\(addedCount) games imported."
        guard duplicateCount > 0 else { return added }
        let duplicates = duplicateCount == 1 ? "1 duplicate skipped." : "\(duplicateCount) duplicates skipped."
        return "\(added) \(duplicates)"
    }

    private var canSubmitImport: Bool {
        !pgnText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && model.pgnImportStatus != .importing
    }
}
