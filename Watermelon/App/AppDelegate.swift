import AppKit
import Combine
import SwiftUI

// MARK: - AppDelegate

/// The app delegate handles menu-bar setup, global drag monitoring,
/// and the conversion overlay lifecycle.
///
/// Architecture (confirmed via RE of Tangerine):
/// - `NSStatusItem` for menu bar presence
/// - `DragGestureMonitor` polls `CGEventSource` for modifier keys
/// - `ConversionOverlayView` (AppKit) handles `NSDraggingDestination`
/// - SwiftUI wheel UI reacts via Combine `@Published` bridge
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {

    // MARK: – Menu Bar

    private var statusItem: NSStatusItem!
    private var dragMonitor: DragGestureMonitor?
    private let conversionStore = ConversionTaskStore()
    private let folderAccess = FolderAccessManager()

    // MARK: – Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMenuBar()
        setupDragMonitor()
        checkFolderAccess()
    }

    // MARK: – Menu Bar Setup (M1)

    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

        if let button = statusItem.button {
            // Use SF Symbol as placeholder; replace with watermelon icon asset later
            button.image = NSImage(systemSymbolName: "circle.hexagongrid.fill", accessibilityDescription: "Watermelon")
            button.image?.size = NSSize(width: 18, height: 18)
            button.action = #selector(menuBarClicked(_:))
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        // Build the status item menu
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "About Watermelon", action: #selector(showAbout), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Open Wheel (⌥W)", action: #selector(openWheelManually), keyEquivalent: "w"))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ","))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit Watermelon", action: #selector(quitApp), keyEquivalent: "q"))
        statusItem.menu = menu
    }

    // MARK: – Drag Monitor Setup (M2 / S1)

    private func setupDragMonitor() {
        dragMonitor = DragGestureMonitor { [weak self] modifierState in
            Task { @MainActor in
                self?.handleModifierDrag(modifierState)
            }
        }
        dragMonitor?.startMonitoring()
    }

    private func handleModifierDrag(_ state: DragGestureMonitor.ModifierState) {
        // Determine which wheel to show based on held modifier key
        let wheelType: WheelType
        switch state {
        case .shift:
            wheelType = .converter
        case .command:
            wheelType = .tools
        case .control:
            wheelType = .actions
        case .none:
            return
        }

        DispatchQueue.main.async { [weak self] in
            self?.showWheel(type: wheelType)
        }
    }

    // MARK: – Wheel Display

    private func showWheel(type: WheelType) {
        let overlayController = ConversionOverlayController.shared
        overlayController.showWheel(type: type, at: NSEvent.mouseLocation)
    }

    // MARK: – Folder Access Check (M5)

    private func checkFolderAccess() {
        if !folderAccess.hasBookmarkedAccess {
            // Show welcome/onboarding window requesting folder access
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                WelcomeWindowController.shared.showWindow(nil)
            }
        }
    }

    // MARK: – Actions

    @objc private func menuBarClicked(_ sender: NSStatusBarButton) {
        // Right-click shows the menu (handled by statusItem.menu)
        // Left-click opens the wheel
        guard let event = NSApp.currentEvent else { return }
        if event.type == .leftMouseUp {
            statusItem.menu = nil  // Temporarily remove menu so click-through works
            openWheelManually()
            // Re-attach menu after a delay
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                self?.setupMenuBar()
            }
        }
    }

    @objc private func openWheelManually() {
        showWheel(type: .converter)
    }

    @objc private func showAbout() {
        NSApp.orderFrontStandardAboutPanel(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func openSettings() {
        NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
}
