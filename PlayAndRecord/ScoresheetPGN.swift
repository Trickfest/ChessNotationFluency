import SwiftUI
import UniformTypeIdentifiers

/// The Library, system exporter and write-only clipboard adapter all receive
/// the same verified PGN for one saved revision.
nonisolated struct ScoresheetPGN: FileDocument {
    // Use a dynamic type without claiming ownership of the extension.
    static let type = UTType(filenameExtension: "pgn", conformingTo: .plainText) ?? .data
    static var readableContentTypes: [UTType] { [type] }
    let text: String
    let revision: GameRevision?

    init(_ game: GameSheet) throws {
        text = try game.pgn()
        revision = game.revision
    }

    init(configuration: ReadConfiguration) throws {
        guard let bytes = configuration.file.regularFileContents, let text = String(data: bytes, encoding: .utf8)
        else { throw CocoaError(.fileReadCorruptFile) }
        self.text = text
        self.revision = nil
    }

    func copy(using write: (String) -> Bool) -> Bool {
        write(text)
    }

    var exportFile: FileWrapper { FileWrapper(regularFileWithContents: Data(text.utf8)) }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { exportFile }
}
