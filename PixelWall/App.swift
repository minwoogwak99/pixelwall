import SwiftUI
import AppKit

enum WallpaperGenConfig {
    static let appName = "PixelWall"

    // Generation defaults (hidden from user)
    static let defaultSteps = 20
    static let defaultCFGScale: Float = 7.5

    // Pixel style
    static let minBlockSize: Float = 3
    static let maxBlockSize: Float = 10
    static let defaultBlockSize: Float = 5

    // Library storage
    static var libraryDirectory: URL {
        let appSupport = FileManager.default.urls(
            for: .applicationSupportDirectory, in: .userDomainMask
        ).first!
        return appSupport.appendingPathComponent("PixelWall/Library", isDirectory: true)
    }

    /// CoreML models are compiled for 512x512. The image is cropped to the
    /// screen's aspect ratio after generation.
    static let generationSize: (width: Int, height: Int) = (512, 512)
}
