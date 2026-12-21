import ChessCore
import ChessNotationFluencyCore
import SwiftUI

/// Layout alone supplies empty cells. A waiting White move stays in the White
/// column even when the user has just deleted the preceding Black move.
struct RecordingRows {
    struct Cell {
        enum State { case played, edited, gap, blocked, waiting }
        let ply: Int
        let side: PieceColor
        let san: String
        let mark: MoveAnnotation?
        let state: State
        var previousSAN: String?
    }

    struct Row: Identifiable {
        let id: Int
        let white: Cell
        var black: Cell?
    }

    private(set) var rows: [Row] = []

    init(_ sheet: GameSheet) {
        for record in sheet.line.moveRecords {
            append(Cell(ply: record.ply, side: record.side, san: record.san,
                        mark: sheet.marks[record.ply], state: .played))
        }
    }

    init(_ draft: RecordingDraft) {
        for (index, entry) in draft.entries.enumerated() {
            let ply = index + 1
            let next: PieceColor = rows.last?.black == nil && !rows.isEmpty ? .black : .white
            if entry.side != next {
                let active = draft.issue?.ply == ply && draft.issue?.kind == .gap
                append(Cell(ply: ply, side: next, san: "", mark: nil, state: active ? .gap : .waiting))
            }
            let old = entry.originalPly.map { draft.original.line.moveRecords[$0 - 1].san }
            let state: Cell.State
            if ply > draft.prefix.ply {
                state = draft.issue?.ply == ply && draft.issue?.kind != .gap ? .blocked : .waiting
            } else {
                state = draft.isEdited(entry) || old != entry.san ? .edited : .played
            }
            append(Cell(ply: ply, side: entry.side, san: entry.san, mark: entry.mark, state: state,
                        previousSAN: state == .edited && old != entry.san ? old : nil))
        }
    }

    private mutating func append(_ cell: Cell) {
        if cell.side == .white {
            rows.append(Row(id: rows.count + 1, white: cell))
        } else {
            rows[rows.count - 1].black = cell
        }
    }
}

/// Fixed controls around the scrolling rows. Jumping changes only the list's
/// selection. A separate tap is required to choose White or Black.
struct RecordingMoveList: View {
    let scores: RecordingRows
    let focusPly: Int
    @Binding var chosenRow: Int?
    var externalJump = 0
    let select: (RecordingRows.Cell) -> Void

