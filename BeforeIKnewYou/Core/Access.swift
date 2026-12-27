import Foundation

/// What someone without a plan can still do. One card is free, start to finish.
/// Nothing already saved is ever behind this.
extension GameState {
    /// A card swapped by the redraw doesn't count; the one that replaced it does.
    var usedFreeCard: Bool { people.contains { $0.deals.contains { !$0.redrawn } } }
}

extension Game {
    /// Whether flipping a new card for this person needs a plan. A redraw never does.
    func needsPlan(forCardFor id: UUID, entitled: Bool) -> Bool {
        !entitled && state.usedFreeCard && state.pendingRedraw?.personID != id
    }

    func needsPlanToAddSomeone(entitled: Bool) -> Bool { !entitled && state.usedFreeCard }
}

enum PlanKind: String, Codable { case yearly, monthly }

/// One plan as the paywall shows it. Every price comes from Apple.
struct Offer: Identifiable, Equatable {
    var id: String
    var kind: PlanKind
    var price: Decimal
    var displayPrice: String
    /// The yearly price divided by twelve.
    var perMonth: String?
    /// Only filled in when this person can still have the free trial.
    var trialDays: Int?
    /// "2 free weeks", from Apple's trial length.
    var trialWords: String?

    /// How much yearly saves against twelve months, as a whole percent. Nil when it saves nothing.
    static func saving(yearly: Decimal, monthly: Decimal) -> Int? {
        let twelve = monthly * 12
        guard twelve > 0, yearly < twelve else { return nil }
        let percent = ((twelve - yearly) / twelve * 100 as NSDecimalNumber).doubleValue
        let whole = Int(percent.rounded(.down))
        return whole > 0 ? whole : nil
    }
}

/// What they're paying for, remembered so being offline never locks them out.
struct PlanStatus: Codable, Equatable {
    var kind: PlanKind
    var trial = false
    var expires: Date?
    var willRenew = true
    /// Apple couldn't take the money and is still trying.
    var paymentProblem = false
    /// What the next charge costs.
    var renewPrice: String?

    /// How long a renewing plan is trusted past its date when Apple can't be asked.
    static let offlineDays = 7.0

    /// `live` is what Apple says now. `answered` is whether Apple could be asked at all.
    static func resolve(live: PlanStatus?, answered: Bool, cached: PlanStatus?, now: Date) -> PlanStatus? {
        if let live { return live }
        guard !answered, let cached, let expires = cached.expires else { return nil }
        let leeway = cached.willRenew ? offlineDays * 86_400 : 0
        return expires.addingTimeInterval(leeway) > now ? cached : nil
    }
}

/// The promise of a warning two days before the trial turns into a charge.
enum TrialNotice {
    static func date(expires: Date, zone: TimeZone) -> Date {
        LocalDay(expires, in: zone).adding(-2).date(hour: 10, in: zone)
    }

    static func line(_ status: PlanStatus, zone: TimeZone) -> String {
        let day = status.expires.map { LocalDay($0, in: zone).short } ?? "soon"
        let price = status.renewPrice.map { "You’ll pay \($0) on \(day)" } ?? "You’ll be charged on \(day)"
        return "\(price) unless you cancel."
    }
}
