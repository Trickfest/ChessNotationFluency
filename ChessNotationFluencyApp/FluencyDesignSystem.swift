import SwiftUI

enum FluencyDesign {
    static let pagePadding: CGFloat = 22
    static let sectionSpacing: CGFloat = 22
    static let contentWidth: CGFloat = 760
    static let practiceContentWidth: CGFloat = 1_040
    static let compactRadius: CGFloat = 18
    static let largeRadius: CGFloat = 26

    static let accent = Color.teal
    /// A deliberately darker teal for controls that place white text over the
    /// accent. The ordinary accent remains brighter for symbols and links on
    /// dark backgrounds.
    static let prominentActionTint = Color(red: 0, green: 0.32, blue: 0.35)
    static let secondaryActionTint = Color(red: 0.16, green: 0.24, blue: 0.26)

    /// System destructive red falls just short of the text contrast threshold
    /// on light surfaces. Keep the destructive role and use a legible shade.
    static func destructiveActionColor(in scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 1, green: 0.42, blue: 0.38)
            : Color(red: 0.68, green: 0, blue: 0)
    }
}

struct FluencyPageHeader: View {
    let eyebrow: String?
    let title: String
    let detail: String

    init(eyebrow: String? = nil, title: String, detail: String) {
        self.eyebrow = eyebrow
        self.title = title
        self.detail = detail
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            if let eyebrow {
                Text(eyebrow.uppercased())
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text(title)
                .font(.largeTitle.weight(.bold))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)

            if !detail.isEmpty {
                Text(detail)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

struct FluencySection<Content: View>: View {
    let title: String?
    @ViewBuilder var content: Content

    init(_ title: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let title {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }
            content
        }
        .padding(18)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: FluencyDesign.compactRadius))
        .overlay {
            RoundedRectangle(cornerRadius: FluencyDesign.compactRadius)
                .stroke(.separator.opacity(0.32), lineWidth: 0.5)
        }
    }
}

struct FluencyMetric: View {
    let value: String
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(value)
                .font(.title2.weight(.semibold))
                .monospacedDigit()
            Text(label)
                .font(.caption)
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(value)
    }
}

struct FluencyMetricValue: Identifiable {
    let id: String
    let value: String
    let label: String

    init(_ value: String, label: String) {
        id = label
        self.value = value
        self.label = label
    }
}

struct AdaptiveMetricRow: View {
    let metrics: [FluencyMetricValue]

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 18) {
                metricViews(withDividers: true)
            }

            VStack(alignment: .leading, spacing: 12) {
                metricViews(withDividers: false)
            }
        }
    }

    @ViewBuilder
    private func metricViews(withDividers: Bool) -> some View {
        ForEach(Array(metrics.enumerated()), id: \.element.id) { index, metric in
            FluencyMetric(value: metric.value, label: metric.label)
            if index < metrics.count - 1 {
                Divider()
                    .frame(maxHeight: withDividers ? .infinity : 1)
            }
        }
    }
}

struct PrimaryActionLabel: View {
    let title: String
    let subtitle: String?
    let symbol: String

    init(_ title: String, subtitle: String? = nil, symbol: String) {
        self.title = title
        self.subtitle = subtitle
        self.symbol = symbol
    }

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.title3.weight(.semibold))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                if let subtitle {
                    Text(subtitle)
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer(minLength: 8)

            Image(systemName: "arrow.right")
                .font(.body.weight(.semibold))
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 8)
        .foregroundStyle(.white)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(subtitle ?? "")
    }
}

extension View {
    func fluencyProminentButtonStyle(tint: Color = FluencyDesign.prominentActionTint) -> some View {
        buttonStyle(.borderedProminent)
            .tint(tint)
            .controlSize(.large)
            .frame(minHeight: 44)
    }

    func fluencySecondaryButtonStyle() -> some View {
        modifier(FluencySecondaryButtonStyleModifier())
    }
}

private struct FluencySecondaryButtonStyleModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .buttonStyle(.borderedProminent)
            .tint(FluencyDesign.secondaryActionTint)
            .foregroundStyle(.white)
            .controlSize(.large)
            .frame(minHeight: 44)
    }
}

struct FixtureBadge: View {
    #if DEBUG
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.designPreviewReduceTransparency) private var previewReduceTransparency
    #endif
    let action: (() -> Void)?

    init(action: (() -> Void)? = nil) {
        self.action = action
    }

    @ViewBuilder
    var body: some View {
        #if DEBUG
        Group {
            if let action {
                Button(action: action) {
                    badgeLabel
                }
                .buttonStyle(.plain)
                .accessibilityHint("Opens the design-state browser")
            } else {
                badgeLabel
            }
        }
        #else
        EmptyView()
        #endif
    }

    #if DEBUG
    private var badgeLabel: some View {
        Label("Design fixture", systemImage: "paintbrush.pointed")
            .font(.caption.weight(.medium))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background {
                if reduceTransparency || previewReduceTransparency {
                    Capsule().fill(.background.secondary)
                } else {
                    Capsule().fill(.thinMaterial)
                }
            }
            .accessibilityLabel("Design fixture using sample data")
    }
    #endif
}

struct FeedbackBanner: View {
    enum Kind {
        case success
        case warning
        case correction
        case error

        var symbol: String {
            switch self {
            case .success: "checkmark.circle.fill"
            case .warning: "exclamationmark.triangle.fill"
            case .correction: "text.badge.checkmark"
            case .error: "xmark.octagon.fill"
            }
        }

        var color: Color {
            switch self {
            case .success: .green
            case .warning, .correction: .orange
            case .error: .red
            }
        }
    }

    let kind: Kind
    let title: String
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: kind.symbol)
                .font(.title3)
                .foregroundStyle(kind.color)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(kind.color.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .stroke(kind.color.opacity(0.75), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            SANAccessibility.text(markingSANIn: "\(title). \(message)")
        )
    }
}
