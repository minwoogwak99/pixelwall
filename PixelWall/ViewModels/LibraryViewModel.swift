import AppKit
import Combine
import Foundation
import SwiftUI

@MainActor
final class LibraryViewModel: ObservableObject {
    @Published var items: [LibraryItem] = []
    @Published var errorMessage: String?

    private let service: LibraryPersisting

    init(service: LibraryPersisting = LibraryService()) {
        self.service = service
    }

    func load() {
        do {
            items = try service.loadItems()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func saveToLibrary(image: NSImage, prompt: String, pixelBlockSize: Float) {
        do {
            let item = try service.saveItem(
                image: image, prompt: prompt, pixelBlockSize: pixelBlockSize
            )
            items.insert(item, at: 0)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func delete(_ item: LibraryItem) {
        do {
            try service.deleteItem(item)
            items.removeAll { $0.id == item.id }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func thumbnail(for item: LibraryItem) -> NSImage? {
        let url = item.imageURL(in: WallpaperGenConfig.libraryDirectory)
        return NSImage(contentsOf: url)
    }
}
