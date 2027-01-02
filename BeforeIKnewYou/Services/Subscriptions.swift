import Foundation
import Observation
import StoreKit

/// Apple's StoreKit and nothing else: what can be bought, and what this person has.
@MainActor @Observable
final class Subscriptions {
    static let yearlyID = "com.shriyanth.whileyourehere.yearly"
    static let monthlyID = "com.shriyanth.whileyourehere.monthly"

    enum Outcome: Equatable { case bought, cancelled, waiting, failed }

    private(set) var offers: [Offer] = []
    private(set) var loading = false
    private(set) var status: PlanStatus?

    /// Called whenever what they have may have changed.
    @ObservationIgnored var changed: () -> Void = {}
    /// Debug screenshots and tests say what the answer is instead of asking Apple.
    @ObservationIgnored private let override: Bool?
    @ObservationIgnored private let fixedOffers: [Offer]?
    @ObservationIgnored private var products: [String: Product] = [:]
    @ObservationIgnored private var listeners: [Task<Void, Never>] = []
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let now: () -> Date
    private static let cacheKey = "plan"

    /// Nothing is for sale: everyone has everything, and StoreKit is never asked.
    let everyoneFree: Bool

    var entitled: Bool { override ?? (everyoneFree || status != nil) }

    init(override: Bool? = nil, everyoneFree: Bool = false, fixedOffers: [Offer]? = nil, status: PlanStatus? = nil,
         defaults: UserDefaults = .standard, now: @escaping () -> Date) {
        self.override = override
        self.everyoneFree = everyoneFree
        self.fixedOffers = fixedOffers
        self.defaults = defaults
        self.now = now
        // Start from what was true last time, so a paid plan is there before Apple answers.
        self.status = status ?? (override == nil && !everyoneFree ? PlanStatus.resolve(live: nil, answered: false, cached: cached(), now: now()) : nil)
        if let fixedOffers { offers = fixedOffers }
    }

    /// Watches for renewals, cancellations, refunds and purchases made elsewhere.
    func start() {
        guard override == nil, !everyoneFree, listeners.isEmpty else { return }
        listeners = [
            Task { [weak self] in
                for await result in Transaction.updates {
                    if case .verified(let transaction) = result { await transaction.finish() }
                    await self?.refresh()
                }
            },
            Task { [weak self] in
                for await _ in Product.SubscriptionInfo.Status.updates { await self?.refresh() }
            },
        ]
        Task { await refresh() }
    }

    func stop() {
        listeners.forEach { $0.cancel() }
        listeners = []
    }

    // MARK: Prices

    func load() async {
        guard fixedOffers == nil, !everyoneFree, !loading else { return }
        loading = true
        defer { loading = false }
        let found = (try? await Product.products(for: [Self.yearlyID, Self.monthlyID])) ?? []
        guard found.count == 2 else {
            offers = []
            return
        }
        var list: [Offer] = []
        for product in found {
            products[product.id] = product
            let kind: PlanKind = product.id == Self.yearlyID ? .yearly : .monthly
            var offer = Offer(id: product.id, kind: kind, price: product.price, displayPrice: product.displayPrice)
            if kind == .yearly { offer.perMonth = (product.price / 12).formatted(product.priceFormatStyle) }
            if let subscription = product.subscription, let intro = subscription.introductoryOffer,
               intro.paymentMode == .freeTrial, await subscription.isEligibleForIntroOffer {
                let period = intro.period
                let each: Int = switch period.unit {
                case .day: 1
                case .week: 7
                case .month: 30
                case .year: 365
                @unknown default: 0
                }
                let unit: String = switch period.unit {
                case .day: "day"
                case .week: "week"
                case .month: "month"
                case .year: "year"
                @unknown default: "day"
                }
                offer.trialDays = each * period.value
                offer.trialWords = "\(period.value) free \(unit)\(period.value == 1 ? "" : "s")"
            }
            list.append(offer)
        }
        offers = list.sorted { $0.kind == .yearly && $1.kind == .monthly }
    }

    // MARK: What they have

    func refresh() async {
        guard override == nil, !everyoneFree else { return }
        var live: PlanStatus?
        // Includes plans in Apple's billing grace period.
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            live = Self.plan(from: transaction) ?? live
        }

        var answered = false
        if products.isEmpty {
            for product in (try? await Product.products(for: [Self.yearlyID, Self.monthlyID])) ?? [] {
                products[product.id] = product
            }
        }
        if let subscription = products.values.first?.subscription,
           let statuses = try? await subscription.status, !statuses.isEmpty {
            answered = true
            for item in statuses {
                // Apple's list of what they own can come back empty for a plan its own status says is
                // running, so either one is enough.
                if live == nil, item.state == .subscribed || item.state == .inGracePeriod,
                   case .verified(let transaction) = item.transaction {
                    live = Self.plan(from: transaction)
                }
                guard case .verified(let renewal) = item.renewalInfo else { continue }
                live?.willRenew = renewal.willAutoRenew
                live?.paymentProblem = item.state == .inGracePeriod || item.state == .inBillingRetryPeriod
                live?.renewPrice = products[renewal.autoRenewPreference ?? renewal.currentProductID]?.displayPrice
            }
        }
        // A refund ends it even when nothing else can be checked.
        for id in [Self.yearlyID, Self.monthlyID] {
            if case .verified(let last) = await Transaction.latest(for: id), last.revocationDate != nil { answered = true }
        }

        let next = PlanStatus.resolve(live: live, answered: answered, cached: cached(), now: now())
        status = next
        defaults.set(next.flatMap { try? JSONEncoder().encode($0) }, forKey: Self.cacheKey)
        changed()
    }

    /// Nil for anything that isn't one of the two plans, or was refunded.
    private static func plan(from transaction: Transaction) -> PlanStatus? {
        guard transaction.revocationDate == nil,
              transaction.productID == yearlyID || transaction.productID == monthlyID else { return nil }
        return PlanStatus(kind: transaction.productID == yearlyID ? .yearly : .monthly,
                          trial: transaction.offer?.type == .introductory, expires: transaction.expirationDate)
    }

    private func cached() -> PlanStatus? {
        defaults.data(forKey: Self.cacheKey).flatMap { try? JSONDecoder().decode(PlanStatus.self, from: $0) }
    }

    // MARK: Buying

    func buy(_ offer: Offer) async -> Outcome {
        guard let product = products[offer.id] else { return .failed }
        do {
            switch try await product.purchase() {
            case .success(let result):
                guard case .verified(let transaction) = result else { return .failed }
                await transaction.finish()
                await refresh()
                return .bought
            case .userCancelled: return .cancelled
            case .pending: return .waiting
            @unknown default: return .failed
            }
        } catch {
            return .failed
        }
    }

    /// Asks Apple to look again. True when there's a plan to give back.
    func restore() async -> Bool {
        guard override == nil else { return entitled }
        try? await AppStore.sync()
        await refresh()
        return entitled
    }
}
