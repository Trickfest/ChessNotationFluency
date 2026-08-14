import Foundation
import Observation

#if os(iOS)
import GameController
#endif

/// Tracks whether the current device has a physical keyboard available.
///
/// iPhone and iPad use Game Controller's coalesced keyboard lifecycle. macOS
/// always reports a physical keyboard path because keyboard entry is the
/// platform default even when the specific hardware changes.
@MainActor
@Observable
final class PhysicalKeyboardMonitor {
    typealias AvailabilityProvider = @MainActor () -> Bool

    private(set) var isPhysicalKeyboardAvailable: Bool

    #if os(iOS)
    @ObservationIgnored private let notificationCenter: NotificationCenter
    @ObservationIgnored private let availabilityProvider: AvailabilityProvider
    // NotificationCenter's opaque observer token predates Sendable. The array
    // is populated once on the main actor and only read during nonisolated
    // deinitialization; it is never mutated concurrently.
    @ObservationIgnored nonisolated(unsafe) private var observerTokens: [NSObjectProtocol] = []
    #endif

    #if os(iOS)
    /// Creates a live monitor.
    ///
    /// The injectable notification center and availability provider let tests
    /// drive the same refresh path without connecting keyboard hardware.
    init(
        notificationCenter: NotificationCenter = .default,
        availabilityProvider: @escaping AvailabilityProvider = {
            GCKeyboard.coalesced != nil
        }
    ) {
        self.notificationCenter = notificationCenter
        self.availabilityProvider = availabilityProvider
        isPhysicalKeyboardAvailable = availabilityProvider()

        observerTokens = [
            notificationCenter.addObserver(
                forName: .GCKeyboardDidConnect,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.refreshAvailability()
                }
            },
            notificationCenter.addObserver(
                forName: .GCKeyboardDidDisconnect,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.refreshAvailability()
                }
            },
        ]
    }
    #else
    init() {
        isPhysicalKeyboardAvailable = true
    }
    #endif

    #if os(iOS)
    /// Re-queries the coalesced keyboard state.
    ///
    /// This internal seam is also useful to tests that inject a deterministic
    /// availability provider.
    func refreshAvailability() {
        isPhysicalKeyboardAvailable = availabilityProvider()
    }

    deinit {
        for token in observerTokens {
            notificationCenter.removeObserver(token)
        }
    }
    #endif
}
