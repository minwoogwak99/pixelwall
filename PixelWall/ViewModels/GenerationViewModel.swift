import AppKit
import Combine
import Foundation
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class GenerationViewModel: ObservableObject {
    // MARK: - Model state
    @Published var modelReady = false
    @Published var modelError: String?

    // MARK: - Input
    @Published var prompt = ""

    // MARK: - Pixel style
    @Published var pixelBlockSize: Float = WallpaperGenConfig.defaultBlockSize

    // MARK: - Generation state
    @Published var status: JobStatus = .idle
    @Published var currentStep = 0
    @Published var totalSteps = WallpaperGenConfig.defaultSteps
    @Published var rawImage: NSImage?
    @Published var previewImage: NSImage?
    @Published var latestResult: GenerationResult?

    // MARK: - Services
    private let modelManager = ModelManager()
    private let generationService = GenerationService()
    private let pixelService: PixelStylizing = PixelService()
    private let wallpaperService: WallpaperSetting = WallpaperService()

    // MARK: - Computed

    var canGenerate: Bool {
        !prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !status.isBusy
            && modelReady
    }

    var hasImage: Bool {
        previewImage != nil
    }

    // MARK: - Model loading

    func loadModelOnLaunch() {
        Task.detached(priority: .userInitiated) { [weak self] in
            guard let self else { return }
            do {
                let manager = await self.modelManager
                try manager.loadPipeline()
                await MainActor.run {
                    self.modelReady = true
                }
            } catch {
                await MainActor.run {
                    self.modelError = error.localizedDescription
                }
            }
        }
    }

    // MARK: - Reset

    func startFresh() {
        prompt = ""
        rawImage = nil
        previewImage = nil
        latestResult = nil
        status = .idle
        currentStep = 0
    }

    // MARK: - Generation

    func generateWallpaper() {
        guard canGenerate else { return }
        Task { await runGeneration() }
    }

    private func runGeneration() async {
        guard let pipeline = modelManager.getPipeline() else { return }

        do {
            let size = WallpaperGenConfig.generationSize
            let request = GenerationRequest(
                prompt: prompt.trimmingCharacters(in: .whitespacesAndNewlines) + ", realistic easthetic animation style.",
                negativePrompt: "",
                width: size.width,
                height: size.height,
                steps: WallpaperGenConfig.defaultSteps,
                cfgScale: WallpaperGenConfig.defaultCFGScale,
                seed: nil
            )

            totalSteps = request.steps
            currentStep = 0
            status = .running(progress: 0, step: 0, totalSteps: totalSteps)

            let result = try await Task.detached(priority: .userInitiated) {
                try self.generationService.generate(
                    request,
                    pipeline: pipeline
                ) { [weak self] step, total in
                    Task { @MainActor in
                        self?.currentStep = step
                        self?.totalSteps = total
                        let progress = Double(step) / Double(total)
                        self?.status = .running(progress: progress, step: step, totalSteps: total)
                    }
                }
            }.value

            guard let original = NSImage(contentsOf: result.originalImageURL) else {
                throw GenerationError.invalidImage
            }

            let cropped = Self.cropToScreenAspect(original)
            rawImage = cropped
            previewImage = pixelService.applyPixelStyle(to: cropped, blockSize: pixelBlockSize)

            let stylized = previewImage ?? original
            let stylizedURL = try persistPreview(stylized)

            latestResult = GenerationResult(
                request: result.request,
                originalImageURL: result.originalImageURL,
                stylizedImageURL: stylizedURL,
                pixelBlockSize: pixelBlockSize,
                generatedAt: result.generatedAt
            )

            status = .completed(url: stylizedURL)
        } catch {
            status = .failed(error: error as? GenerationError ?? .pipelineFailed(error.localizedDescription))
        }
    }

    // MARK: - Pixel style

    func rerenderPixelStyle() {
        guard let source = rawImage else { return }
        previewImage = pixelService.applyPixelStyle(to: source, blockSize: pixelBlockSize)
        guard let preview = previewImage, let latestResult else { return }
        guard let data = preview.pngData else { return }

        do {
            let fm = FileManager.default
            let baseDir = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSTemporaryDirectory())
            let exportDir = baseDir.appendingPathComponent("PixelWall/Exports/Styled", isDirectory: true)
            try fm.createDirectory(at: exportDir, withIntermediateDirectories: true, attributes: nil)

            let styledURL = exportDir.appendingPathComponent("styled-\(Int(Date().timeIntervalSince1970)).png")
            try data.write(to: styledURL, options: .atomic)

            self.latestResult = GenerationResult(
                request: latestResult.request,
                originalImageURL: latestResult.originalImageURL,
                stylizedImageURL: styledURL,
                pixelBlockSize: pixelBlockSize,
                generatedAt: latestResult.generatedAt
            )
        } catch {}
    }

    // MARK: - Actions

    func copyPreviewToClipboard() {
        guard let previewImage else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.writeObjects([previewImage])
    }

    func saveCurrentImage() {
        guard let resultURL = latestResult?.stylizedImageURL else { return }
        let panel = NSSavePanel()
        panel.canCreateDirectories = true
        panel.nameFieldStringValue = "wallpaper-\(Int(Date().timeIntervalSince1970)).png"
        panel.allowedContentTypes = [.png]
        guard let window = NSApp.keyWindow else { return }
        panel.beginSheetModal(for: window) { response in
            guard response == .OK, let dest = panel.url else { return }
            try? FileManager.default.copyItem(at: resultURL, to: dest)
        }
    }

    func setAsWallpaper() {
        guard let resultURL = latestResult?.stylizedImageURL else { return }
        Task {
            try? await wallpaperService.setWallpaper(from: resultURL)
        }
    }

    // MARK: - Crop to screen aspect ratio

    private static func cropToScreenAspect(_ image: NSImage) -> NSImage {
        guard let screen = NSScreen.main else { return image }
        let screenAspect = screen.frame.width / screen.frame.height

        let imageSize = image.size
        let imageAspect = imageSize.width / imageSize.height

        // Already matches (or close enough)
        if abs(imageAspect - screenAspect) < 0.01 { return image }

        let cropRect: CGRect
        if screenAspect > imageAspect {
            // Screen is wider → crop top/bottom
            let newHeight = imageSize.width / screenAspect
            let yOffset = (imageSize.height - newHeight) / 2
            cropRect = CGRect(x: 0, y: yOffset, width: imageSize.width, height: newHeight)
        } else {
            // Screen is taller → crop left/right
            let newWidth = imageSize.height * screenAspect
            let xOffset = (imageSize.width - newWidth) / 2
            cropRect = CGRect(x: xOffset, y: 0, width: newWidth, height: imageSize.height)
        }

        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil)?
            .cropping(to: cropRect) else { return image }

        return NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
    }

    private func persistPreview(_ image: NSImage) throws -> URL {
        let fm = FileManager.default
        let baseDir = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let saveDir = baseDir.appendingPathComponent("PixelWall/Exports", isDirectory: true)
        try fm.createDirectory(at: saveDir, withIntermediateDirectories: true, attributes: nil)

        let fileName = "WallpaperGen_\(Int(Date().timeIntervalSince1970)).png"
        let output = saveDir.appendingPathComponent(fileName)
        guard let data = image.pngData else { throw GenerationError.invalidImage }
        try data.write(to: output, options: .atomic)
        return output
    }
}
