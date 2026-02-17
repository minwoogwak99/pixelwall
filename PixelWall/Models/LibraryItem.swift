import Foundation

struct LibraryItem: Identifiable, Codable, Equatable {
    let id: UUID
    let prompt: String
    let imageFileName: String
    let pixelBlockSize: Float
    let savedAt: Date

    func imageURL(in libraryDirectory: URL) -> URL {
        libraryDirectory.appendingPathComponent(imageFileName)
    }
}
