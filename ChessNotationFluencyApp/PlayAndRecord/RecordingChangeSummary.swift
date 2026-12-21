import ChessCore
import Foundation

extension RecordingDraft {
    var primaryChange: String {
        if entries.isEmpty { return "No moves left" }
        guard changed else { return "No changes" }
        if !changedLine { return "Annotations changed" }
        if let correction = singleCorrection {
            return "\(original.line.moveRecords[correction.ply - 1].moveLabel) → \(correction.san)"
        }
        let removed = removedRecords
        if let first = removed.first, let last = removed.last {
            if removed.count == 1 { return "Deleted \(first.moveLabel)" }
            guard last.ply - first.ply + 1 == removed.count else { return "Removed moves in multiple places" }
            return "Removed \(first.moveLabel) through \(last.moveLabel)"
        }
        if let edited = revisitPly {
            let entry = entries[edited - 1]
            if let ply = entry.originalPly {
                return "\(original.line.moveRecords[ply - 1].moveLabel) → \(entry.san)"
            }
            return "Inserted \(prefix.line.moveRecords[edited - 1].moveLabel)"
        }
        return "Review your edits"
    }

    var issueTitle: String? {
        guard let issue else { return nil }
        if issue.kind == .gap { return "Missing \(prefix.turn.displayName) move" }
        if issue.kind == .ended { return prefix.resultLabel }
        return "Cannot replay \(blockedLabel)"
    }

    var blockedLabel: String {
        guard let issue else { return "" }
        let entry = entries[issue.ply - 1]
        let slot = issue.ply + (issue.kind == .gap ? 1 : 0)
        return "\( (slot + 1) / 2)\(entry.side == .white ? "." : "…")\(entry.san)"
    }

    var explanation: String {
        if entries.isEmpty { return "Undo the deletion or cancel this draft." }
        if let issue {
            let count = waitingCount
            guard count > 0 else { return issue.reason }
            let waiting = count == 1 ? "1 later half-move is waiting." : "\(count) later half-moves are waiting."
            return "\(issue.reason) \(waiting)"
        }
        guard changed else { return "The moves and marks match the saved game." }
        if let correction = singleCorrection {
            let count = prefix.ply - correction.ply
            if count == 1 { return "Kept the last half-move." }
            if count > 1 { return "Kept all \(count) later half-moves." }
            return "Changed the last half-move."
        }
        if !changedLine { return "Moves, redo and result are unchanged." }
        let count = removedRecords.count
        if count > 0 {
            return "\(count) half-move\(count == 1 ? "" : "s") removed. \(prefix.ply) in the edited game."
        }
        return "All \(prefix.ply) half-moves replayed."
    }

    var lossWarning: String {
        guard changedLine else { return "" }
        return original.recordingLoss(removingMarks: lostMarks(keeping: entries[...]))
    }

    private func lostMarks(keeping keptEntries: ArraySlice<Entry>) -> Int {
        let kept = Set(keptEntries.compactMap { entry -> Int? in
            guard let ply = entry.originalPly, !isEdited(entry), entry.mark != nil else { return nil }
            return ply
        })
        return original.marks.keys.filter { !kept.contains($0) }.count
    }

    var resultNotice: String? {
        guard changedLine, issue == nil, !entries.isEmpty else { return nil }
        if prefix.finished { return "New result · \(prefix.resultLabel)" }
        if requiresResultChoice { return original.resultLabel }
        if original.finished { return "The original result no longer applies. The game will reopen." }
        return nil
    }

    var remainingWarning: String {
        let count = entries.count - prefix.ply
        let notice = "Remove \(count) half-move\(count == 1 ? "" : "s") starting at \(blockedLabel) from this draft?"
        let loss = original.recordingLoss(removingMarks: lostMarks(keeping: entries.prefix(prefix.ply)))
        return loss.isEmpty ? notice : notice + " " + loss
    }

    func replacementWarning(at ply: Int, preview: Move?) -> String {
        let count = entries.count - ply
        let keepCurrent = preview == entries[ply - 1].move
        if count == 0, keepCurrent { return "There are no later moves to remove." }
        let kept = entries.prefix(keepCurrent ? ply : ply - 1)
        var notice = "Replaces the last move."
        if count > 0, let last = entries.last {
            let row = RecordingRows(self).rows.count
            let end = "\(row)\(last.side == .white ? "." : "…")\(last.san)"
            notice = "Removes \(count) later half-move\(count == 1 ? "" : "s") through \(end)."
        }
        let loss = original.recordingLoss(removingMarks: lostMarks(keeping: kept))
        if !loss.isEmpty { notice += " " + loss }
        if original.finished { notice += " Review the result before saving." }
        return notice
    }

    private var removedRecords: [ChessMoveRecord] {
        let kept = Set(entries.compactMap(\.originalPly))
        return original.line.moveRecords.filter { !kept.contains($0.ply) }
    }
}
