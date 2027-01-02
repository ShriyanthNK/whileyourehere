#if DEBUG
import SwiftUI

/// Debug builds only: `-screen <name>`, `-now <yyyy-MM-dd[THH:mm]>`, `-reset`.
enum DebugLaunch {
    static func argument(_ name: String) -> String? {
        let all = ProcessInfo.processInfo.arguments
        guard let i = all.firstIndex(of: name), i + 1 < all.count else { return nil }
        return all[i + 1]
    }

    private static func date(_ text: String) -> Date? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        for format in ["yyyy-MM-dd'T'HH:mm", "yyyy-MM-dd"] {
            formatter.dateFormat = format
            if let date = formatter.date(from: text) {
                return format == "yyyy-MM-dd" ? date.addingTimeInterval(10 * 3600) : date
            }
        }
        return nil
    }

    @MainActor private static func exportLaunchCard() {
        let renderer = ImageRenderer(content: OpeningCard().rotationEffect(.degrees(Opening.startTilt))
            .frame(width: 220, height: 270))
        for scale in [2, 3] {
            renderer.scale = CGFloat(scale)
            try? renderer.uiImage?.pngData()?.write(to: URL.documentsDirectory.appending(path: "card@\(scale)x.png"))
        }
    }

    /// `-paid` and `-free` skip Apple. `-fakeOffers`, `-noTrial` and `-noOffers` choose what the paywall shows.
    /// With none of them, the app asks StoreKit, which works when run from Xcode.
    @MainActor private static func plan(screen: String?, now: @escaping () -> Date) -> Subscriptions {
        let all = ProcessInfo.processInfo.arguments
        let override: Bool? = all.contains("-free") || screen?.hasPrefix("paywall") == true ? false
            : all.contains("-paid") || screen != nil ? true : nil
        var offers: [Offer]?
        if screen != nil || all.contains("-fakeOffers") || all.contains("-noOffers") {
            let trial = !all.contains("-noTrial")
            offers = all.contains("-noOffers") ? [] : [
                Offer(id: Subscriptions.yearlyID, kind: .yearly, price: 39.99, displayPrice: "$39.99", perMonth: "$3.33",
                      trialDays: trial ? 14 : nil, trialWords: trial ? "2 free weeks" : nil),
                Offer(id: Subscriptions.monthlyID, kind: .monthly, price: 7.99, displayPrice: "$7.99"),
            ]
        }
        // A made-up trial near its end, to look at the in-app notice.
        let status = screen == "trial-notice" ? PlanStatus(kind: .yearly, trial: true,
                                                           expires: now().addingTimeInterval(86_400),
                                                           renewPrice: "$39.99") : nil
        return Subscriptions(override: screen == "trial-notice" ? true : override,
                             everyoneFree: AppInfo.freeForEveryone, fixedOffers: offers,
                             status: status, now: now)
    }

    @MainActor static func model() -> AppModel {
        if ProcessInfo.processInfo.arguments.contains("-exportLaunchCard") { exportLaunchCard() }
        let screen = argument("-screen")
        let start = argument("-now").flatMap(date) ?? (screen == nil ? nil : date("2026-12-24"))
        var clock = AppClock.system
        if let start {
            let launched = Date.now
            clock.now = { start.addingTimeInterval(Date.now.timeIntervalSince(launched)) }
        }
        // Example data never touches what's saved on the phone.
        let store = Store(inMemory: screen != nil)
        if ProcessInfo.processInfo.arguments.contains("-reset") {
            store.erase()
            MediaStore().deleteAll()
        }
        let model = AppModel(store: store, clock: clock,
                             random: screen == nil ? RandomSource() : RandomSource(SeededGenerator(seed: 1)),
                             plan: plan(screen: screen, now: clock.now))
        if let screen {
            let examples = Examples(model: model)
            examples.show(screen)
            // `-finds 10` and `-place garden` change whoever is on screen.
            if let count = argument("-finds").flatMap(Int.init) { examples.fill(count) }
            if let place = argument("-place").flatMap(World.init(rawValue:)),
               let person = model.currentPerson ?? model.state.people.first {
                model.change { $0.setPlace(person.id, place) }
            }
            if ProcessInfo.processInfo.arguments.contains("-nudgesOff") { model.change { $0.state.reminders = false } }
        }
        return model
    }
}

