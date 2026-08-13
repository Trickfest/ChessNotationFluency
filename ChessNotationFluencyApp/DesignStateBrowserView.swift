import SwiftUI

#if DEBUG
struct DesignStateBrowserView: View {
    @Bindable var model: FluencyPrototypeModel
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""

    private var filteredScenarios: [DesignScenario] {
        guard !searchText.isEmpty else { return DesignScenario.allCases }
        return DesignScenario.allCases.filter {
            $0.title.localizedStandardContains(searchText)
                || $0.detail.localizedStandardContains(searchText)
                || $0.rawValue.localizedStandardContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(model.designScenario.title)
                            .font(.headline)
                        Text(model.designScenario.rawValue)
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }

                    HStack {
                        Button("Previous", systemImage: "chevron.left") {
                            model.selectPreviousDesignScenario()
                        }
                        Spacer()
                        Text(positionLabel)
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Next", systemImage: "chevron.right") {
                            model.selectNextDesignScenario()
                        }
                        .labelStyle(.titleAndIcon)
                    }
                } header: {
                    Text("Current fixture")
                }

                Section("Appearance overrides") {
                    Picker("Color scheme", selection: $model.designColorScheme) {
                        ForEach(DesignColorScheme.allCases) { option in
                            Text(option.rawValue).tag(option)
                        }
                    }

                    Picker("Type size", selection: $model.designTypeSize) {
                        ForEach(DesignTypeSize.allCases) { option in
                            Text(option.rawValue).tag(option)
                        }
                    }

                    Toggle("Increase Contrast", isOn: $model.designIncreasedContrast)
                    Toggle("Reduce Transparency", isOn: $model.designReduceTransparency)
                    Toggle("Reduce Motion", isOn: $model.designReduceMotion)
                }

                ForEach(DesignStateGroup.allCases) { group in
                    let scenarios = filteredScenarios.filter { $0.group == group }
                    if !scenarios.isEmpty {
                        Section(group.rawValue) {
                            ForEach(scenarios) { scenario in
                                Button {
                                    model.applyDesignScenario(scenario)
                                    dismiss()
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: scenario.symbol)
                                            .foregroundStyle(.tint)
                                            .frame(width: 28)

                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(scenario.title)
                                                .foregroundStyle(.primary)
                                            Text(scenario.detail)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }

                                        Spacer(minLength: 4)
                                        if scenario == model.designScenario {
                                            Image(systemName: "checkmark")
                                                .foregroundStyle(.tint)
                                        }
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("design-state-\(scenario.rawValue)")
                            }
                        }
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Find a design state")
            .navigationTitle("Design States")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 560, idealWidth: 620, minHeight: 620, idealHeight: 760)
        #endif
    }

    private var positionLabel: String {
        guard let index = DesignScenario.allCases.firstIndex(of: model.designScenario) else {
            return "—"
        }
        return "\(index + 1) of \(DesignScenario.allCases.count)"
    }
}
#endif

private struct DesignPreviewEnvironmentModifier: ViewModifier {
    let model: FluencyPrototypeModel

    func body(content: Content) -> some View {
        content
            .preferredColorScheme(model.designColorScheme.preferredColorScheme)
            .transformEnvironment(\.dynamicTypeSize) { value in
                if let override = model.designTypeSize.dynamicTypeSize {
                    value = override
                }
            }
            .environment(\.designPreviewIncreasedContrast, model.designIncreasedContrast)
            .environment(\.designPreviewReduceTransparency, model.designReduceTransparency)
            .environment(\.designPreviewReduceMotion, model.designReduceMotion)
    }
}

private struct DesignPreviewIncreasedContrastKey: EnvironmentKey {
    static let defaultValue = false
}

private struct DesignPreviewReduceTransparencyKey: EnvironmentKey {
    static let defaultValue = false
}

private struct DesignPreviewReduceMotionKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var designPreviewIncreasedContrast: Bool {
        get { self[DesignPreviewIncreasedContrastKey.self] }
        set { self[DesignPreviewIncreasedContrastKey.self] = newValue }
    }

    var designPreviewReduceTransparency: Bool {
        get { self[DesignPreviewReduceTransparencyKey.self] }
        set { self[DesignPreviewReduceTransparencyKey.self] = newValue }
    }

    var designPreviewReduceMotion: Bool {
        get { self[DesignPreviewReduceMotionKey.self] }
        set { self[DesignPreviewReduceMotionKey.self] = newValue }
    }
}

extension View {
    func designPreviewEnvironment(model: FluencyPrototypeModel) -> some View {
        modifier(DesignPreviewEnvironmentModifier(model: model))
    }
}
