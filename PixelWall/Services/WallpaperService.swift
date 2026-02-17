import AppKit
import Foundation

protocol WallpaperSetting: Sendable {
    func setWallpaper(from fileURL: URL) async throws
}

final class WallpaperService: WallpaperSetting, Sendable {
    func setWallpaper(from fileURL: URL) async throws {
        let workspace = NSWorkspace.shared
        let screens = NSScreen.screens
        for screen in screens {
            let existingOptions = workspace.desktopImageOptions(for: screen) ?? [:]
            try workspace.setDesktopImageURL(fileURL, for: screen, options: existingOptions)
        }
    }
}
