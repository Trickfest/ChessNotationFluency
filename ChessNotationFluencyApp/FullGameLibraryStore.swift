import ChessNotationFluencyCore
import StoreKit
import SwiftUI

@MainActor
@Observable
final class FullGameLibraryStore {
    static let productID = "com.trickfest.ChessNotationFluency.fullGameLibrary"

    private static let restoreEntitlementRetryDelays: [Duration] = [
        .milliseconds(250),
        .milliseconds(500),
        .seconds(1),
    ]

    enum Status: Equatable {
        case loading
        case locked
        case purchasing
        case pending
        case unlocked
        case unavailable
        case failed(String)
    }

    private(set) var status: Status
    private(set) var entitlement: TrainingCatalogEntitlement
    private(set) var product: Product?
    @ObservationIgnored private var transactionUpdatesTask: Task<Void, Never>?
    @ObservationIgnored private let forcedEntitlement: TrainingCatalogEntitlement?

    init(arguments: [String] = ProcessInfo.processInfo.arguments) {
        #if DEBUG
        if arguments.contains("-functionalFullLibraryUnlocked") {
            forcedEntitlement = .fullLibrary
            entitlement = .fullLibrary
            status = .unlocked
        } else if arguments.contains("-functionalStarterLibrary") {
            forcedEntitlement = .starter
            entitlement = .starter
            status = .locked
        } else {
            forcedEntitlement = nil
            entitlement = .starter
            status = .loading
        }
        #else
        forcedEntitlement = nil
        entitlement = .starter
        status = .loading
        #endif

        guard forcedEntitlement == nil else { return }
        transactionUpdatesTask = observeTransactionUpdates()
        Task { await prepare() }
    }

    deinit {
        transactionUpdatesTask?.cancel()
    }

    var isUnlocked: Bool { entitlement == .fullLibrary }
    var canPurchase: Bool {
        guard product != nil else { return false }
        return switch status {
        case .locked, .failed: true
        default: false
        }
    }
    var isWorking: Bool { status == .loading || status == .purchasing }
    var canRetryAvailability: Bool { status == .unavailable && !isUnlocked }

    var displayPrice: String? { product?.displayPrice }

    var statusDescription: String {
        switch status {
        case .loading: "Checking purchases…"
        case .locked: "Two starter games included"
        case .purchasing: "Completing purchase…"
        case .pending: "Purchase awaiting approval"
        case .unlocked: "Full library unlocked"
        case .unavailable: "Purchase temporarily unavailable"
        case let .failed(message): message
        }
    }

    func prepare() async {
        guard forcedEntitlement == nil else { return }
        await refreshEntitlement()
        await loadProduct()
    }

    func purchase() async {
        guard forcedEntitlement == nil,
              let product,
              !isUnlocked
        else { return }

        status = .purchasing
        do {
            switch try await product.purchase() {
            case let .success(result):
                let transaction = try verified(result)
                guard transaction.productID == Self.productID else {
                    status = .failed("The purchase could not be completed.")
                    return
                }
                apply(transaction)
                await transaction.finish()
            case .pending:
                status = .pending
            case .userCancelled:
                status = .locked
            @unknown default:
                status = .failed("The purchase could not be completed.")
            }
        } catch {
            status = .failed("The purchase could not be completed. Try again.")
        }
    }

    func retryAvailability() async {
        guard forcedEntitlement == nil, !isUnlocked else { return }
        status = .loading
        await prepare()
    }

    func restorePurchases() async {
        guard forcedEntitlement == nil else { return }
        status = .loading
        do {
            try await AppStore.sync()
            await refreshEntitlement(retryDelays: Self.restoreEntitlementRetryDelays)
            if product == nil {
                await loadProduct()
            }
        } catch {
            status = isUnlocked
                ? .unlocked
                : .failed("Purchases could not be restored. Try again.")
        }
    }

    func refreshEntitlement() async {
        await refreshEntitlement(retryDelays: [])
    }

    private func refreshEntitlement(retryDelays: [Duration]) async {
        guard forcedEntitlement == nil else { return }
        if let currentTransaction = await currentEntitlementTransaction() {
            apply(currentTransaction)
            return
        }

        // AppStore.sync() can return just before a restored entitlement appears.
        // Retry the current entitlement rather than consulting transaction
        // history, which may contain a purchase that is no longer shared.
        for delay in retryDelays {
            do {
                try await Task.sleep(for: delay)
            } catch {
                return
            }

            if let currentTransaction = await currentEntitlementTransaction() {
                apply(currentTransaction)
                return
            }
        }

        setEntitlement(.starter)
    }

    private func currentEntitlementTransaction() async -> StoreKit.Transaction? {
        for await result in StoreKit.Transaction.currentEntitlements {
            guard case let .verified(transaction) = result,
                  transaction.productID == Self.productID
            else { continue }
            return transaction
        }
        return nil
    }

    private func apply(_ transaction: StoreKit.Transaction) {
        setEntitlement(transaction.revocationDate == nil ? .fullLibrary : .starter)
    }

    private func setEntitlement(_ newEntitlement: TrainingCatalogEntitlement) {
        entitlement = newEntitlement
        status = newEntitlement == .fullLibrary ? .unlocked : .locked
    }

    private func observeTransactionUpdates() -> Task<Void, Never> {
        Task { [weak self] in
            for await result in StoreKit.Transaction.updates {
                guard !Task.isCancelled else { return }
                if case let .verified(transaction) = result,
                   transaction.productID == Self.productID {
                    self?.apply(transaction)
                    await transaction.finish()
                }
            }
        }
    }

    private func loadProduct() async {
        do {
            product = try await Product.products(for: [Self.productID]).first
            if product == nil, !isUnlocked {
                status = .unavailable
            }
        } catch {
            if !isUnlocked {
                status = .unavailable
            }
        }
    }

    private func verified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case let .verified(value): value
        case .unverified: throw StoreError.failedVerification
        }
    }

    private enum StoreError: Error {
        case failedVerification
    }
}
