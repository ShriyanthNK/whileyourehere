import Foundation

enum Deck: String, Codable, CaseIterable {
    case loveStory, beforeYouExisted, dumbDecisions, foodStories, firstJobs, growingUp, myAge, littleMe, rightNow
    /// "Before you existed" is only true of the people who came before you.
    func title(for person: Person) -> String {
        let peer = [.sibling, .friend].contains(World.relation(of: person))
        return peer && self == .beforeYouExisted ? "Back Then" : title
    }

    var title: String {
        switch self {
        case .loveStory: "Love Story"
        case .beforeYouExisted: "Before You Existed"
        case .dumbDecisions: "Dumb Decisions"
        case .foodStories: "Food Stories"
        case .firstJobs: "First Jobs"
        case .growingUp: "Growing Up"
        case .myAge: "At My Age"
        case .littleMe: "When I Was Little"
        case .rightNow: "Right Now"
        }
    }
}

enum Level: String, Codable, CaseIterable {
    case light, real, deep
    var title: String { rawValue.capitalized }
}

enum AgeGroup: String, Codable, CaseIterable {
    case teen = "13-17", young = "18-22", twenties = "23-29", older = "30+"
    var title: String {
        switch self {
        case .teen: "13 to 17"
        case .young: "18 to 22"
        case .twenties: "23 to 29"
        case .older: "30 or older"
        }
    }
}

enum Living: String, Codable, CaseIterable {
    case yes, no, sometimes
    var title: String {
        switch self {
        case .yes: "Yep"
        case .no: "Nope"
        case .sometimes: "Sometimes"
        }
    }
}

enum Obstacle: String, Codable, CaseIterable {
    case awkward, unsure, busy, distant, curious
    var title: String {
        switch self {
        case .awkward: "It feels awkward"
        case .unsure: "I never know what to ask"
        case .busy: "We’re always busy"
        case .distant: "We don’t talk much"
        case .curious: "Nothing, I’m just curious"
        }
    }
}

enum Who: String, Codable, CaseIterable {
    case mom, dad, both, other
    var title: String {
        switch self {
        case .mom: "Mom"
        case .dad: "Dad"
        case .both: "Both"
        case .other: "Someone else"
        }
    }
}

enum PersonKind: String, Codable { case mom, dad, other }

/// Who someone added by name is to you. It decides which cards make sense for them.
enum Relation: String, Codable, CaseIterable {
    case parent, elder, sibling, friend
    var title: String {
        switch self {
        case .parent: "Parent or step-parent"
        case .elder: "Grandparent, aunt, uncle"
        case .sibling: "Brother or sister"
        case .friend: "Friend or other"
        }
    }
}
enum World: String, Codable, CaseIterable { case fridge, garage, garden, backyard, records, oldRoom, campsite, diner }

enum Pronoun: String, Codable, CaseIterable {
    case she, he, they
    var subject: String { rawValue }
    var object: String { self == .she ? "her" : self == .he ? "him" : "them" }
    var possessive: String { self == .she ? "her" : self == .he ? "his" : "their" }
}

enum Pace: String, Codable, CaseIterable {
    case twiceWeekly, weekly, biweekly
    var title: String {
        switch self {
        case .twiceWeekly: "Twice a week"
        case .weekly: "Weekly"
        case .biweekly: "Every 2 weeks"
        }
    }
    var periodDays: Double {
        switch self {
        case .twiceWeekly: 3.5
        case .weekly: 7
        case .biweekly: 14
        }
    }
    var slower: Pace? {
        switch self {
        case .twiceWeekly: .weekly
        case .weekly: .biweekly
        case .biweekly: nil
        }
    }
}

struct Card: Codable, Identifiable, Hashable {
    var id: String
    var deck: Deck
    var level: Level
    var icon: String
    var mission: String
    var shortTitle: String
    var opener: String
    var followUp: String
    var warmUp: String
    var reminder: String
    var ages: [AgeGroup]
    var needsInPerson: Bool
    var aboutCouple: Bool
    var worksByText: Bool
    var firstCardFor: [Obstacle]
    /// "parent" or "elder" when the card only makes sense from someone like that.
    var from: String?
    /// Who it makes no sense to ask: "sibling" or "friend".
    var notFor: [String]?
}

/// One card a person has been given.
struct Deal: Codable, Hashable {
    var cardID: String
    var deck: Deck
    var level: Level
    var season: Int
    var redrawn = false
    var finished = false
    /// A redrawn card that has gone back into its deck, so it can come up again. Optional so older saves load.
    var back: Bool?
}

struct Person: Codable, Identifiable, Hashable {
    var id = UUID()
    var kind: PersonKind
    var name: String
    var world: World
    var pronoun: Pronoun
    var removed = false
    /// No Love Story cards for them. Optional so older saves still load.
    var skipLove: Bool?
    /// Only asked for someone added by name. Older saves don’t have it.
    var relation: Relation?
    var addedDay: LocalDay
    var season = 1
    /// The last season whose "done" screen has been dealt with.
    var celebratedSeason = 0
    var deals: [Deal] = []
    var lockedDecks: [Deck] = []
    var lastFinished: LocalDay?

