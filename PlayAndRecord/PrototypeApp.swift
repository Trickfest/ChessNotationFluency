import SwiftUI

@main
struct PrototypeApp: App {
    @State private var model = PlayController(store: Self.localStore())
    @Environment(\.scenePhase) private var phase

    private static func localStore() -> GameStore {
        #if DEBUG
        if let id = ProcessInfo.processInfo.environment["PLAY_RECORD_TEST_ID"].flatMap(UUID.init(uuidString:)) {
            return GameStore(directory: FileManager.default.temporaryDirectory.appending(path: id.uuidString))
        }
        #endif
        return GameStore()
    }

    var body: some Scene {
        #if os(macOS)
        Window("Play & Record", id: "main") {
            content.frame(minWidth: 390, minHeight: 510)
        }
        .defaultSize(width: 910, height: 700)
        #else
        WindowGroup {
            content
                .onReceive(NotificationCenter.default.publisher(
                    for: UIApplication.didReceiveMemoryWarningNotification
                )) { _ in model.memoryWarning() }
        }
        #endif
    }

    @ViewBuilder private var content: some View {
        if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil {
            PrototypeRoot(model: model)
                .tint(.teal)
                .task { if model.loadState == .loading { await model.load() } }
                .onChange(of: phase, initial: true) { _, value in model.sceneActive(value == .active) }
        }
    }
}
