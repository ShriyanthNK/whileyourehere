import UIKit

/// Photos and voice clips live as files; only their names are saved in the records.
struct MediaStore {
    let folder = URL.applicationSupportDirectory.appending(path: "Media", directoryHint: .isDirectory)

    init() {
        try? FileManager.default.createDirectory(
            at: folder, withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.complete])
    }

    func url(_ name: String) -> URL { folder.appending(path: name) }
    func newName(_ fileExtension: String) -> String { "\(UUID().uuidString).\(fileExtension)" }

    func savePhoto(_ image: UIImage) -> String? {
        let longest = max(image.size.width, image.size.height)
        let scale = min(1, 2000 / max(longest, 1))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let data = UIGraphicsImageRenderer(size: size, format: format).jpegData(withCompressionQuality: 0.85) { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        let name = newName("jpg")
        do {
            try data.write(to: url(name), options: [.atomic, .completeFileProtection])
            return name
        } catch {
            return nil
        }
    }

    func protect(_ name: String) {
        try? FileManager.default.setAttributes(
            [.protectionKey: FileProtectionType.complete], ofItemAtPath: url(name).path)
    }

    func delete(_ name: String?) {
        guard let name else { return }
        try? FileManager.default.removeItem(at: url(name))
    }

    func deleteAll() {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        files.forEach { try? FileManager.default.removeItem(at: $0) }
    }
}
