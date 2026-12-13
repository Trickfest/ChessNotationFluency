import ChessCore
import Foundation

// Convert the pinned Lichess ECO volumes to a position-only index. No source
// move sequences are shipped or offered to a player as recommendations.
guard CommandLine.arguments.count == 3 else {
    fatalError("Usage: OpeningIndex <volume directory> <output TSV>")
}
let directory = URL(filePath: CommandLine.arguments[1])
let destination = URL(filePath: CommandLine.arguments[2])
let san = SANSerializer()
let fen = FENSerializer()
var index = [String: String]()

for volume in "abcde" {
    let source = directory.appending(path: "\(volume).tsv")
    let rows = try String(contentsOf: source, encoding: .utf8).split(separator: "\n")
    precondition(rows.first == "eco\tname\tpgn")
    for (offset, row) in rows.dropFirst().enumerated() {
        let fields = row.split(separator: "\t")
        precondition(fields.count == 3)
        let game = Game()
        do {
            for token in fields[2].split(separator: " ") where !token.hasSuffix(".") {
                try game.applyLegal(move: san.move(for: String(token), in: game))
            }
        } catch {
            throw NSError(domain: "OpeningIndex", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "\(volume).tsv:\(offset + 2): \(row): \(error)"
            ])
        }
        var position = game.position
        position.state.enPassant = GameRepetitionKey(position: position).enPassant
        let epd = fen.fen(from: position).split(separator: " ").prefix(4).joined(separator: " ")
        let value = "\(fields[0])\t\(fields[1])"
        if let existing = index[epd], existing != value {
            fatalError("Ambiguous position \(epd): \(existing) and \(value)")
        }
        index[epd] = value
    }
}

let rows = index.keys.sorted().map { "\($0)\t\(index[$0]!)\n" }
try ("epd\teco\tname\n" + rows.joined()).write(to: destination, atomically: true, encoding: .utf8)
print("Generated \(rows.count) positions in \(destination.lastPathComponent)")
