import Foundation
import SwiftData

@Model
final class PersonRecord {
    var id: UUID
    var order: Int
    var payload: Data
    init(id: UUID, order: Int, payload: Data) {
        self.id = id
        self.order = order
        self.payload = payload
    }
}

@Model
final class FindRecord {
    var id: UUID
    var order: Int
    var personID: UUID
    var cardID: String
    var day: Int
    var title: String
    var details: String
    var photoFile: String?
    var audioFile: String?
    var audioSeconds: Double
    var payload: Data
    init(find: Find, order: Int, payload: Data) {
        id = find.id
        self.order = order
        personID = find.personID
        cardID = find.cardID
        day = find.day.number
        title = find.title
        details = find.details
        photoFile = find.photoFile
        audioFile = find.audioFile
        audioSeconds = find.audioSeconds
        self.payload = payload
    }
}

/// Everything that isn't a person or a find: setup, schedule, streak and where the flow is.
@Model
final class AppRecord {
    var payload: Data
    init(payload: Data) { self.payload = payload }
}

@MainActor
final class Store {
    private let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    init(inMemory: Bool = false) {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: inMemory)
        do {
            container = try ModelContainer(for: PersonRecord.self, FindRecord.self, AppRecord.self,
                                           configurations: configuration)
        } catch {
            fatalError("The saved data could not be opened: \(error)")
        }
        context.autosaveEnabled = false
    }

    private func fetch<T: PersistentModel>(_ type: T.Type) -> [T] {
        (try? context.fetch(FetchDescriptor<T>())) ?? []
    }

    func load() -> GameState {
        let decoder = JSONDecoder()
        guard let app = fetch(AppRecord.self).first,
              var state = try? decoder.decode(GameState.self, from: app.payload) else { return GameState() }
        state.people = fetch(PersonRecord.self).sorted { $0.order < $1.order }
            .compactMap { try? decoder.decode(Person.self, from: $0.payload) }
        state.finds = fetch(FindRecord.self).sorted { $0.order < $1.order }
            .compactMap { try? decoder.decode(Find.self, from: $0.payload) }
        return state
    }

    func save(_ state: GameState) {
        let encoder = JSONEncoder()
        var rest = state
        rest.people = []
        rest.finds = []
        do {
            let payload = try encoder.encode(rest)
            if let app = fetch(AppRecord.self).first {
                if app.payload != payload { app.payload = payload }
            } else {
                context.insert(AppRecord(payload: payload))
            }

            var people = Dictionary(uniqueKeysWithValues: fetch(PersonRecord.self).map { ($0.id, $0) })
            for (order, person) in state.people.enumerated() {
                let payload = try encoder.encode(person)
                if let record = people.removeValue(forKey: person.id) {
                    record.order = order
                    record.payload = payload
                } else {
                    context.insert(PersonRecord(id: person.id, order: order, payload: payload))
                }
            }
            people.values.forEach(context.delete)

            var finds = Dictionary(uniqueKeysWithValues: fetch(FindRecord.self).map { ($0.id, $0) })
            for (order, find) in state.finds.enumerated() {
                let payload = try encoder.encode(find)
                if let record = finds.removeValue(forKey: find.id) {
                    record.order = order
                    record.title = find.title
                    record.details = find.details
                    record.photoFile = find.photoFile
                    record.audioFile = find.audioFile
                    record.audioSeconds = find.audioSeconds
                    record.payload = payload
                } else {
                    context.insert(FindRecord(find: find, order: order, payload: payload))
                }
            }
            finds.values.forEach(context.delete)
            try context.save()
        } catch {
            assertionFailure("Saving failed: \(error)")
        }
    }

    func erase() {
        try? context.delete(model: PersonRecord.self)
        try? context.delete(model: FindRecord.self)
        try? context.delete(model: AppRecord.self)
        try? context.save()
    }
}
