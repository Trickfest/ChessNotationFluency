import ChessNotationFluencyCore
import SwiftUI

/// A stable response surface for constructing and submitting
/// canonical SAN without presenting the system software keyboard.
///
/// Ordinary panes keep the established eight-column/five-row grid. Constrained
/// panes reflow full-size keys or put special-move shortcuts in a native menu;
/// the selected layout stays fixed across the exercise's presentation phases.
struct FixedSANResponseKeypad: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    // Practice submits an answer for grading. A scoresheet submits a move for
    // legal validation. Neither consumer needs the other's model or actions.
    let onAppend: (String) -> Void
    let onDelete: () -> Void
    let onClear: () -> Void
    var primaryTitle = "Check Answer"
    var primarySystemImage = "checkmark"
    var areEditingKeysDisabled = false
    var isPrimaryDisabled = false
    var primaryTint: Color = .accentColor
    let onPrimaryAction: () -> Void
    var layout: TrainingSANKeypadLayout = .standard
    var isGameMove = false

    var body: some View {
        VStack(spacing: Self.rowSpacing) {
            ForEach(displayedRows) { row in
                keypadRow(row)
            }
            if layout != .standard { compactEditingRow }
        }
        .frame(maxWidth: .infinity)
        .frame(height: layout.height)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("san-keypad")
    }

    private static let rowHeight: CGFloat = 44
    private static let rowSpacing: CGFloat = 4
    private static let columnSpacing: CGFloat = 1.5

    private var displayedRows: [FixedSANKeypadRow] {
        switch layout {
        case .standard: rows
        case .compact: Array(rows.prefix(3))
        case .narrow:
            [
                tokenRow("pieces", ["K", "Q", "R", "B", "N", "x"]),
                tokenRow("notation-and-files", ["+", "#", "a", "b", "c", "d"]),
                tokenRow("files-and-ranks", ["e", "f", "g", "h", "1", "2"]),
                tokenRow("ranks", ["3", "4", "5", "6", "7", "8"]),
            ]
        }
    }

    private var compactEditingRow: some View {
        GeometryReader { proxy in
            let columns: CGFloat = layout == .narrow ? 6 : 8
            let unit = max(0, proxy.size.width - Self.columnSpacing * (columns - 1)) / columns
            HStack(spacing: Self.columnSpacing) {
                Menu {
                    ForEach(["O-O", "O-O-O", "=Q", "=R", "=B", "=N"], id: \.self) { token in
                        Button(accessibilityLabel(for: token)) { onAppend(token) }
                            .accessibilityIdentifier("san-special-\(token)")
                    }
                } label: {
                    Group {
                        if dynamicTypeSize.isAccessibilitySize {
                            Image(systemName: "ellipsis")
                        } else {
                            Text("Special").font(.subheadline.weight(.medium))
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(accessibleSecondaryTint)
                .disabled(areEditingKeysDisabled)
                .accessibilityLabel("Castling and promotion shortcuts")
                .accessibilityIdentifier("san-special-moves")
                .frame(width: unit * 2 + Self.columnSpacing, height: Self.rowHeight)

                keypadButton(for: .delete(span: 1)).frame(width: unit, height: Self.rowHeight)
                keypadButton(for: FixedSANKeypadCell(
                    id: "clear", title: "Clear", systemImage: "xmark.circle",
                    action: .clear, columnSpan: 1
                ))
                .frame(width: unit, height: Self.rowHeight)
                let submitSpan = columns - 4
                keypadButton(for: .submit(span: Int(submitSpan)))
                    .frame(width: unit * submitSpan + Self.columnSpacing * (submitSpan - 1), height: Self.rowHeight)
            }
        }
        .frame(height: Self.rowHeight)
    }

    private var rows: [FixedSANKeypadRow] {
        [
            tokenRow("pieces-and-notation", ["K", "Q", "R", "B", "N", "x", "+", "#"]),
            tokenRow("files", ["a", "b", "c", "d", "e", "f", "g", "h"]),
            tokenRow("ranks", ["1", "2", "3", "4", "5", "6", "7", "8"]),
            FixedSANKeypadRow(id: "special-moves", cells: [
                token("O-O", id: "castle-kingside", span: 2),
                token("O-O-O", id: "castle-queenside", span: 2),
                token("=Q"),
                token("=R"),
                token("=B"),
                token("=N"),
            ]),
            FixedSANKeypadRow(id: "editing-and-submission", cells: [
                .delete(span: 2),
                .clear(span: 2),
                .submit(span: 4),
            ]),
        ]
    }

    private func tokenRow(_ id: String, _ tokens: [String]) -> FixedSANKeypadRow {
        FixedSANKeypadRow(id: id, cells: tokens.map { token($0) })
    }

    private func token(
        _ title: String,
        id: String? = nil,
        span: Int = 1
    ) -> FixedSANKeypadCell {
        FixedSANKeypadCell(
            id: id ?? "token-\(title)",
            title: title,
            systemImage: nil,
            action: .append(title),
            columnSpan: span
        )
    }

    private func keypadRow(_ row: FixedSANKeypadRow) -> some View {
        GeometryReader { proxy in
            let columnCount = max(1, row.cells.reduce(0) { $0 + $1.columnSpan })
            let spacingWidth = Self.columnSpacing * CGFloat(columnCount - 1)
            let unitWidth = max(0, proxy.size.width - spacingWidth) / CGFloat(columnCount)

            HStack(spacing: Self.columnSpacing) {
                ForEach(row.cells) { cell in
                    let width = cellWidth(
                        for: cell,
                        unitWidth: unitWidth
                    )

                    keypadButton(for: cell)
                    .frame(
                        width: width,
                        height: Self.rowHeight
                    )
                }
            }
        }
        .frame(height: Self.rowHeight)
    }

    private func cellWidth(
        for cell: FixedSANKeypadCell,
        unitWidth: CGFloat
    ) -> CGFloat {
        unitWidth * CGFloat(cell.columnSpan)
            + Self.columnSpacing * CGFloat(cell.columnSpan - 1)
    }

    @ViewBuilder
    private func keypadButton(for cell: FixedSANKeypadCell) -> some View {
        // These are keyboard glyphs in 44-point rows. Beyond the largest
        // standard size, the native button's scalable padding and glyph can
        // exceed the cell together. Bound both here, without changing the
        // surrounding text size, hit targets, or accessibility labels.
        if cell.action == .submit {
            baseButton(for: cell)
                .fluencyProminentButtonStyle()
                .tint(primaryTint)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        } else {
            baseButton(for: cell)
                .buttonStyle(.bordered)
                .tint(accessibleSecondaryTint)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
    }

    private var accessibleSecondaryTint: Color {
        colorScheme == .dark ? FluencyDesign.accent : FluencyDesign.prominentActionTint
    }

    private func baseButton(for cell: FixedSANKeypadCell) -> some View {
        Button {
            perform(cell.action)
        } label: {
            keyLabel(for: cell)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .controlSize(.small)
        .disabled(
            cell.action == .submit
                ? isPrimaryDisabled
                : areEditingKeysDisabled
        )
        .accessibilityLabel(accessibilityLabel(for: cell))
        .accessibilityHint(accessibilityHint(for: cell))
        .accessibilityIdentifier(accessibilityIdentifier(for: cell))
    }

    @ViewBuilder
    private func keyLabel(for cell: FixedSANKeypadCell) -> some View {
        if cell.action == .submit {
            if dynamicTypeSize.isAccessibilitySize {
                Image(systemName: primarySystemImage)
                    .font(.headline.weight(.semibold))
            } else {
                Label(
                    compactTitle,
                    systemImage: primarySystemImage
                )
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
        } else if let systemImage = cell.systemImage {
            Image(systemName: systemImage)
                .font(.body.weight(.medium))
        } else {
            Text(cell.title)
                .font(.system(.body, design: .monospaced, weight: .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
    }

    private var compactTitle: String {
        guard layout == .narrow else { return primaryTitle }
        if primaryTitle == "Check Answer" { return "Check" }
        if isGameMove { return String(primaryTitle.prefix(while: { $0 != " " })) }
        return primaryTitle
    }

    private func perform(_ action: FixedSANKeypadCell.Action) {
        switch action {
        case let .append(token):
            onAppend(token)
        case .delete:
            onDelete()
        case .clear:
            onClear()
        case .submit:
            onPrimaryAction()
        }
    }

    private func accessibilityIdentifier(for cell: FixedSANKeypadCell) -> String {
        switch cell.action {
        case .submit:
            isGameMove ? "game-submit"
                : primaryTitle == "Check Answer" ? "check-answer" : "training-primary-action"
        case .append, .delete, .clear:
            "san-key-\(cell.id)"
        }
    }

    private func accessibilityLabel(for cell: FixedSANKeypadCell) -> String {
        switch cell.action {
        case .delete:
            "Delete last character"
        case .clear:
            isGameMove ? "Clear move" : "Clear notation answer"
        case .submit:
            primaryTitle
        case let .append(token):
            accessibilityLabel(for: token)
        }
    }

    private func accessibilityHint(for cell: FixedSANKeypadCell) -> String {
        switch cell.action {
        case .delete:
            isGameMove ? "Deletes the last character in the move" : "Deletes the last character in the notation answer"
        case .clear:
            isGameMove ? "Clears the entered move" : "Clears the notation answer"
        case .submit:
            isGameMove ? "Checks the move before recording it"
                : primaryTitle == "Check Answer" ? "Checks the constructed notation answer" : "Continues the practice session"
        case let .append(token):
            isGameMove ? "Inserts \(token) into the move" : "Inserts \(token) into the notation answer"
        }
    }

    private func accessibilityLabel(for key: String) -> String {
        switch key {
        case "K": "King"
        case "Q": "Queen"
        case "R": "Rook"
        case "B": "Bishop"
        case "N": "Knight"
        case "x": "Capture"
        case "+": "Check"
        case "#": "Checkmate"
        case "O-O": "Castle kingside"
        case "O-O-O": "Castle queenside"
        case "=Q": "Promote to queen"
        case "=R": "Promote to rook"
        case "=B": "Promote to bishop"
        case "=N": "Promote to knight"
        case "a", "b", "c", "d", "e", "f", "g", "h": "File \(key)"
        case "1", "2", "3", "4", "5", "6", "7", "8": "Rank \(key)"
        default: key
        }
    }
}

private struct FixedSANKeypadRow: Identifiable {
    let id: String
    let cells: [FixedSANKeypadCell]
}

private struct FixedSANKeypadCell: Identifiable {
    enum Action: Equatable {
        case append(String)
        case delete
        case clear
        case submit
    }

    let id: String
    let title: String
    let systemImage: String?
    let action: Action
    let columnSpan: Int

    static func delete(span: Int) -> FixedSANKeypadCell {
        FixedSANKeypadCell(
            id: "delete",
            title: "Delete",
            systemImage: "delete.left",
            action: .delete,
            columnSpan: span
        )
    }

    static func clear(span: Int) -> FixedSANKeypadCell {
        FixedSANKeypadCell(
            id: "clear",
            title: "Clear",
            systemImage: nil,
            action: .clear,
            columnSpan: span
        )
    }

    static func submit(span: Int) -> FixedSANKeypadCell {
        FixedSANKeypadCell(
            id: "submit",
            title: "Check Answer",
            systemImage: "checkmark",
            action: .submit,
            columnSpan: span
        )
    }
}
