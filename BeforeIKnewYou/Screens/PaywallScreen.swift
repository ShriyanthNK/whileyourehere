import StoreKit
import SwiftUI

/// Apple's standard terms, and our privacy page.
enum Legal {
    static let terms = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let privacy = URL(string: "https://shriyanthnk.github.io/whileyourehere-site/privacy.html")!
}

struct PaywallScreen: View {
    let visit: PaywallVisit
    @Environment(AppModel.self) private var model
    @Environment(\.shortScreen) private var short
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var picked = PlanKind.yearly
    @State private var opened: Set<Int> = []
    @State private var working = false
    @State private var message: String?
    @State private var failed = false
    @State private var pictureHeight: CGFloat?

    var body: some View {
        if let person = model.state.person(visit.personID) {
            content(person)
                .task { await model.plan.load() }
        }
    }

    private var shrink: CGFloat { short ? 0.45 : 0.66 }
    private var offers: [Offer] { model.plan.offers }
    private var chosen: Offer? { offers.first { $0.kind == picked } ?? offers.first }
    private var yearly: Offer? { offers.first { $0.kind == .yearly } }
    private var monthly: Offer? { offers.first { $0.kind == .monthly } }
    /// Only yearly has a trial, and only for someone who hasn't had it.
    private var trialDays: Int? { chosen?.kind == .yearly ? chosen?.trialDays : nil }

    private func day(_ after: Int) -> String { model.game.today.adding(after).short }

    private func content(_ person: Person) -> some View {
        let world = person.world
        return ScrollView {
          VStack(spacing: 0) {
            picture(person)
                .allowsHitTesting(false)
                .padding(.horizontal, short ? 24 : 12)
                // Shrunk on the smallest phones, so the plans show without much scrolling.
                .fixedSize(horizontal: false, vertical: true)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { pictureHeight = $0 }
                .scaleEffect(shrink, anchor: .top)
                .frame(height: pictureHeight.map { $0 * shrink }, alignment: .top)
            Heading(text: "Get to know \(person.name) as a person", size: short ? 25 : 30, world: world, centered: true)
                .padding(.top, short ? 8 : 12)
            VStack(alignment: .leading, spacing: short ? 5 : 7) {
                line([.sibling, .friend].contains(World.relation(of: person))
                     ? "Hear stories you’ve never heard."
                     : "Hear stories you’ve never heard, from before you came along.", world)
                line("Every card, whenever you want", world)
                line("Unlimited redraws", world)
            }
            .padding(.top, short ? 6 : 10)
            if !offers.isEmpty {
                plans(world)
                if let days = trialDays, let price = chosen?.displayPrice { timeline(days: days, price: price, world: world) }
                questions(person)
                links
            }
          }
          .padding(.horizontal, 20)
          .padding(.top, 12)
          .padding(.bottom, 20)
          .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        // The page slides under this card, so it never looks like two halves.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            footer(world)
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .padding(.horizontal, 20)
                .padding(.top, 12)
                // "Not now" sits down into the home indicator's space, like the tabs do. Small phones have none.
                .padding(.bottom, short ? 4 : -16)
                .foregroundStyle(Color.ink)
                .frame(maxWidth: .infinity)
                .background {
                    UnevenRoundedRectangle(topLeadingRadius: 30, topTrailingRadius: 30)
                        .fill(.white)
                        .shadow(color: .black.opacity(0.14), radius: 12, y: -3)
                        .ignoresSafeArea(edges: .bottom)
                }
        }
        .foregroundStyle(world.ink)
        .font(.body())
        .background { PageBackground(color: world.background, scenery: world.theme.scenery) }
    }

    // MARK: The picture

