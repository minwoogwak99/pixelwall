import AppKit
import Foundation

protocol LibraryPersisting: Sendable {
    func loadItems() throws -> [LibraryItem]
    func saveItem(image: NSImage, prompt: String, pixelBlockSize: Float) throws -> LibraryItem
    func deleteItem(_ item: LibraryItem) throws
}

final class LibraryService: LibraryPersisting, Sendable {
    private let libraryDirectory: URL
    private let manifestURL: URL
    private nonisolated(unsafe) let fileManager = FileManager.default

    init() {
        self.libraryDirectory = WallpaperGenConfig.libraryDirectory
        self.manifestURL = libraryDirectory.appendingPathComponent("library.json")
    }

    func loadItems() throws -> [LibraryItem] {
        guard fileManager.fileExists(atPath: manifestURL.path) else {
            return []
        }
        let data = try Data(contentsOf: manifestURL)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode([LibraryItem].self, from: data)
    }

    func saveItem(image: NSImage, prompt: String, pixelBlockSize: Float) throws -> LibraryItem {
        try fileManager.createDirectory(
            at: libraryDirectory, withIntermediateDirectories: true
        )

        let id = UUID()
        let fileName = "\(id.uuidString).png"
        let fileURL = libraryDirectory.appendingPathComponent(fileName)

        guard let data = image.pngData else {
            throw LibraryError.invalidImage
        }
        try data.write(to: fileURL, options: .atomic)

        let item = LibraryItem(
            id: id,
            prompt: prompt,
            imageFileName: fileName,
            pixelBlockSize: pixelBlockSize,
            savedAt: Date()
        )

        var items = (try? loadItems()) ?? []
        items.insert(item, at: 0)
        try persist(items)
        return item
    }

    func deleteItem(_ item: LibraryItem) throws {
        let fileURL = item.imageURL(in: libraryDirectory)
        if fileManager.fileExists(atPath: fileURL.path) {
            try fileManager.removeItem(at: fileURL)
        }
        var items = (try? loadItems()) ?? []
        items.removeAll { $0.id == item.id }
        try persist(items)
    }

    private func persist(_ items: [LibraryItem]) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(items)
        try data.write(to: manifestURL, options: .atomic)
    }
}

enum LibraryError: Error, LocalizedError {
    case invalidImage

    var errorDescription: String? {
        switch self {
        case .invalidImage: return "Could not encode image as PNG."
        }
    }
}
