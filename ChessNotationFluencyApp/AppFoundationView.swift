import SwiftUI

struct AppFoundationView: View {
    @Bindable var model: FluencyPrototypeModel
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(AppDisplayPreferenceKeys.appearance) private var appearance: AppAppearance = .system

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
        .preferredColorScheme(appearance.colorScheme)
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
        #if DEBUG
        .overlay(alignment: .bottomLeading) {
            if exposesAutomationStateMarkers {
                VStack(spacing: 0) {
                    Text(model.designScenario.rawValue)
                        .accessibilityIdentifier("design-state-id")
                        .accessibilityLabel("Design state")
                        .accessibilityValue(model.designScenario.rawValue)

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

                        Text(model.liveMoveAccessibilityAnnouncement?.text ?? "")
                            .accessibilityIdentifier("live-move-accessibility-announcement")
                            .accessibilityLabel("Live move accessibility announcement")
                            .accessibilityValue(
                                model.liveMoveAccessibilityAnnouncement?.text ?? ""
                            )

                        Text(String(model.liveMoveAccessibilityAnnouncement?.id ?? 0))
                            .accessibilityIdentifier("live-move-accessibility-announcement-id")
                            .accessibilityLabel("Live move accessibility announcement identifier")
                            .accessibilityValue(
                                String(model.liveMoveAccessibilityAnnouncement?.id ?? 0)
                            )
                    }
                }
                .font(.caption2)
                .frame(width: 1, height: 1)
                .opacity(0.01)
            }
        }
        #endif
        .sheet(isPresented: $model.isImportPGNPresented) {
            ImportPGNView(model: model)
        }
        #if DEBUG
        .sheet(isPresented: $model.isDesignBrowserPresented) {
            DesignStateBrowserView(model: model)
        }
        #endif
    }

    #if DEBUG
    /// Invisible state markers are test instrumentation, not product content.
    /// Keep them available to the fixture and functional UI suites without
    /// letting VoiceOver encounter them in an ordinary Xcode-launched build.
    private var exposesAutomationStateMarkers: Bool {
        let arguments = ProcessInfo.processInfo.arguments
        return arguments.contains("-designState")
            || arguments.contains("-functionalUITest")
    }
    #endif
}