    /// The card they just sent, the answer they just saved, or the newest of either.
    @ViewBuilder private func picture(_ person: Person) -> some View {
        let answers = model.displays(for: person.id)
        let answer = visit.reason == .firstCard ? nil
            : visit.reason == .firstAnswer ? answers.first : answers.first { !$0.find.isBlank }
        let cardID = model.state.openCard(for: person.id)?.cardID ?? person.kept.last?.cardID
        Group {
            if let answer {
                StuckFind(person: person, item: answer, number: model.turn(of: answer.find))
            } else if let card = cardID.flatMap(model.game.dealer.card) {
                MissionCard(person: person, card: card)
            }
        }
        // Smaller than on its own screen, so the price is close.
        .environment(\.shortScreen, true)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    private func line(_ text: String, _ world: World) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "heart.fill").font(.body.weight(.black)).foregroundStyle(world.strong)
                .padding(.top, 3).accessibilityHidden(true)
            BodyText(text: text, size: short ? 14 : 16, heavy: true)
        }
    }

    // MARK: Plans

    private func plans(_ world: World) -> some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 16)) : AnyLayout(HStackLayout(spacing: 11))
        let save = yearly.flatMap { year in monthly.flatMap { Offer.saving(yearly: year.price, monthly: $0.price) } }
        return layout {
            ForEach(offers) { offer in
                let selected = offer.kind == chosen?.kind
                Button { picked = offer.kind; message = nil; failed = false } label: {
                    VStack(spacing: 2) {
                        Text(offer.kind == .yearly ? "Yearly" : "Monthly").font(.body(16, heavy: true))
                        Text(offer.displayPrice).font(.head(30, world)).minimumScaleFactor(0.6).lineLimit(1)
                        Text(offer.kind == .yearly ? "a year" : "a month").font(.body(15))
                        if let each = offer.perMonth {
                            Text("\(each) a month").font(.body(13)).opacity(0.8).padding(.top, 2)
                        }
                    }
                    .foregroundStyle(Color.ink)
                    .padding(.vertical, short ? 10 : 14).padding(.horizontal, 8)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.white, in: .rect(cornerRadius: 22))
                    .overlay {
                        RoundedRectangle(cornerRadius: 22).strokeBorder(Color.ink, lineWidth: selected ? 5 : 0)
                    }
                    .overlay(alignment: .top) {
                        if offer.kind == .yearly, let save {
                            Text("Save \(save)%").font(.body(13, heavy: true)).foregroundStyle(.white)
                                .padding(.horizontal, 10).padding(.vertical, 3)
                                .background(Color.red, in: .capsule)
                                .offset(y: -11)
                        }
                    }
                    .contentShape(.rect(cornerRadius: 22))
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
                .accessibilityIdentifier(offer.kind == .yearly ? "plan yearly" : "plan monthly")
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, short ? 14 : 18)
    }

    private func timeline(days: Int, price: String, world: World) -> some View {
        let steps = [
            ("Today, \(day(0))", "Everything opens, you pay $0"),
            ("Day \(days - 2), \(day(days - 2))", "We remind you"),
            ("Day \(days), \(day(days))", "You pay \(price), unless you cancel"),
        ]
        return VStack(alignment: .leading, spacing: 14) {
            ForEach(Array(steps.enumerated()), id: \.offset) { i, step in
                HStack(alignment: .top, spacing: 12) {
                    Circle().fill(Color.dotColors[i]).overlay { Circle().strokeBorder(Color.ink, lineWidth: 3) }
                        .frame(width: 20, height: 20).padding(.top, 2).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 1) {
                        BodyText(text: step.0)
                        BodyText(text: step.1, size: 17, heavy: true)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .foregroundStyle(Color.ink)
        .padding(18)
        .background(.white, in: .rect(cornerRadius: 22))
        .padding(.top, 14)
    }

    // MARK: Questions

    private func questions(_ person: Person) -> some View {
        let forget = trialDays.map {
            "We remind you on day \($0 - 2), two days before you pay. If notifications are off, you’ll see it when you open the app. Cancel anytime in Settings."
        } ?? "It renews until you cancel. You can cancel anytime in this app’s Settings or your iPhone’s."
        let list = [
            ("What if I forget to cancel?", forget),
            ("What if \(person.name) doesn’t answer?", "The card stays open. Ask another time, in person or by text. Nothing is lost."),
            ("What happens to my stuff if I cancel?", "Everything you saved stays on your iPhone and stays open to you. New cards wait until you subscribe again."),
        ]
        return VStack(spacing: 9) {
            ForEach(Array(list.enumerated()), id: \.offset) { i, item in
                let isOpen = opened.contains(i)
                Button {
                    withAnimation(.easeOut(duration: 0.2)) { opened.formSymmetricDifference([i]) }
                } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 10) {
                            BodyText(text: item.0, size: 17, heavy: true)
                            Image(systemName: "chevron.down").font(.footnote.weight(.black))
                                .rotationEffect(.degrees(isOpen ? 180 : 0))
                        }
                        if isOpen { BodyText(text: item.1) }
                    }
                    .foregroundStyle(Color.ink)
                    .padding(.horizontal, 18).padding(.vertical, 14)
                    .background(.white, in: .rect(cornerRadius: 20))
                    .contentShape(.rect(cornerRadius: 20))
                }
                .buttonStyle(.plain)
                .accessibilityValue(isOpen ? "Open" : "Closed")
                .accessibilityIdentifier("question \(i + 1)")
            }
        }
        .padding(.top, 14)
    }

    private var links: some View {
        VStack(spacing: 4) {
            LinkButton(title: "Restore purchase", color: model.state.person(visit.personID)?.world.ink ?? .ink) { restore() }
            HStack(spacing: 24) {
                Link("Terms", destination: Legal.terms)
                Link("Privacy", destination: Legal.privacy)
            }
            .font(.body(16, heavy: true))
            .frame(minHeight: 44)
            BodyText(text: "Payment goes to your Apple Account. It renews unless cancelled at least 24 hours before the period ends.",
                     size: 13, centered: true)
        }
        .tint(model.state.person(visit.personID)?.world.ink ?? .ink)
        .padding(.top, 12)
    }

    private var missingPrices: some View {
        VStack(spacing: 8) {
            if model.plan.loading {
                ProgressView().frame(height: 52)
            } else {
                BodyText(text: "Prices didn’t load. Check your connection.", heavy: true, centered: true)
                BigButton(title: "Try again", height: 54) { Task { await model.plan.load() } }
                LinkButton(title: "Restore purchase") { restore() }
                TellUsLink()
                    .onAppear { model.somethingFailed() }
            }
        }
        .padding(.top, 6)
    }

    // MARK: The bottom

    private func footer(_ world: World) -> some View {
        VStack(spacing: 0) {
            if let message {
                BodyText(text: message, heavy: true, centered: true).padding(.bottom, failed ? 0 : 8)
                if failed { TellUsLink() }
            }
            if let offer = chosen {
                let trial = trialDays != nil
                let per = offer.kind == .yearly ? "a year" : "a month"
                BodyText(text: trial ? "$0 today, then \(offer.displayPrice) \(per) starting \(day(trialDays ?? 0))"
                                     : "\(offer.displayPrice) \(per), charged today",
                         size: short ? 15 : 17, heavy: true, centered: true)
                    .padding(.bottom, 10)
                BigButton(title: trial ? "Start my \(offer.trialWords ?? "free trial")" : "Subscribe for \(offer.displayPrice) \(per)",
                          fill: world.button, text: world.onButton, height: short ? 50 : 56, ring: world.theme.buttonRing) {
                    buy(offer, trial: trial)
                }
                .disabled(working)
                .opacity(working ? 0.6 : 1)
                BodyText(text: "No commitment, cancel anytime", size: 13, centered: true).opacity(0.75).padding(.top, 9)
            } else {
                missingPrices
            }
            LinkButton(title: "Not now", color: .ink) { model.closePaywall() }
        }
    }

    private func buy(_ offer: Offer, trial: Bool) {
        working = true
        message = nil
        failed = false
        Task {
            switch await model.plan.buy(offer) {
            case .bought: model.planStarted(trial: trial)
            case .waiting: message = "Waiting for approval. It opens as soon as it’s approved."
            case .failed:
                message = "That didn’t go through. Nothing was charged."
                failed = true
                model.somethingFailed()
            case .cancelled: break
            }
            working = false
        }
    }

    private func restore() {
        working = true
        failed = false
        Task {
            if await model.plan.restore() {
                model.planStarted(trial: false)
            } else {
                message = "No purchase found on this Apple Account."
                failed = true
                model.somethingFailed()
            }
            working = false
        }
    }
}

