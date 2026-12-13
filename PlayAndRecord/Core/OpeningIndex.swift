import ChessCore
import Foundation

/// Lichess supplies a complete name including any variation and subvariation.
nonisolated struct ChessOpening: Equatable, Sendable {
    let eco: String
    let name: String
    var label: String { "\(name) · \(eco)" }
}

/// An informational lookup only. No book moves or engine output are stored.
nonisolated struct OpeningIndex: Sendable {
    static let shared: OpeningIndex = {
        guard let url = Bundle.main.url(forResource: "Openings", withExtension: "tsv"),
              let text = try? String(contentsOf: url, encoding: .utf8)
        else { return OpeningIndex("") }
        return OpeningIndex(text)
    }()

    private let entries: [String: ChessOpening]
    var count: Int { entries.count }

    private init(_ text: String) {
        var result: [String: ChessOpening] = [:]
        for row in text.split(separator: "\n").dropFirst() {
            let fields = row.split(separator: "\t")
            guard fields.count == 3 else { continue }
            result[String(fields[0])] = ChessOpening(eco: String(fields[1]), name: String(fields[2]))
        }
        entries = result
    }

    func match(_ position: Position) -> ChessOpening? {
        // EPD omits counters and only includes an en passant square when
        // a legal capture exists. Keep this in sync with Tools/OpeningIndex.
        var normalized = position
        let key = GameRepetitionKey(position: position)
        normalized.state.enPassant = key.enPassant
        normalized.state.castlingRights = Position.standard.state.castlingRights.filter(key.castlingRights.contains)
        let epd = FENSerializer().fen(from: normalized).split(separator: " ").prefix(4).joined(separator: " ")
        return entries[epd]
    }
}
