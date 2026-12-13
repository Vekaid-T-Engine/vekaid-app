import Foundation
import StoreKit

/// VEKAID Premium with StoreKit 2. The product identifiers are fixed here; every price, period and
/// state comes from StoreKit. No price is written in the app.
///
/// Environments (COMMERCIAL-PREREQUISITES.md):
/// - Xcode runs and hosted tests use `StoreKit/VEKAIDStoreKitTest.storekit`, a local
///   configuration with test values only: no real transaction, nothing charged.
/// - Sandbox and production need the products created in App Store Connect, which needs the
///   paid Apple Developer Program. Until then StoreKit returns no product and the paywall says so.
enum NativeSubscriptionCatalog {
    static let monthly = "com.vekaid.app.premium.monthly"
    static let yearly = "com.vekaid.app.premium.yearly"
    static let identifiers = [monthly, yearly]
    static let groupName = "VEKAID Premium"

    /// Whole-percent saving of the yearly plan against twelve monthly payments, computed from the
    /// two StoreKit prices. Nil when either price is missing or the yearly plan saves nothing.
    static func yearlySavingsPercent(monthly: Decimal, yearly: Decimal) -> Int? {
        let twelve = monthly * 12
        guard monthly > 0, yearly > 0, yearly < twelve else { return nil }
        let ratio = NSDecimalNumber(decimal: (twelve - yearly) / twelve).doubleValue
        let percent = Int((ratio * 100).rounded(.down))
        return percent > 0 ? percent : nil
    }

    /// Monthly first, then yearly; anything unknown is dropped.
    static func ordered<T>(_ items: [T], id: (T) -> String) -> [T] {
        identifiers.compactMap { wanted in items.first { id($0) == wanted } }
    }
}

@MainActor
final class NativeSubscriptionStore: ObservableObject {
    enum LoadState: Equatable { case idle, loading, loaded, unavailable, failed }
    enum Notice: Equatable { case purchased, restored, nothingToRestore, pending, failed }
    /// Where StoreKit says the app runs. Nil when StoreKit could not tell (for example a
    /// simulator preview without App Store account): the app then treats it as not production.
    enum Environment: String, Equatable { case xcode = "Xcode", sandbox = "Sandbox", production = "Production" }

    @Published private(set) var products: [Product] = []
    @Published private(set) var state: LoadState = .idle
    @Published private(set) var activeProductID: String?
    @Published private(set) var environment: Environment?
    @Published var notice: Notice?
    @Published private(set) var busy = false

    private var updates: Task<Void, Never>?

    init() {
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result { await transaction.finish() }
                await self?.refreshEntitlements()
            }
        }
    }

    deinit { updates?.cancel() }

    var isPremium: Bool { activeProductID != nil }
    var isTestEnvironment: Bool { environment != .production }

    func product(_ id: String) -> Product? { products.first { $0.id == id } }

    var yearlySavingsPercent: Int? {
        guard let month = product(NativeSubscriptionCatalog.monthly), let year = product(NativeSubscriptionCatalog.yearly) else { return nil }
        return NativeSubscriptionCatalog.yearlySavingsPercent(monthly: month.price, yearly: year.price)
    }

    func load() async {
        guard state != .loading else { return }
        state = .loading
        do {
            let found = try await Product.products(for: NativeSubscriptionCatalog.identifiers)
            products = NativeSubscriptionCatalog.ordered(found) { $0.id }
            state = products.isEmpty ? .unavailable : .loaded
        } catch {
            products = []
            state = .failed
        }
        await refreshEntitlements()
        Task { await self.loadEnvironment() }
    }

    func purchase(_ product: Product) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                guard case .verified(let transaction) = verification else { notice = .failed; return }
                await transaction.finish()
                await refreshEntitlements()
                notice = .purchased
            case .pending:
                notice = .pending
            case .userCancelled:
                break
            @unknown default:
                notice = .failed
            }
        } catch {
            notice = .failed
        }
    }

    /// App Review 3.1.1: a visible restore. `AppStore.sync` asks the user to authenticate.
    func restore() async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            notice = isPremium ? .restored : .nothingToRestore
        } catch {
            notice = .failed
        }
    }

    /// Only verified, unrevoked, unexpired transactions of this catalog count.
    func refreshEntitlements() async {
        var active: String?
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result,
                  NativeSubscriptionCatalog.identifiers.contains(transaction.productID),
                  transaction.revocationDate == nil else { continue }
            if let expiry = transaction.expirationDate, expiry < .now { continue }
            active = transaction.productID
        }
        activeProductID = active
    }

    private func loadEnvironment() async {
        guard let result = try? await AppTransaction.shared, case .verified(let app) = result else { return }
        environment = Environment(rawValue: app.environment.rawValue)
    }
}