/// Settings: what they're on, and everything they can do about it.
struct PlanRows: View {
    @Environment(AppModel.self) private var model
    @State private var managing = false
    @State private var redeeming = false
    @State private var message: String?

    private var name: String {
        guard model.plan.entitled else { return "Free" }
        guard let status = model.plan.status else { return "Subscribed" }
        if status.paymentProblem { return "Payment problem" }
        if status.trial { return status.willRenew ? "Free trial" : "Free trial, cancelled" }
        let plan = status.kind == .yearly ? "Yearly" : "Monthly"
        return status.willRenew ? plan : "\(plan), cancelled"
    }

    var body: some View {
        VStack(spacing: 0) {
            row("Plan", name)
            if let status = model.plan.status, !status.willRenew, let expires = status.expires {
                row("Ends", LocalDay(expires, in: model.game.clock.zone()).short)
            }
            if model.plan.entitled {
                button("Manage plan", "Open") { managing = true }
            } else if model.state.usedFreeCard {
                button("See plans", "Open") { model.showPaywall(.locked) }
            }
            button("Restore purchase", "Restore") {
                Task {
                    let found = await model.plan.restore()
                    message = found ? "Restored." : "No purchase found on this Apple Account."
                    if !found { model.somethingFailed() }
                }
            }
            button("Redeem a code", "Enter") { redeeming = true }
            if let message {
                BodyText(text: message).padding(.horizontal, 14).padding(.bottom, 10)
                if message != "Restored." { TellUsLink() }
            }
        }
        .manageSubscriptionsSheet(isPresented: $managing)
        .offerCodeRedemption(isPresented: $redeeming) { _ in Task { await model.plan.refresh() } }
        .onChange(of: managing) { _, open in
            if !open { Task { await model.plan.refresh() } }
        }
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).multilineTextAlignment(.leading)
            Spacer()
            Text(value).multilineTextAlignment(.trailing)
        }
        .font(.body(16, heavy: true))
        .padding(.horizontal, 14).padding(.vertical, 6)
        .frame(minHeight: 46)
        .contentShape(.rect)
    }

    private func button(_ title: String, _ value: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { row(title, value) }
            .buttonStyle(.plain)
            .accessibilityIdentifier(title)
    }
}
