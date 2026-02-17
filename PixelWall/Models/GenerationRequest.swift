import Foundation

struct GenerationRequest: Equatable {
    let prompt: String
    let negativePrompt: String?
    let width: Int
    let height: Int
    let steps: Int
    let cfgScale: Float
    let seed: Int?
}
