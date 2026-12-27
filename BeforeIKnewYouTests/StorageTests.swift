import Foundation
import Testing
import UIKit
@testable import BeforeIKnewYou

/// What's saved comes back, and the copy of everything holds it all.
@MainActor
struct StorageTests {
    private func playedGame() -> Game {
        var game = makeGame(who: .both)
        game.play()
        game.state.finds[0].title = "Crashed <grandpa's> car"
        return game
    }

    @Test func savedStateComesBackWhole() {
        let store = Store(inMemory: true)
        var game = playedGame()
        store.save(game.state)
        #expect(store.load() == game.state)

        game.state.finds[0].details = "Into the mailbox"
        game.removePerson(game.state.activePeople[1].id)
        store.save(game.state)
        #expect(store.load() == game.state)

        store.erase()
        #expect(store.load() == GameState())
    }

    @Test func copyOfEverythingIsAZipWithTheFiles() throws {
        let media = MediaStore()
        var game = playedGame()
        let image = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 40)).image { $0.fill($0.format.bounds) }
        let photo = try #require(media.savePhoto(image))
        defer { media.delete(photo) }
        game.state.finds[0].photoFile = photo

        let url = try Exporter(state: game.state, dealer: game.dealer, media: media).write()
        defer { try? FileManager.default.removeItem(at: url) }
        let data = try Data(contentsOf: url)
        #expect(url.pathExtension == "zip")
        #expect(data.starts(with: [0x50, 0x4B]))
        // Zip entry names are stored uncompressed.
        for name in ["Everything.html", "everything.json", photo] {
            #expect(data.range(of: Data(name.utf8)) != nil, "\(name) is missing")
        }
    }
}
