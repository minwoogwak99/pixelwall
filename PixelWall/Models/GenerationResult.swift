import Foundation

struct GenerationResult: Equatable {
    let request: GenerationRequest
    let originalImageURL: URL
    let stylizedImageURL: URL
    let pixelBlockSize: Float
    let generatedAt: Date
}
