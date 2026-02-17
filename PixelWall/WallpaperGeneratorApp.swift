import SwiftUI
import AppKit

@main
struct PixelWallApp: App {
    @NSApplicationDelegateAdaptor(AppActivationDelegate.self) private var appDelegate
    @StateObject private var viewModel = GenerationViewModel()
    @StateObject private var libraryVM = LibraryViewModel()

    var body: some Scene {
        WindowGroup {
            SidebarView()
                .environmentObject(viewModel)
                .environmentObject(libraryVM)
        }
        .windowResizability(.contentMinSize)
        .defaultSize(width: 980, height: 560)
    }
}

private final class AppActivationDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
        focusMainWindow()
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        focusMainWindow()
    }

    private func focusMainWindow() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            if let window = NSApp.windows.first {
                window.titlebarAppearsTransparent = true
                window.makeKeyAndOrderFront(nil)
                window.orderFrontRegardless()
            }
        }
    }
}
