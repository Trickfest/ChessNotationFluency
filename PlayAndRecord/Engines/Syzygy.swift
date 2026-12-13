import ChessCore
import CryptoKit
import Foundation

/// Validate the signed resources on the evaluator's queue, once, only if a
/// player requests analysis. A missing or incomplete set disables probing,
/// not ordinary Arasan evaluation, recording, or play.
nonisolated enum Syzygy {
    static let bundledDirectory: URL? = {
        guard let folder = Bundle.main.url(forResource: "Syzygy", withExtension: nil),
              let url = Bundle.main.url(forResource: "Syzygy-v1", withExtension: "tsv"),
              let manifest = try? String(contentsOf: url, encoding: .utf8),
              verified(folder, manifest: manifest) else { return nil }
        return folder
    }()

    static func verified(_ folder: URL, manifest: String) -> Bool {
        let rows = manifest.split(separator: "\n").dropFirst()
        guard rows.count == 80 else { return false }
        var names = Set<String>()
        for row in rows {
            let fields = row.split(separator: "\t")
            guard fields.count == 3 else { return false }
            let name = String(fields[0])
            guard !name.contains("/"), names.insert(name).inserted,
                  let data = try? Data(contentsOf: folder.appending(path: name), options: .mappedIfSafe),
                  data.count == Int(fields[1]),
                  SHA256.hash(data: data).map({ String(format: "%02x", $0) }).joined() == fields[2]
            else { return false }
        }
        return true
    }

    static func canProbe(_ position: Position) -> Bool {
        guard position.state.castlingRights.isEmpty else { return false }
        let pieces = position.board.enumeratedPieces().map(\.1)
        switch pieces.count {
        case 3, 4: break
        case 5:
            // KRPvKR and the four promotions, in either color.
            guard pieces.contains(where: { $0.kind == .rook && $0.color == .white }),
                  pieces.contains(where: { $0.kind == .rook && $0.color == .black }) else { return false }
        default: return false
        }
        return !Game(position: position).legalMoves.isEmpty
    }
}

/// Only the explicit result from Arasan's root probe is a tablebase verdict.
/// A UCI tbhits count can refer to positions deeper in an ordinary search.
nonisolated enum TablebaseVerdict: Equatable, Sendable {
    case win(PieceColor)
    case draw

    init?(line: String, turn: PieceColor) {
        let prefix = "score = "
        let suffix = " (from Syzygy tablebases)"
        guard line.hasPrefix(prefix), line.hasSuffix(suffix) else { return nil }
        switch line.dropFirst(prefix.count).dropLast(suffix.count) {
        case "+TbWin": self = .win(turn)
        case "-TbLoss": self = .win(turn.opposite)
        // Arasan 1.8 prints the +1 internal cursed-win score as +0.01.
        // Both cursed wins and blessed losses are draws under the 50-move rule.
        case "+0.00", "+0.01", "draw (Cursed Win)", "draw (Cursed Loss)": self = .draw
        default: return nil
        }
    }

    var label: String {
        switch self {
        case .win(let color): "\(color.displayName) wins · Tablebase"
        case .draw: "Draw · Tablebase"
        }
    }
}
