import SwiftUI

/// A single-line, horizontally scrolling scoresheet for the fixed training stage.
///
/// `TrainingScoresheetRow` is intentionally the input boundary so the app can
/// preserve its recall redaction rules. A missing move on the active side is
/// rendered as `?`; the underlying SAN never enters this view or its
/// accessibility representation.
struct TrainingMoveStrip: View {
    @Environment(\.colorScheme) private var colorScheme
    private static let groupSpacing: CGFloat = 12
    private static let moveSpacing: CGFloat = 5
    private static let groupHorizontalPadding: CGFloat = 8

    let rows: [TrainingScoresheetRow]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.designPreviewReduceMotion) private var previewReduceMotion

    private var orderedRows: [TrainingScoresheetRow] {
        rows.sorted { $0.moveNumber < $1.moveNumber }
    }

    private var targetRowID: Int? {
        orderedRows.first(where: { $0.activeSide != nil })?.id
            ?? orderedRows.last?.id
    }

    private var scrollIdentity: TrainingMoveStripScrollIdentity {
        TrainingMoveStripScrollIdentity(
            targetRowID: targetRowID,
            contentFingerprint: orderedRows.map { row in
                [
                    String(row.moveNumber),
                    row.whiteSAN ?? "-",
                    row.blackSAN ?? "-",
                    row.activeSide?.rawValue ?? "-"
                ]
                .joined(separator: ":")
            }
            .joined(separator: "|")
        )
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                LazyHStack(alignment: .firstTextBaseline, spacing: Self.groupSpacing) {
                    ForEach(orderedRows) { row in
                        moveGroup(row)
                            .id(row.id)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("Move \(row.moveNumber)")
                            .accessibilityValue(groupAccessibilityValue(for: row))
                            .accessibilityIdentifier(
                                row.activeSide != nil
                                    ? "training-move-strip-current-group"
                                    : "training-move-strip-group-\(row.moveNumber)"
                            )
                    }
                }
                // The scoresheet occupies a fixed, single-line slot below
                // the board. Keep SAN and move numbers within that height.
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                .padding(.horizontal, Self.groupHorizontalPadding)
                .frame(minHeight: 34)
            }
            .defaultScrollAnchor(.leading)
            .scrollIndicators(.hidden)
            .accessibilityIdentifier("training-move-strip-scroll")
            .task(id: scrollIdentity) {
                guard let targetRowID else { return }

                // Give SwiftUI time to insert or update the target group before
                // following it, matching ChessUI's horizontal move-list behavior.
                do {
                    try await Task.sleep(for: .milliseconds(50))
                } catch {
                    return
                }
                guard !Task.isCancelled else { return }

                withAnimation(reduceMotion || previewReduceMotion ? nil : .easeOut(duration: 0.16)) {
                    proxy.scrollTo(targetRowID, anchor: .trailing)
                }
            }
        }
        .background(.background, in: RoundedRectangle(cornerRadius: 8))
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .stroke(.separator.opacity(0.28), lineWidth: 0.5)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Cumulative scoresheet")
        .accessibilityValue(accessibilityValue)
        .accessibilityIdentifier("training-move-strip")
    }

    private func moveGroup(_ row: TrainingScoresheetRow) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Self.moveSpacing) {
            Text("\(row.moveNumber).")
                .font(.callout.monospacedDigit())
                .foregroundStyle(.primary)
                .fixedSize(horizontal: true, vertical: false)

            moveCell(
                row.whiteSAN,
                isActive: row.activeSide == .white,
                side: "white",
                moveNumber: row.moveNumber
            )
            moveCell(
                row.blackSAN,
                isActive: row.activeSide == .black,
                side: "black",
                moveNumber: row.moveNumber
            )
        }
    }

    private func moveCell(
        _ san: String?,
        isActive: Bool,
        side: String,
        moveNumber: Int
    ) -> some View {
        Text(san ?? (isActive ? "?" : "…"))
            .font(.system(.callout, design: .monospaced, weight: isActive ? .semibold : .regular))
            .lineLimit(1)
            .foregroundStyle(cellForegroundStyle(hasMove: san != nil, isActive: isActive))
            .padding(.horizontal, 6)
            .frame(minWidth: 25, minHeight: 28, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: 6)
                    .fill(isActive ? accessibleActiveTint.opacity(0.16) : Color.clear)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 6)
                    .stroke(isActive ? accessibleActiveTint.opacity(0.45) : Color.clear, lineWidth: 1)
            }
            .fixedSize(horizontal: true, vertical: false)
            .accessibilityIdentifier("training-move-strip-\(moveNumber)-\(side)")
    }

    private func cellForegroundStyle(hasMove: Bool, isActive: Bool) -> AnyShapeStyle {
        if isActive {
            AnyShapeStyle(accessibleActiveTint)
        } else if hasMove {
            AnyShapeStyle(.primary)
        } else {
            AnyShapeStyle(.primary)
        }
    }

    private var accessibleActiveTint: Color {
        colorScheme == .dark ? FluencyDesign.accent : FluencyDesign.prominentActionTint
    }

    private var accessibilityValue: Text {
        guard !orderedRows.isEmpty else {
            return Text("No moves yet")
        }

        var value = AttributedString()
        var isFirstRow = true
        for row in orderedRows {
            if !isFirstRow {
                value.append(AttributedString(" "))
            }
            value.append(AttributedString("Move \(row.moveNumber). White, "))
            value.append(spokenMove(row.whiteSAN, isActive: row.activeSide == .white))
            value.append(AttributedString(". Black, "))
            value.append(spokenMove(row.blackSAN, isActive: row.activeSide == .black))
            value.append(AttributedString("."))
            isFirstRow = false
        }
        return Text(value)
    }

    private func spokenMove(_ san: String?, isActive: Bool) -> AttributedString {
        if let san { return SANAccessibility.attributedNotation(san) }
        return AttributedString(isActive ? "answer hidden" : "not yet played")
    }

    private func groupAccessibilityValue(for row: TrainingScoresheetRow) -> Text {
        var value = AttributedString("White, ")
        value.append(spokenMove(row.whiteSAN, isActive: row.activeSide == .white))
        value.append(AttributedString(". Black, "))
        value.append(spokenMove(row.blackSAN, isActive: row.activeSide == .black))
        value.append(AttributedString("."))
        return Text(value)
    }
}

private struct TrainingMoveStripScrollIdentity: Hashable {
    let targetRowID: Int?
    let contentFingerprint: String
}
