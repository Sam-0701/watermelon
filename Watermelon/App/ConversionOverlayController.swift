import AppKit
import SwiftUI
import Combine

// MARK: - ConversionOverlayController

/// Manages the transparent overlay window that hosts the radial wheel.
///
/// **Architecture (from Tangerine RE):**
/// `ConversionOverlayView` (AppKit, `NSDraggingDestination`) sits in a borderless
/// transparent `NSPanel`. The SwiftUI wheel is hosted inside via `NSHostingView`.
/// Drop operations bridge back to SwiftUI through a Combine `@Published` property.
@MainActor
final class ConversionOverlayController: NSObject {

    static let shared = ConversionOverlayController()

    private var overlayPanel: NSPanel?
    private var overlayView: ConversionOverlayView?
    private var hostingView: NSHostingView<AnyView>?
    private var currentWheelType: WheelType = .converter

    private override init() {
        super.init()
    }

    // MARK: – Show / Hide

    func showWheel(type: WheelType, at screenPoint: NSPoint) {
        currentWheelType = type

        // Dismiss existing overlay if any
        hideWheel()

        // Create the overlay panel (transparent, borderless, above everything)
        let panelSize = NSSize(width: 400, height: 400)
        let panelOrigin = NSPoint(
            x: screenPoint.x - panelSize.width / 2,
            y: screenPoint.y - panelSize.height / 2
        )
        let panelFrame = NSRect(origin: panelOrigin, size: panelSize)

        let panel = NSPanel(
            contentRect: panelFrame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.level = .floating
        panel.hasShadow = false
        panel.isMovableByWindowBackground = false
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        // Create the AppKit overlay view (NSDraggingDestination)
        let overlay = ConversionOverlayView(frame: panelFrame)
        overlay.wheelType = type
        overlay.onDismiss = { [weak self] in
            self?.hideWheel()
        }
        overlay.onFileDropped = { [weak self] urls, segment in
            self?.handleFileDrop(urls: urls, segment: segment)
        }

        // Create the SwiftUI wheel and host it
        let wheelView = RadialWheelView(
            wheelType: type,
            onSegmentSelected: { segment in
                overlay.highlightedSegment = segment
            },
            onDismiss: { [weak self] in
                self?.hideWheel()
            }
        )

        let hosting = NSHostingView(rootView: AnyView(wheelView))
        hosting.frame = NSRect(origin: .zero, size: panelSize)

        overlay.addSubview(hosting)
        panel.contentView = overlay

        // Register for drag types
        overlay.registerForDraggedTypes([.fileURL])

        panel.makeKeyAndOrderFront(nil)
        overlayPanel = panel
        overlayView = overlay
        hostingView = hosting

        // Provide haptic feedback when wheel appears
        NSHapticFeedbackManager.defaultPerformer.perform(
            .alignment,
            performanceTime: .now
        )
    }

    func hideWheel() {
        overlayPanel?.orderOut(nil)
        overlayPanel = nil
        overlayView = nil
        hostingView = nil
    }

    // MARK: – File Drop Handling

    private func handleFileDrop(urls: [URL], segment: WheelSegment) {
        hideWheel()

        Task {
            let converter = ConverterEngine()
            for url in urls {
                do {
                    let result = try await converter.process(file: url, action: segment)
                    print("✅ Processed: \(url.lastPathComponent) → \(result.lastPathComponent)")
                } catch {
                    print("❌ Failed: \(url.lastPathComponent) — \(error.localizedDescription)")
                }
            }
        }
    }
}
