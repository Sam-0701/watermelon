import SwiftUI
import AppKit

/// Watermelon — macOS menu-bar utility for converting and manipulating files.
///
/// Background-only app (`LSUIElement = true`), no Dock icon.
/// Lives entirely in the menu bar via `NSStatusItem`.
@main
struct WatermelonApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // No visible window scenes — the app is driven by the menu bar icon
        // and the radial wheel overlay. Settings window is opened from the menu.
        Settings {
            SettingsView()
        }
    }
}
