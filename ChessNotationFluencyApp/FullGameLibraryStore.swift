import ChessNotationFluencyCore
import StoreKit
import SwiftUI

@MainActor
@Observable
final class FullGameLibraryStore {
    static let productID = "com.trickfest.ChessNotationFluency.fullGameLibrary"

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
                await transaction.finish()
                await refreshEntitlement()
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
            await refreshEntitlement()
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
        guard forcedEntitlement == nil else { return }
        var unlocked = false
        for await result in Transaction.currentEntitlements {
            guard case let .verified(transaction) = result,
                  transaction.productID == Self.productID,
                  transaction.revocationDate == nil
            else { continue }
            unlocked = true
            break
        }
        entitlement = unlocked ? .fullLibrary : .starter
        status = unlocked ? .unlocked : .locked
    }

    private func observeTransactionUpdates() -> Task<Void, Never> {
        Task { [weak self] in
            for await result in Transaction.updates {
                guard !Task.isCancelled else { return }
                if case let .verified(transaction) = result,
                   transaction.productID == Self.productID {
                    await transaction.finish()
                    await self?.refreshEntitlement()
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