/// The made-up people and finds from the designs.
@MainActor
struct Examples {
    let model: AppModel

    private func day(_ month: Int, _ day: Int) -> LocalDay { LocalDay(year: 2026, month: month, day: day) }

    private func person(_ kind: PersonKind, _ name: String) -> Person {
        Person(kind: kind, name: name, world: kind == .dad ? .garage : .fridge,
               pronoun: kind == .dad ? .he : kind == .mom ? .she : .they, addedDay: day(9, 1))
    }

    private func add(_ finds: [(String, String, LocalDay, String)], to person: inout Person,
                     in state: inout GameState, season: Int = 1) {
        for (cardID, title, date, kind) in finds {
            guard let card = model.game.dealer.card(cardID) else { continue }
            person.deals.append(Deal(cardID: cardID, deck: card.deck, level: card.level, season: season, finished: true))
            var find = Find(personID: person.id, cardID: cardID, deck: card.deck, level: card.level,
                            day: date, season: season, title: title)
            if kind == "voice" { find.audioFile = "example.m4a"; find.audioSeconds = 42 }
            if kind == "photo" { find.photoFile = "example.jpg" }
            person.lastFinished = date
            state.finds.append(find)
        }
    }

    private func open(_ cardID: String, for person: inout Person, in state: inout GameState, first: Bool = false) {
        guard let card = model.game.dealer.card(cardID) else { return }
        person.deals.append(Deal(cardID: cardID, deck: card.deck, level: card.level, season: person.season))
        state.openCards.append(OpenCard(personID: person.id, cardID: cardID, isFirst: first))
    }

    private func base(_ state: inout GameState) {
        state.setup.step = .done
        state.age = .twenties
        state.living = .no
        state.obstacle = .awkward
        state.schedule.nextDue = day(12, 27)
        state.schedule.dueZone = TimeZone.current.identifier
        state.stripVisits = 3
        state.seenSwipeTip = true
        state.seenRedrawTip = true
    }

    private var momFinds: [(String, String, LocalDay, String)] {
        [("dd-food", "Lived on noodles at 22", day(12, 6), ""),
         ("by-poster", "In a band for a week", day(12, 13), "photo"),
         ("dd-trouble", "Crashed grandpa’s car", day(12, 20), "voice")]
    }

    private var dadFinds: [(String, String, LocalDay, String)] {
        [("dd-plan", "Fired in a day", day(11, 1), ""),
         ("by-wanted", "Quit guitar for Mom", day(11, 15), "voice"),
         ("by-brave", "Built the shed twice", day(11, 29), "photo")]
    }

    /// Mom and Dad with the finds in the pictures.
    private func family(momCount: Int = 3, dadCount: Int = 3) -> (GameState, Person, Person) {
        var state = GameState()
        base(&state)
        var mom = person(.mom, "Mom")
        var dad = person(.dad, "Dad")
        add(Array(momFinds.suffix(momCount)), to: &mom, in: &state)
        add(Array(dadFinds.suffix(dadCount)), to: &dad, in: &state)
        state.streak.count = 3
        state.people = [mom, dad]
        state.lastViewed = mom.id
        state.reminders = true
        state.couple = true
        state.reminderScreenDay = day(11, 1)
        return (state, mom, dad)
    }

    private func setupState(_ step: SetupStep) -> GameState {
        var state = GameState()
        state.setup.step = step
        if step == .who {
            state.setup.who = .both
            state.setup.couple = true
        }
        if step == .ready {
            state.setup.who = .mom
            state.setup.age = .twenties
            state.setup.living = .no
            state.setup.obstacle = .awkward
        }
        return state
    }

    /// Only Mom, mid way through, with a chosen open card.
    private func openState(_ cardID: String, first: Bool, route: Route, filled: Bool = true) -> GameState {
        var state = GameState()
        base(&state)
        var mom = person(.mom, "Mom")
        if filled { add(momFinds, to: &mom, in: &state) }
        open(cardID, for: &mom, in: &state, first: first)
        state.people = [mom]
        state.lastViewed = mom.id
        state.route = route
        return state
    }

