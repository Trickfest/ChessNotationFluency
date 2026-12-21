import SwiftUI

struct AppFoundationView: View {
    @Bindable var model: FluencyAppModel
    let preferredColorScheme: ColorScheme?
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if let profileGateState = model.profileGateState {
                switch profileGateState {
                case .welcome:
                    ProfileOnboardingView(model: model)
                case .resolving:
                    ProfileResolvingView(model: model)
                case .unavailable:
                    ProfileUnavailableView(model: model)
                }
            } else {
                switch model.journey {
                case .browsing:
                    BrowsingShellView(model: model, preferredColorScheme: preferredColorScheme)
                case .playAndRecord:
                    playAndRecord
                case .training:
                    TrainingView(model: model)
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
        .onChange(of: model.journey) { _, _ in
            model.resumePendingProfileEnvironmentRefresh()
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
        .alert("Practice statistics were reset", isPresented: $model.isPracticeResetNoticePresented) {
            Button("Start New Practice") { model.startRememberedPractice() }
            Button("OK", role: .cancel) {}
        } message: {
            Text("Statistics were reset on another device. This session won’t be added to your new history.")
        }
        .sheet(isPresented: $model.isImportPGNPresented) {
            ImportPGNView(model: model)
                .preferredColorScheme(preferredColorScheme)
        }
        #if DEBUG
        .sheet(isPresented: $model.isDesignBrowserPresented) {
            DesignStateBrowserView(model: model)
                .preferredColorScheme(preferredColorScheme)
        }
        #endif
    }

    @ViewBuilder
    private var playAndRecord: some View {
        let controller = model.scoresheet
        let screen = PlayAndRecordView(
            model: controller,
            onExit: model.exitPlayAndRecord,
            onSaveToLibrary: model.saveCompletedGame
        )
        .environment(\.scoresheetKeyboardAvailable, model.hasPhysicalKeyboard)
        if model.isUsingDesignFixtures {
            #if DEBUG
            VStack(spacing: 0) {
                screen.allowsHitTesting(false)
                FixtureBadge(action: model.showDesignBrowser)
            }
            #endif
        } else {
            screen
                .task { await controller.load() }
                .onChange(of: scenePhase, initial: true) { _, phase in
                    controller.sceneActive(phase == .active)
                }
                .onDisappear { controller.sceneActive(false) }
                #if os(iOS)
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.didReceiveMemoryWarningNotification)) { _ in
                    controller.memoryWarning()
                }
                #endif
        }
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
