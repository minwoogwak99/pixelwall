import Foundation
import StableDiffusion
import CoreML

nonisolated final class ModelManager {
    private var pipeline: StableDiffusionPipeline?

    func loadPipeline() throws {
        if pipeline != nil { return }

        guard let bundleURL = Bundle.main.resourceURL else {
            throw GenerationError.pipelineUnavailable
        }

        let config = MLModelConfiguration()
        config.computeUnits = .all

        pipeline = try StableDiffusionPipeline(
            resourcesAt: bundleURL,
            controlNet: [],
            configuration: config,
            reduceMemory: true
        )
        try pipeline?.loadResources()
    }

    func getPipeline() -> StableDiffusionPipeline? {
        pipeline
    }
}