    @State private var picking = false
    @State private var visible: ClosedRange<Int>?
    @State private var jumpRequest = 0
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .body) private var lineHeight = 23
    @ScaledMetric(relativeTo: .caption) private var oldLineHeight = 16
    @ScaledMetric(relativeTo: .subheadline) private var numberWidth = 32
    private var gutter: CGFloat { min(56, numberWidth) }
    private var minimumHeight: CGFloat {
        let showsOldMove = scores.rows.contains { $0.white.previousSAN != nil || $0.black?.previousSAN != nil }
        return max(44, ceil(lineHeight + (showsOldMove ? oldLineHeight : 0)) + 4)
    }
    private var count: Int { scores.rows.count }
    private var focus: Int { max(1, min(count, chosenRow ?? ((focusPly + 1) / 2))) }
    private var rangeLabel: String {
        let first = visible?.lowerBound ?? focus
        let last = visible?.upperBound ?? focus
        return first == last ? "Move \(first) of \(count)" : "Moves \(first)–\(last) of \(count)"
    }

    var body: some View {
        ScrollViewReader { proxy in
            VStack(spacing: 2) {
                if count >= 20 {
                    ViewThatFits(in: .horizontal) {
                        HStack { range.fixedSize(); Spacer(minLength: 4); jump }
                        VStack(spacing: 2) {
                            range.fixedSize(horizontal: false, vertical: true)
                            jump
                        }
                    }
                }
                HStack(spacing: 6) {
                    Color.clear.frame(width: gutter, height: 1)
                    Text("White").frame(maxWidth: .infinity)
                    Text("Black").frame(maxWidth: .infinity)
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.primary.opacity(0.72))
                .accessibilityHidden(true)
                Divider()
                GeometryReader { size in
                    // Fit whole rows at rest without making an individual move
                    // or a one-sided row harder to hit.
                    let height = size.size.height
                    let capacity = max(1, Int(height / minimumHeight))
                    let rowHeight = max(minimumHeight, height / CGFloat(capacity))
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(scores.rows) { row in
                                HStack(spacing: 6) {
                                    Text("\(row.id).")
                                        .font(.subheadline.monospacedDigit())
                                        .foregroundStyle(Color.primary.opacity(0.72))
                                        .lineLimit(1).minimumScaleFactor(0.5)
                                        .frame(width: gutter, alignment: .trailing)
                                        .accessibilityHidden(true)
                                    cell(row.white, number: row.id)
                                    if let black = row.black { cell(black, number: row.id) }
                                    else { Color.clear.frame(maxWidth: .infinity) }
                                }
                                .frame(minHeight: rowHeight)
                                .background {
                                    if chosenRow == row.id {
                                        RoundedRectangle(cornerRadius: 9).fill(.tint.opacity(0.12))
                                    }
                                }
                                .id(row.id)
                            }
                        }
                        .scrollTargetLayout()
                    }
                    .defaultScrollAnchor(focus == count ? .bottom : .top, for: .initialOffset)
                    .scrollTargetBehavior(.viewAligned)
                    .scrollBounceBehavior(.basedOnSize)
                    .onScrollTargetVisibilityChange(idType: Int.self, threshold: 0.5) { ids in
                        guard let first = ids.min(), let last = ids.max(), visible != first...last else { return }
                        visible = first...last
                    }
                    // Even when one row fits both before and after reflow,
                    // the selected row can move offscreen as its height changes.
                    .task(id: [focus, focusPly, capacity, Int(rowHeight.rounded()), jumpRequest, externalJump]) {
                        // AppKit installs the scroll view after the first
                        // layout. A jump during that layout can be discarded.
                        await Task.yield()
                        guard !Task.isCancelled else { return }
                        // A center anchor clips half a row at both edges when
                        // an even number fit. Align the first whole row instead.
                        if focus == count {
                            proxy.scrollTo(focus, anchor: .bottom)
                        } else {
                            let first = max(1, min(count - capacity + 1, focus - (capacity - 1) / 2))
                            proxy.scrollTo(first, anchor: .top)
                        }
                    }
                    .accessibilityIdentifier("game-move-rows")
                }
                .frame(minHeight: minimumHeight)
            }
            .sheet(isPresented: $picking) {
                MoveNumberPicker(count: count, current: focus) { row in
                    chosenRow = row
                    picking = false
                    jumpRequest += 1
                }
            }
        }
    }

    private var range: some View {
        // Reserve the widest label. Otherwise a Dynamic Type change can
        // alternate between one and two visible rows as the header wraps.
        ZStack {
            Text("Moves \(count)–\(count) of \(count)").hidden().accessibilityHidden(true)
            Text(rangeLabel).accessibilityIdentifier("game-move-range")
        }
        .font(.subheadline.monospacedDigit())
        .foregroundStyle(Color.primary.opacity(0.72))
        .multilineTextAlignment(.center)
    }

    private var jump: some View {
        Button {
            picking = true
        } label: {
            Text("Go to Move").font(.subheadline.weight(.semibold))
                .frame(minHeight: 44).fixedSize(horizontal: true, vertical: false)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(.tint)
        .accessibilityIdentifier("game-go-to")
    }

    private func cell(_ cell: RecordingRows.Cell, number: Int) -> some View {
        let problem = cell.state == .blocked || cell.state == .gap
        let waiting = cell.state == .waiting
        let selected = !waiting && chosenRow == nil && focusPly == cell.ply
        let prefix = "Move \(number), \(cell.side.displayName), "
        let suffix = [cell.mark?.name, waiting ? "Waiting" : problem ? "Needs attention" :
                        cell.state == .edited ? "Changed" : nil].compactMap { $0 }.joined(separator: ", ")
        let label = cell.state == .gap ? Text("Move \(number), insert \(cell.side.displayName) move") :
            SANAccessibility.phrase(prefix: prefix, san: cell.san, suffix: suffix.isEmpty ? "" : ". " + suffix)
        let content =
            HStack(spacing: 4) {
                Group {
                    switch cell.state {
                    case .gap: Image(systemName: "plus")
                    case .edited: Image(systemName: "pencil")
                    case .blocked: Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                    case .waiting: Image(systemName: "clock")
                    case .played: EmptyView()
                    }
                }
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                VStack(spacing: 0) {
                    if let old = cell.previousSAN {
                        Text(old).font(.caption.monospaced()).strikethrough()
                            .foregroundStyle(Color.primary.opacity(0.72))
                    }
                    Text(cell.state == .gap ? "Insert" : cell.san + (cell.mark?.symbol ?? ""))
                        .font(.body.monospaced().weight(selected || problem ? .bold : .medium))
                }
            }
            .lineLimit(1)
            // Leave the most room for long SAN including a promotion, check
            // and mark. Review reads the move at the full preferred size.
            .minimumScaleFactor(typeSize.isAccessibilitySize ? 0.35 : 0.62)
            .foregroundStyle(waiting ? Color.primary.opacity(0.72) : Color.primary)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background {
                RoundedRectangle(cornerRadius: 9)
                    .fill(problem ? Color.orange.opacity(0.19) : selected ? Color.accentColor.opacity(0.15) : .clear)
            }
            .contentShape(Rectangle())
        return Group {
            if waiting {
                // These moves are readable but have no legal position to open.
                content.accessibilityElement(children: .ignore)
            } else {
                Button {
                    chosenRow = number
                    select(cell)
                } label: { content }
                .buttonStyle(.plain)
            }
        }
        .accessibilityLabel(label)
        .accessibilityAddTraits(selected || number == chosenRow ? .isSelected : [])
        .accessibilityIdentifier(cell.state == .gap ? "game-gap-\(cell.ply)" : "game-move-\(cell.ply)")
    }
}

private struct MoveNumberPicker: View {
    let count: Int
    let current: Int
    let pick: (Int) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    let columns = typeSize.isAccessibilitySize ? 2 : typeSize >= .xxLarge ? 3 : 5
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(minimum: 44)), count: columns),
                              spacing: 8) {
                        ForEach(1...count, id: \.self) { number in
                            Button {
                                pick(number)
                            } label: {
                                Text("\(number)").monospacedDigit()
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                    .background(.tint.opacity(current == number ? 0.22 : 0.07),
                                                in: RoundedRectangle(cornerRadius: 10))
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Move \(number)")
                            .accessibilityAddTraits(current == number ? .isSelected : [])
                            .accessibilityIdentifier("game-go-\(number)")
                            .id(number)
                        }
                    }
                    .padding()
                }
                .defaultScrollAnchor(current == count ? .bottom : .top, for: .initialOffset)
                .task {
                    await Task.yield()
                    if !Task.isCancelled { proxy.scrollTo(current, anchor: .center) }
                }
            }
            .navigationTitle("Go to Move")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #else
            .frame(minWidth: 360, minHeight: 360)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
            }
        }
    }
}