    /// Exactly this many finds for whoever is on screen.
    func fill(_ count: Int) {
        guard let person = model.currentPerson ?? model.state.people.first else { return }
        let samples = [("by-poster", "In a band for a week", ""), ("dd-food", "Lived on noodles at 22", ""),
                       ("dd-trouble", "Crashed grandpa’s car", "voice"),
                       ("dd-haircut", "Cut her own bangs the night before prom and told everyone it was on purpose", ""),
                       ("by-saved", "First job lasted 3 days", "photo"), ("ls-impress", "Got kicked out of prom", "")]
        // Read before changing: the model can't be read while it's being written.
        let dealer = model.game.dealer
        model.change { game in
            game.state.finds.removeAll { $0.personID == person.id }
            for i in 0..<count {
                let (cardID, title, kind) = samples[i % samples.count]
                guard let card = dealer.card(cardID) else { continue }
                var find = Find(personID: person.id, cardID: cardID, deck: card.deck, level: card.level,
                                day: day(10, 1 + i), season: 1, title: title)
                if kind == "voice" { find.audioFile = "example.m4a"; find.audioSeconds = 42 }
                if kind == "photo" { find.photoFile = "example.jpg" }
                game.state.finds.append(find)
            }
        }
    }

    private func paywall(_ reason: PaywallVisit.Reason) {
        guard let person = model.currentPerson else { return }
        model.paywall = PaywallVisit(reason: reason, personID: person.id)
    }

