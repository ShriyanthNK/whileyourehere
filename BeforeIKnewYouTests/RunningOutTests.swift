import Testing
@testable import BeforeIKnewYou

/// Every mix of setup answers, played until there is nothing left to ask.
struct RunningOutTests {
    @Test func everySettingsMixRunsOutCleanly() {
        var mixes = 0
        for who in Who.allCases {
            for age in AgeGroup.allCases.map(Optional.some) + [nil] {
                for living in Living.allCases.map(Optional.some) + [nil] {
                    for couple in [false, true] {
                        mixes += 1
                        let obstacles = Obstacle.allCases.map(Optional.some) + [nil]
                        let time = TestClock(2026, 12, 7)
                        var game = makeGame(who: who, age: age, living: living, couple: couple,
                                            obstacle: obstacles[mixes % obstacles.count],
                                            seed: UInt64(mixes), clock: time)
                        var turns = 0
                        // Two people with 225 cards each is the most there can be.
                        while turns < 600, let person = game.state.activePeople.first(where: { !game.isOut($0) }) {
                            turns += 1
                            time.advance(days: 1)
                            game.refresh()
                            #expect(game.play(person.id) != nil, "stuck: \(who) \(String(describing: age)) \(String(describing: living)) \(couple)")
                        }
                        #expect(turns < 600)
                        #expect(game.state.activePeople.allSatisfy { game.isOut($0) })
                        #expect(game.state.openCards.isEmpty)
                        #expect(game.state.schedule.nextDue == nil, "no due date once everyone is out")
                        for person in game.state.activePeople {
                            #expect(game.dealer.openDecks(person, game.state).isEmpty)
                            #expect(!game.canFlip(person))
                        }
                    }
                }
            }
        }
        #expect(mixes == 160)
    }
}
