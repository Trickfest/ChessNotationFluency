import SwiftUI

struct AppFoundationView: View {
    @Bindable var model: FluencyPrototypeModel
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if let profileGateState = model.profileGateState {
                switch profileGateState {
                case .welcome:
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
        .task {
            await model.prepareProfileIfNeeded()
            await model.refreshProfileFromICloudIfAvailable()
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { @MainActor in
                await model.refreshProfileFromICloudIfAvailable()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSUbiquityIdentityDidChange)) { _ in
            Task { @MainActor in
                await model.prepareProfileIfNeeded(forceRefresh: true)
                await model.refreshProfileFromICloudIfAvailable()
            }
        }
        #if os(macOS)
        .frame(minWidth: 760, minHeight: 520)
        #endif
        .accessibilityIdentifier("app-root")
        .overlay(alignment: .bottomLeading) {
            VStack(spacing: 0) {
                Text(model.designScenario.rawValue)
                    .accessibilityIdentifier("design-state-id")
                    .accessibilityLabel("Design state")
                    .accessibilityValue(model.designScenario.rawValue)

                #if DEBUG
                if model.isLiveTrainingSession {
                    Text(model.liveSessionPhase)
                        .accessibilityIdentifier("live-session-phase")
                        .accessibilityLabel("Live session phase")
                        .accessibilityValue(model.liveSessionPhase)

                    Text(model.liveDisplayedBoardFEN)
                        .accessibilityIdentifier("live-board-fen")
                        .accessibilityLabel("Live displayed board position")
                        .accessibilityValue(model.liveDisplayedBoardFEN)

                    Text(model.liveMoveReplayStage.rawValue)
                        .accessibilityIdentifier("live-move-replay-stage")
                        .accessibilityLabel("Live move replay stage")
                        .accessibilityValue(model.liveMoveReplayStage.rawValue)
                }
                #endif
            }
            .font(.caption2)
            .frame(width: 1, height: 1)
            .opacity(0.01)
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