    func show(_ name: String) {
        var state = GameState()
        var after: () -> Void = {}
        switch name {
        case "welcome": state = setupState(.welcome)
        case "card": state = setupState(.card)
        case "setup1": state = setupState(.age)
        case "setup2": state = setupState(.living)
        case "setup3": state = setupState(.who)
        case "setup3-other":
            state = setupState(.who)
            state.setup.who = .other
            state.setup.otherName = "Larry"
            state.setup.otherRelation = .sibling
        case "setup4": state = setupState(.obstacle)
        case "ready": state = setupState(.ready)
        case "home-empty":
            var (s, _, dad) = family(momCount: 0, dadCount: 0)
            s.streak.count = 0
            s.schedule.nextDue = day(12, 27)
            dad.addedDay = day(12, 20)
            s.people[1] = dad
            state = s
        case "pick", "pick-flipped":
            var (s, mom, _) = family()
            s.route = .pick(person: mom.id, deck: .dumbDecisions)
            state = s
        case "mission", "help", "sent":
            state = openState("dd-haircut", first: true, route: name == "sent" ? .sent : .mission, filled: false)
            if name == "help" { after = { model.sheet = .help } }
        case "save", "save-empty":
            var (s, mom, _) = family(momCount: 0, dadCount: 0)
            var owner = mom
            add([("dd-haircut", "Cut her own bangs the night before prom", day(12, 27), "")], to: &owner, in: &s)
            s.people[0] = owner
            s.route = .save(find: s.finds[0].id)
            s.reminderScreenDay = nil
            if name == "save-empty" { s.finds[0].title = "" }
            state = s
        case "itsup":
            var (s, mom, _) = family(momCount: 0, dadCount: 0)
            var owner = mom
            add([("dd-haircut", "Cut her own bangs the night before prom", day(12, 27), "")], to: &owner, in: &s)
            s.people = [owner]
            s.streak.count = 1
            s.route = .itsUp(find: s.finds[0].id)
            s.reminderScreenDay = nil
            state = s
        case "drop", "drop-dad":
            // The "It's on the fridge!" page, then Done is tapped for you, so the drop can be replayed.
            var (s, mom, dad) = family(momCount: 0, dadCount: 0)
            var owner = name == "drop" ? mom : dad
            add([(name == "drop" ? "dd-haircut" : "by-wanted", name == "drop" ? "Cut her own bangs the night before prom" : "Wanted to be a drummer",
                  day(12, 27), "")], to: &owner, in: &s)
            s.people = [owner]
            s.lastViewed = owner.id
            s.streak.count = 1
            s.route = .itsUp(find: s.finds[0].id)
            s.reminderScreenDay = nil
            state = s
            after = {
                Task {
                    try? await Task.sleep(for: .seconds(1.8))
                    if let find = model.state.finds.first { model.doneWithFind(find.id) }
                }
            }
        case "remind", "remind-varies":
            var (s, mom, _) = family(momCount: 0, dadCount: 0)
            var owner = mom
            add([("dd-haircut", "Cut her own bangs", day(12, 24), "")], to: &owner, in: &s)
            s.people = [owner]
            s.route = .remind
            if name == "remind-varies" { s.schedule.talkDay = nil; s.schedule.nextDue = day(12, 31) }
            state = s
        case "home-mom", "switch", "day-sheet", "nudge-sheet", "second-ask":
            state = family().0
            if name == "day-sheet" { after = { model.tab = .settings; model.sheet = .talkDay } }
            if name == "second-ask" { after = { model.sheet = .secondAsk } }
            if name == "nudge-sheet" { after = { model.tab = .settings; model.sheet = .reminders } }
            if name == "switch" { after = { model.sheet = .switcher } }
        case "home-dad":
            var (s, mom, dad) = family()
            var recent = mom
            recent.lastFinished = day(12, 20)
            s.people[0] = recent
            s.lastViewed = dad.id
            state = s
        case "home-open", "other-open", "missed":
            var (s, mom, dad) = family()
            var owner = mom
            open("dd-haircut", for: &owner, in: &s)
            var blank = Find(personID: owner.id, cardID: "ls-crush", deck: .loveStory, level: .light,
                             day: day(11, 26), season: 1)
            blank.title = ""
            s.finds.insert(blank, at: 0)
            s.people[0] = owner
            if name == "other-open" { s.lastViewed = dad.id }
            if name == "missed" {
                s.openCards[0].missed = true
                s.streak.paused = true
            }
            state = s
        case "mission-dad":
            var (s, _, dad) = family()
            var owner = dad
            s.obstacle = .curious
            owner.deals.removeAll { $0.cardID == "by-wanted" }
            open("by-wanted", for: &owner, in: &s)
            s.people[1] = owner
            s.lastViewed = dad.id
            s.route = .mission
            state = s
        case "coll-mom", "coll-empty", "coll-filter":
            var (s, mom, _) = family(momCount: 0, dadCount: 0)
            var owner = mom
            if name != "coll-empty" {
                add([("by-saved", "First job lasted 3 days", day(10, 25), ""),
                     ("by-song", "Made Dad a mixtape", day(11, 8), "photo"),
                     ("ls-impress", "Got kicked out of prom", day(11, 22), "voice")] + momFinds,
                    to: &owner, in: &s)
            }
            if name == "coll-filter" { s.finds.removeAll { $0.deck == .loveStory } }
            owner.celebratedSeason = owner.season
            s.people[0] = owner
            state = s
            after = { model.tab = .collection }
        case "coll-dad":
            var (s, _, dad) = family(momCount: 0, dadCount: 0)
            var owner = dad
            add([("by-saved", "Blew the school’s power", day(10, 4), ""),
                 ("by-talent", "Lied about a fish", day(10, 11), "voice"),
                 ("dd-wrong", "Painted the wrong house", day(10, 18), "photo")] + dadFinds, to: &owner, in: &s)
            owner.celebratedSeason = owner.season
            s.people[1] = owner
            s.lastViewed = dad.id
            state = s
            after = { model.tab = .collection }
        case "onefind":
            var (s, _, _) = family()
            if let i = s.finds.firstIndex(where: { $0.cardID == "dd-trouble" }) {
                s.finds[i].details = "Backed it into the mailbox at 16. Told him the mailbox was already like that."
            }
            state = s
            after = {
                if let find = model.state.finds.first(where: { $0.cardID == "dd-trouble" }) {
                    model.overlay = .find(find.id)
                }
            }
        case "season-done":
            var (s, mom, _) = family(momCount: 0, dadCount: 0)
            var owner = mom
            add(momFinds + [("dd-haircut", "Cut her own bangs", day(12, 24), "")], to: &owner, in: &s)
            s.people[0] = owner
            s.route = .seasonDone(person: owner.id)
            state = s
        case "settings", "edit-person", "settings-dad", "answers-dad":
            var (s, mom, dad) = family()
            s.schedule.talkDay = 1
            if name.hasSuffix("-dad") { s.lastViewed = dad.id }
            state = s
            after = {
                if name.hasPrefix("settings") { model.tab = .settings }
                else if name == "answers-dad" { model.overlay = .answers }
                else { model.overlay = .person(mom.id) }
            }
        case "tip-swipe":
            var (s, _, _) = family()
            s.seenSwipeTip = false
            state = s
        case "tip-redraw":
            state = openState("dd-haircut", first: true, route: .mission, filled: false)
            state.seenRedrawTip = false
            after = { model.sheet = .help }
        case "season-done-last":
            // Only Mom, with no cards left after this season.
            var (s, mom, _) = family(momCount: 0, dadCount: 0)
            var owner = mom
            add(momFinds + [("dd-haircut", "Cut her own bangs", day(12, 24), "")], to: &owner, in: &s)
            let used = Set(owner.deals.map(\.cardID))
            owner.deals += model.game.dealer.cards.filter { !used.contains($0.id) }.map {
                Deal(cardID: $0.id, deck: $0.deck, level: $0.level, season: 1)
            }
            s.people = [owner]
            s.route = .seasonDone(person: owner.id)
            state = s
        case "nobody":
            var (s, _, _) = family()
            s.people[0].removed = true
            s.people[1].removed = true
            state = s
        case "mission-warmup":
            state = openState("dd-haircut", first: true, route: .mission, filled: false)
            state.obstacle = .distant
        case "tomorrow":
            var (s, _, _) = family()
            s.lastFinished = day(12, 24)
            state = s
        case "pace-offer":
            var (s, _, _) = family()
            s.paceOfferShowing = true
            s.streak.paused = true
            state = s
        case "out":
            var (s, mom, _) = family(momCount: 0, dadCount: 0)
            var owner = mom
            owner.deals = model.game.dealer.cards.map {
                Deal(cardID: $0.id, deck: $0.deck, level: $0.level, season: 1)
            }
            s.people[0] = owner
            state = s
        case "long-name":
            var (s, mom, dad) = family()
            var first = mom
            var second = dad
            first.name = "Grandma Bernadette Oluwaseun"
            second.name = "Papa Bartholomew-Featherington"
            s.people = [first, second]
            state = s
        case "picker":
            let (s, mom, _) = family()
            state = s
            after = { model.overlay = .place(mom.id) }
        case "five":
            var (s, mom, dad) = family()
            var more = [mom, dad]
            for (name, world) in [("Nana", World.garden), ("Grandpa Joe", .campsite), ("Uncle Ray", .records)] {
                var extra = person(.other, name)
                extra.world = world
                add(momFinds, to: &extra, in: &s)
                more.append(extra)
            }
            s.people = more
            state = s
            after = { model.sheet = .switcher }
        case "someone-else":
            var (s, _, _) = family()
            var linda = person(.other, "Linda")
            add(momFinds, to: &linda, in: &s)
            s.people = [linda]
            s.lastViewed = linda.id
            state = s
        case "paywall":
            state = openState("dd-haircut", first: true, route: .sent, filled: false)
            after = { paywall(.firstCard) }
        case "paywall-answer":
            var (s, mom, _) = family(momCount: 0, dadCount: 0)
            var owner = mom
            add([("dd-haircut", "Cut her own bangs the night before prom", day(12, 24), "")], to: &owner, in: &s)
            s.people[0] = owner
            state = s
            after = { paywall(.firstAnswer) }
        case "paywall-locked", "paywall-long":
            var s = family().0
            if name == "paywall-long" { s.people[0].name = "Grandma Bernadette Oluwaseun" }
            state = s
            after = { paywall(.locked) }
        case "trial-notice":
            state = family().0
            // Launch looks the real setting up, so this goes in after it.
            after = {
                Task {
                    try? await Task.sleep(for: .seconds(1))
                    model.notificationsOff = true
                }
            }
        default:
            return
        }
        model.replace(state)
        after()
    }
}
#endif
