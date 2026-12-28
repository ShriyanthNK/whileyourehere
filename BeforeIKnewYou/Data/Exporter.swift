import Foundation

/// "Save a copy of everything": one zip with a readable page, the files and the data.
struct Exporter {
    let state: GameState
    let dealer: Dealer
    let media: MediaStore

    private struct Row: Codable {
        var personID: UUID
        var person: String
        var date: String
        var deck: String
        var card: String
        var title: String
        var details: String
        var photo: String?
        var voiceClip: String?
    }

    private func rows() -> [Row] {
        state.finds.map { find in
            let person = state.person(find.personID)
            let p = find.day.parts
            let mission = dealer.card(find.cardID).map {
                CardText.fill($0.mission, name: person?.name ?? "", pronoun: person?.pronoun ?? .they)
            } ?? ""
            return Row(
                personID: find.personID, person: person?.name ?? "",
                date: "\(p.year)-\(p.month < 10 ? "0" : "")\(p.month)-\(p.day < 10 ? "0" : "")\(p.day)",
                deck: person.map { find.deck.title(for: $0) } ?? find.deck.title, card: mission, title: find.title, details: find.details,
                photo: find.photoFile.map { "files/\($0)" }, voiceClip: find.audioFile.map { "files/\($0)" })
        }
    }

    private func html(_ rows: [Row]) -> String {
        func safe(_ text: String) -> String {
            text.replacing("&", with: "&amp;").replacing("<", with: "&lt;").replacing(">", with: "&gt;")
                .replacing("\"", with: "&quot;")
        }
        var body = ""
        for person in state.people {
            let mine = rows.filter { $0.personID == person.id }
            if mine.isEmpty { continue }
            body += "<h2>\(safe(person.name))</h2>"
            for row in mine.reversed() {
                body += "<article><h3>\(safe(row.title.isEmpty ? "We talked" : row.title))</h3>"
                body += "<p class=meta>\(safe(row.date)) · \(safe(row.deck))</p><p>\(safe(row.card))</p>"
                if !row.details.isEmpty { body += "<p>\(safe(row.details))</p>" }
                if let photo = row.photo { body += "<img src=\"\(photo)\" alt=\"Photo\">" }
                if let clip = row.voiceClip { body += "<audio controls src=\"\(clip)\"></audio>" }
                body += "</article>"
            }
        }
        if body.isEmpty { body = "<p>Nothing saved yet.</p>" }
        return """
        <!doctype html><html lang="en"><head><meta charset="utf-8">
        <meta name="viewport" content="width=device-width,initial-scale=1"><title>\(AppInfo.name)</title>
        <style>body{font-family:ui-rounded,system-ui,sans-serif;background:#8fd6cb;color:#173b3d;max-width:640px;margin:auto;padding:24px}
        article{background:#fff;border-radius:20px;padding:20px;margin:14px 0}img{max-width:100%;border-radius:12px}audio{width:100%}.meta{opacity:.7}</style>
        </head><body><h1>\(AppInfo.name)</h1>\(body)</body></html>
        """
    }

    /// Builds the zip and returns where it is.
    func write() throws -> URL {
        let manager = FileManager.default
        let work = manager.temporaryDirectory.appending(path: "export-\(UUID().uuidString)")
        let folder = work.appending(path: AppInfo.name)
        let files = folder.appending(path: "files")
        try manager.createDirectory(at: files, withIntermediateDirectories: true)
        defer { try? manager.removeItem(at: work) }

        let rows = rows()
        try Data(html(rows).utf8).write(to: folder.appending(path: "Everything.html"))
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        try encoder.encode(rows).write(to: folder.appending(path: "everything.json"))
        for name in state.finds.flatMap({ [$0.photoFile, $0.audioFile] }).compactMap({ $0 }) {
            try? manager.copyItem(at: media.url(name), to: files.appending(path: name))
        }

        let zip = manager.temporaryDirectory.appending(path: "\(AppInfo.name).zip")
        try? manager.removeItem(at: zip)
        var coordinationError: NSError?
        var copyError: Error?
        NSFileCoordinator().coordinate(readingItemAt: folder, options: .forUploading, error: &coordinationError) { url in
            do { try manager.copyItem(at: url, to: zip) } catch { copyError = error }
        }
        if let error = coordinationError ?? copyError { throw error }
        return zip
    }
}