    var kept: [Deal] { deals.filter { !$0.redrawn } }
    var finishedThisSeason: Int { deals.filter { $0.season == season && $0.finished }.count }
}

struct Find: Codable, Identifiable, Hashable {
    var id = UUID()
    var personID: UUID
    var cardID: String
    var deck: Deck
    var level: Level
    var day: LocalDay
    var season: Int
    var title = ""
    var details = ""
    var photoFile: String?
    var audioFile: String?
    var audioSeconds: Double = 0
    var late = false

    var isBlank: Bool { title.isEmpty && details.isEmpty && photoFile == nil && audioFile == nil }
}

struct OpenCard: Codable, Hashable {
    var personID: UUID
    var cardID: String
    /// This was the person's very first card, so the "gets in the way" answer shapes it.
    var isFirst: Bool
    /// A due date went by with nothing done while this was waiting.
    var missed: Bool?
    /// The opener has been texted, so opening the card goes back to waiting.
    var texted: Bool?
    /// When it was flipped. Its nudges count from here. Optional so older saves load.
    var day: LocalDay?
    /// The deck locks as they stood before this flip, so a redraw can put them back.
    var lockedBefore: [Deck]?
}

struct PendingRedraw: Codable, Hashable {
    var personID: UUID
    var deck: Deck
}

struct Schedule: Codable, Hashable {
    var pace: Pace = .weekly
    /// 1 is Sunday. `nil` means "it varies".
    var talkDay: Int? = 1
    var nextDue: LocalDay?
    /// The zone the due day was set in, so travelling never makes a card late early.
    var dueZone: String = ""
    /// Only read from older saves, which kept one open card's date.
    var countedThrough: LocalDay?
    /// Due dates, this one or later, that already have a finished card.
    var done: [DoneDate]?
}

struct DoneDate: Codable, Hashable {
    var due: LocalDay
    /// When its first card was finished. "It varies" counts from here.
    var on: LocalDay
}

struct Streak: Codable, Hashable {
    var count = 0
    var paused = false
    var missedInRow = 0
}

enum SetupStep: String, Codable, CaseIterable { case welcome, card, age, living, who, obstacle, ready, done }

struct SetupDraft: Codable, Hashable {
    var step: SetupStep = .welcome
    var age: AgeGroup?
    var living: Living?
    var who: Who?
    var momName = "Mom"
    var dadName = "Dad"
    var couple = false
    var otherName = ""
    var otherWorld: World = .fridge
    var otherPronoun: Pronoun = .they
    var otherRelation: Relation?
    var obstacle: Obstacle?
}

/// Where a multi-screen flow is, so closing the app picks up in the same place.
enum Route: Codable, Hashable {
    case tabs
    case pick(person: UUID, deck: Deck)
    case mission
    case sent
    case save(find: UUID)
    case itsUp(find: UUID)
    case remind
    case seasonDone(person: UUID)
}

struct GameState: Codable, Hashable {
    var setup = SetupDraft()
    var age: AgeGroup?
    var living: Living?
    var couple = false
    var obstacle: Obstacle?
    var people: [Person] = []
    var finds: [Find] = []
    var schedule = Schedule()
    var streak = Streak()
    /// Only read from older saves, which had one open card across everyone.
    var open: OpenCard?
    /// Open cards in the order they were flipped, one per person at most.
    var flipped: [OpenCard]?
    var pendingRedraw: PendingRedraw?
    var redrawMonth: Int?
    var lastFinished: LocalDay?
    var lastViewed: UUID?
    var route: Route = .tabs
    var reminders = false
    var paceOfferMade = false
    var paceOfferShowing = false
    var reminderScreenDay: LocalDay?
    var remindersDeclined: Bool?
    var secondReminderAskDay: LocalDay?
    var seenDecks: Bool?
    var reviewCandidate: UUID?
    var lastReviewAsk: LocalDay?
    var reviewedVersion: String?
    var seenSwipeTip = false
    var seenRedrawTip = false
    var stripVisits = 0
    /// The paywall after the first card, and after the first answer, each show once.
    var paywallCardShown: Bool?
    var paywallAnswerShown: Bool?
    /// The pace screen was held back so it doesn't sit next to the paywall.
    var remindWaits: Bool?
    /// Notifications were asked for when the trial started, so nothing asks again.
    var trialAsked: Bool?
    /// The trial end date whose in-app notice has been closed.
    var trialNoticeClosed: Date?
    /// They closed Home's "nudges are off" line. Optional so older saves load.
    var nudgeLineClosed: Bool?

    var openCards: [OpenCard] {
        get { flipped ?? [] }
        set { flipped = newValue }
    }
    func openCard(for id: UUID?) -> OpenCard? { openCards.first { $0.personID == id } }
    var activePeople: [Person] { people.filter { !$0.removed } }
    func person(_ id: UUID?) -> Person? { people.first { $0.id == id } }
    func find(_ id: UUID) -> Find? { finds.first { $0.id == id } }
}
