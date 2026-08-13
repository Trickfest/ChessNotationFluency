import SwiftUI

struct AppFoundationView: View {
    @Bindable var model: FluencyPrototypeModel

    var body: some View {
        Group {
            if let profileGateState = model.profileGateState {
                switch profileGateState {
                case .welcome, .choice:
                    PrototypeOnboardingView(model: model)
                case .resolving:
                    ProfileResolvingView(model: model)
                case .unavailable:
                    ProfileUnavailableView(model: model)
                }
            } else {
                switch model.journey {
                case .browsing:
                    BrowsingShellView(model: model)
                case .training:
                    TrainingPrototypeView(model: model)
                case let .summary(endedEarly):
                    SessionSummaryView(model: model, endedEarly: endedEarly)
                }
            }
        }
        .tint(FluencyDesign.accent)
        .designPreviewEnvironment(model: model)
        #if os(macOS)
        .frame(minWidth: 760, minHeight: 520)
        #endif
        .accessibilityIdentifier("app-root")
        .overlay(alignment: .bottomLeading) {
            Text(model.designScenario.rawValue)
                .font(.caption2)
                .frame(width: 1, height: 1)
                .opacity(0.01)
                .accessibilityIdentifier("design-state-id")
                .accessibilityLabel("Design state")
                .accessibilityValue(model.designScenario.rawValue)
        }
        .sheet(isPresented: $model.isImportExplanationPresented) {
            ImportPGNExplanationView()
        }
        #if DEBUG
        .sheet(isPresented: $model.isDesignBrowserPresented) {
            DesignStateBrowserView(model: model)
        }
        #endif
    }
}
