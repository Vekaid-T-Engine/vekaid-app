import Foundation
import StoreKit

/// VEKAID Premium with StoreKit 2. The product identifiers are fixed here; every price, period and
/// state comes from StoreKit. No price is written in the app.
///
/// Environments (COMMERCIAL-PREREQUISITES.md):
/// - Xcode runs and hosted tests use `StoreKit/VEKAIDStoreKitTest.storekit`, a local
///   configuration with test values only: no real transaction, nothing charged.
/// - Sandbox and production need the products created in App Store Connect, which needs the
///   paid Apple Developer Program. The free-first release never offers paid purchases.
/// - Only verified Xcode StoreKit environments in DEBUG, or explicit hosted simulator tests,
///   may exercise purchase. Sandbox and production are disabled for the free launch.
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
    /// simulator preview without App Store account): unknown is never trusted for a real purchase.
    enum Environment: String, Equatable { case xcode = "Xcode", sandbox = "Sandbox", production = "Production" }

    @Published private(set) var products: [Product] = []
    @Published private(set) var state: LoadState = .idle
    @Published private(set) var activeProductID: String?
    @Published private(set) var environment: Environment?
    @Published var notice: Notice?
    @Published private(set) var busy = false

    private var updates: Task<Void, Never>?
    private let testingStoreKit: Bool

    init(testingStoreKit: Bool = false) {
        self.testingStoreKit = testingStoreKit
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result { await transaction.finish() }
                await self?.refreshEntitlements()
            }
        }
    }

    deinit { updates?.cancel() }

    var isPremium: Bool { activeProductID != nil }
    var isTestEnvironment: Bool { environment == .xcode }
    var mayOfferPurchases: Bool { Self.purchasesAllowed(in: environment, testingStoreKit: testingStoreKit) }

    static func purchasesAllowed(in environment: Environment?, testingStoreKit: Bool = false) -> Bool {
        #if DEBUG && targetEnvironment(simulator)
        // A simulator-only fixture may exercise the local StoreKit configuration. Explicitly
        // known sandbox/production environments never bypass the release gate.
        if environment == .xcode { return true }
        if environment == nil && testingStoreKit { return true }
        #endif
        return false
    }

    func product(_ id: String) -> Product? { products.first { $0.id == id } }

    var yearlySavingsPercent: Int? {
        guard let month = product(NativeSubscriptionCatalog.monthly), let year = product(NativeSubscriptionCatalog.yearly) else { return nil }
        return NativeSubscriptionCatalog.yearlySavingsPercent(monthly: month.price, yearly: year.price)
    }

    func load() async {
        guard state != .loading else { return }
        state = .loading
        // Without an App Store connection (CI simulator, Appetize) the request can stay pending
        // for ever (run 49055348919): after the timeout the paywall says the offers are unavailable.
        #if DEBUG && targetEnvironment(simulator)
        environment = await Self.detectEnvironment(timeout: 3)
        #endif
        guard mayOfferPurchases else {
            products = []
            state = .unavailable
            await refreshEntitlements()
            return
        }
        switch await Self.fetchProducts(timeout: Self.loadTimeout) {
        case .some(.success(let found)):
            products = NativeSubscriptionCatalog.ordered(found) { $0.id }
            state = products.isEmpty ? .unavailable : .loaded
        case .some(.failure):
            products = []
            state = .failed
        case .none:
            products = []
            state = .unavailable
        }
        await refreshEntitlements()
    }

    static let loadTimeout: TimeInterval = 10

    /// The products, the request's error, or nil when StoreKit did not answer in time. The
    /// request is not awaited past the timeout, even if StoreKit ignores cancellation.
    private static func fetchProducts(timeout: TimeInterval) async -> Result<[Product], Error>? {
        await NativeFirstAnswer.race(timeout: timeout) {
            do { return .success(try await Product.products(for: NativeSubscriptionCatalog.identifiers)) }
            catch { return .failure(error) }
        }
    }

    func purchase(_ product: Product) async {
        guard mayOfferPurchases, products.contains(where: { $0.id == product.id }), !busy else { return }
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

    private static func detectEnvironment(timeout: TimeInterval) async -> Environment? {
        let answer = await NativeFirstAnswer.race(timeout: timeout) { () -> Environment? in
            guard let result = try? await AppTransaction.shared, case .verified(let app) = result else { return nil }
            return Environment(rawValue: app.environment.rawValue)
        }
        return answer ?? nil
    }
}

/// Resolves with the operation's value, or nil after the timeout, whichever comes first; the
/// later one is ignored. Used where a system request may never answer.
enum NativeFirstAnswer {
    static func race<T>(timeout: TimeInterval, _ operation: @escaping () async -> T) async -> T? {
        let gate = Gate<T>()
        return await withCheckedContinuation { (continuation: CheckedContinuation<T?, Never>) in
            gate.set(continuation)
            Task { gate.resume(await operation()) }
            Task {
                try? await Task.sleep(nanoseconds: UInt64(max(0, timeout) * 1_000_000_000))
                gate.resume(nil)
            }
        }
    }

    private final class Gate<T>: @unchecked Sendable {
        private let lock = NSLock()
        private var continuation: CheckedContinuation<T?, Never>?

        func set(_ value: CheckedContinuation<T?, Never>) {
            lock.lock(); continuation = value; lock.unlock()
        }

        func resume(_ value: T?) {
            lock.lock()
            let pending = continuation
            continuation = nil
            lock.unlock()
            pending?.resume(returning: value)
        }
    }
}
