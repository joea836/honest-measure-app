import Observation
import StoreKit
import SwiftUI

/// The one thing for sale: a single payment that unlocks every job for good.
@MainActor
@Observable
final class Shop {
    /// Must match the in-app purchase set up in App Store Connect.
    static let productID = "uk.co.strawberryworks.honestmeasure.pro"

    enum PriceState: Equatable {
        case loading
        case ready(String)
        /// The App Store could not be reached, or the purchase is not set up yet.
        case unavailable
    }

    private(set) var isPro: Bool
    private(set) var price = PriceState.loading
    private(set) var isBusy = false
    /// Something to tell the buyer: a failed payment, a purchase waiting for approval.
    var notice: LocalizedStringKey?

    private var product: Product?
    private var updates: Task<Void, Never>?
    private static let rememberedKey = "ownsPro"

    init() {
        if AppLaunch.isUITesting {
            // Tests never talk to the App Store.
            isPro = AppLaunch.startsUnlocked
            price = .ready("$24.99")
            return
        }
        // Remembered from last time, so a paid-for app opens unlocked straight away with no signal.
        isPro = UserDefaults.standard.bool(forKey: Self.rememberedKey)
        updates = Task { [weak self] in
            for await result in StoreKit.Transaction.updates {
                if case .verified(let transaction) = result {
                    await transaction.finish()
                }
                await self?.checkOwnership()
            }
        }
        Task {
            await checkOwnership()
            await loadPrice()
        }
    }

    private func setPro(_ owned: Bool) {
        isPro = owned
        UserDefaults.standard.set(owned, forKey: Self.rememberedKey)
    }

    /// Asks the phone whether this Apple account owns the unlock. Works offline.
    func checkOwnership() async {
        guard !AppLaunch.isUITesting else { return }
        var owned = false
        for await result in StoreKit.Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == Self.productID,
               transaction.revocationDate == nil {
                owned = true
            }
        }
        setPro(owned)
    }

    func loadPrice() async {
        guard !AppLaunch.isUITesting else { return }
        price = .loading
        do {
            let found = try await Product.products(for: [Self.productID])
            if let first = found.first {
                product = first
                price = .ready(first.displayPrice)
            } else {
                price = .unavailable
            }
        } catch {
            price = .unavailable
        }
    }

    func buy() async {
        if AppLaunch.isUITesting {
            isPro = true
            return
        }
        guard let product, !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        notice = nil
        do {
            switch try await product.purchase() {
            case .success(let result):
                if case .verified(let transaction) = result {
                    setPro(true)
                    await transaction.finish()
                } else {
                    notice = "The App Store could not confirm the purchase. Try Restore purchase in a minute."
                }
            case .pending:
                notice = "Waiting for approval. Every job unlocks as soon as it comes through."
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            notice = "The purchase did not go through. Check your connection and try again."
        }
    }

    /// For someone who has paid before and is on a new phone, or has reinstalled the app.
    func restore() async {
        guard !AppLaunch.isUITesting, !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        notice = nil
        do {
            try await AppStore.sync()
        } catch {
            notice = "The App Store could not be reached. Check your connection and try again."
            return
        }
        await checkOwnership()
        if !isPro {
            notice = "No purchase was found for this Apple account."
        }
    }
}
