import AppKit
import Foundation
import StableDiffusion

nonisolated final class GenerationService: Sendable {
    private let outputDirectory: URL
    private let fileManager = FileManager.default

    init(outputDirectory: URL? = nil) {
        let appSupport = FileManager.default.urls(
            for: .applicationSupportDirectory, in: .userDomainMask
        ).first ?? URL(fileURLWithPath: NSTemporaryDirectory())
        self.outputDirectory = outputDirectory ?? appSupport
            .appendingPathComponent("PixelWall/Generated")
    }

    func generate(
        _ request: GenerationRequest,
        pipeline: StableDiffusionPipeline,
        stepProgress: @escaping (Int, Int) -> Void
    ) throws -> GenerationResult {
        guard !request.prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw GenerationError.noPrompt
        }

        let seed: UInt32 = request.seed.map { UInt32($0) } ?? UInt32.random(in: 0...UInt32.max)

        var pipelineConfig = StableDiffusionPipeline.Configuration(prompt: request.prompt)
        pipelineConfig.negativePrompt = request.negativePrompt ?? ""
        pipelineConfig.stepCount = request.steps
        pipelineConfig.seed = seed
        pipelineConfig.guidanceScale = request.cfgScale
        pipelineConfig.schedulerType = .dpmSolverMultistepScheduler

        let images = try pipeline.generateImages(configuration: pipelineConfig) { progress in
            stepProgress(progress.step, progress.stepCount)
            return true
        }

        guard let cgImage = images.compactMap({ $0 }).first else {
            throw GenerationError.invalidImage
        }

        let nsImage = NSImage(
            cgImage: cgImage,
            size: NSSize(width: cgImage.width, height: cgImage.height)
        )

        let rawURL = try save(nsImage)
        let stylizedURL = try save(nsImage, in: "Stylized")

        return GenerationResult(
            request: request,
            originalImageURL: rawURL,
            stylizedImageURL: stylizedURL,
            pixelBlockSize: 0,
            generatedAt: Date()
        )
    }

    private func save(_ image: NSImage, in subdir: String = "Original") throws -> URL {
        let directory = outputDirectory.appendingPathComponent(subdir, isDirectory: true)
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true, attributes: nil)
        let fileName = "\(subdir.lowercased())-\(Int(Date().timeIntervalSince1970)).png"
        let destination = directory.appendingPathComponent(fileName)

        guard let data = image.pngData else {
            throw GenerationError.invalidImage
        }
        try data.write(to: destination, options: .atomic)
        return destination
    }
}

extension NSImage {
    var pngData: Data? {
        guard let tiffData = tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiffData) else {
            return nil
        }
        return rep.representation(using: .png, properties: [:])
    }
}
