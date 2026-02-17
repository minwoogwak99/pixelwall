import AppKit
import Foundation
import CoreImage
import CoreImage.CIFilterBuiltins

protocol PixelStylizing: Sendable {
    func applyPixelStyle(to image: NSImage, blockSize: Float) -> NSImage
}

final class PixelService: PixelStylizing, @unchecked Sendable {
    private let context = CIContext()

    func applyPixelStyle(to image: NSImage, blockSize: Float) -> NSImage {
        guard let source = image.ciImage else { return image }
        let clampedBlock = max(2, min(160, Int(blockSize)))

        let pixellateFilter = CIFilter.pixellate()

        pixellateFilter.inputImage = source
        pixellateFilter.scale = Float(clampedBlock)

        guard let pixellated = pixellateFilter.outputImage else {
            return image
        }

        let outputImage = applyPosterizeIfNeeded(to: pixellated, blockSize: clampedBlock)
        return outputImage.renderedImage(size: image.size, context: context)
    }

    private func applyPosterizeIfNeeded(to image: CIImage, blockSize: Int) -> CIImage {
        guard blockSize >= 12 else {
            return image
        }
        guard let posterize = CIFilter(name: "CIColorPosterize") else {
            return image
        }
        posterize.setValue(image, forKey: kCIInputImageKey)
        posterize.setValue(max(4, blockSize / 12), forKey: "inputLevels")
        return posterize.outputImage ?? image
    }
}

private extension NSImage {
    var ciImage: CIImage? {
        guard let data = tiffRepresentation else { return nil }
        return CIImage(data: data)
    }
}

private extension CIImage {
    func renderedImage(size: NSSize, context: CIContext) -> NSImage {
        let targetRect = CGRect(origin: .zero, size: size)
        if let cgImage = context.createCGImage(self, from: targetRect) {
            let rep = NSBitmapImageRep(cgImage: cgImage)
            let image = NSImage(size: size)
            image.addRepresentation(rep)
            return image
        }
        let fallback = NSImage(size: size)
        fallback.lockFocus()
        NSColor.black.drawSwatch(in: NSRect(origin: .zero, size: size))
        fallback.unlockFocus()
        return fallback
    }
}
