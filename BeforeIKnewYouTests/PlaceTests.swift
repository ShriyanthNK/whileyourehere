import Foundation
import Testing
@testable import BeforeIKnewYou

struct PlaceTests {
    @Test(arguments: [("Grandma", World.garden), ("Nana Jo", .garden), ("Grandpa", .campsite), ("Thatha", .campsite),
                      ("Aunt May", .backyard), ("Auntie", .backyard), ("Uncle Ray", .records)])
    func familyWordsGetTheirPlace(name: String, place: World) {
        #expect(World.starting(kind: .other, name: name, used: []) == place)
    }

    @Test func momAndDadStartWhereTheyAlwaysDid() {
        #expect(World.starting(kind: .mom, name: "Grandma", used: []) == .fridge)
        #expect(World.starting(kind: .dad, name: "Dad", used: [.garage]) == .garage)
    }

    @Test func anyoneElseGetsTheFirstFreePlaceThenTheGarden() {
        #expect(World.starting(kind: .other, name: "Linda", used: []) == .fridge)
        #expect(World.starting(kind: .other, name: "Linda", used: [.fridge, .garage]) == .garden)
        #expect(World.starting(kind: .other, name: "Linda", used: World.allCases) == .garden)
        // "Nanna" is dad in Telugu, so it isn't read as a grandma.
        #expect(World.starting(kind: .other, name: "Nanna", used: []) == .fridge)
        // A name that only contains a family word isn't one.
        #expect(World.starting(kind: .other, name: "Nanami", used: []) == .fridge)
    }

    @Test(arguments: [("Uncle", World.records), ("Grandma", .garden)])
    func setupPicksForSomeoneElse(name: String, place: World) {
        var game = makeGame()
        game.state.setup.who = .other
        game.state.setup.otherName = name
        game.finishSetup()
        #expect(game.first.world == place)
    }

    @Test(arguments: World.allCases)
    func changingPlaceKeepsEverything(place: World) {
        var game = makeGame()
        game.play()
        let before = game.state
        game.setPlace(game.first.id, place)
        var expected = before
        expected.people[0].world = place
        #expect(game.state == expected)
    }

    @Test func someoneComingBackGetsThePlaceTheyHad() {
        var game = makeGame()
        game.setPlace(game.first.id, .diner)
        game.removePerson(game.first.id)
        #expect(game.startingPlace(kind: .mom, name: "Mom") == .diner)
    }

    @Test func oldSavesStillLoad() throws {
        var game = makeGame(who: .both)
        game.play()
        let data = try JSONEncoder().encode(game.state)
        // The two places keep the words they were always saved under.
        let text = try #require(String(data: data, encoding: .utf8))
        #expect(text.contains("\"fridge\"") && text.contains("\"garage\""))
        let back = try JSONDecoder().decode(GameState.self, from: data)
        #expect(back.people.map(\.world) == [.fridge, .garage])
        #expect(back.finds == game.state.finds)
        #expect(back.streak == game.state.streak)
    }

    @Test func oldRoomReadsRightForANameThatIsNotAFamilyWord() {
        #expect(World.oldRoom.theme.cardLine("Mom") == "Mom before Mom")
        #expect(World.oldRoom.theme.cardLine("Linda") == "Linda, way back")
        #expect(World.oldRoom.placeName == "old room")
    }
}
