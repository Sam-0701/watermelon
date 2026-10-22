import AppKit

// MARK: - ConversionOverlayView

/// An AppKit `NSView` that conforms to `NSDraggingDestination`.
///
/// **Architecture (from Tangerine RE):**
/// Tangerine's `ConversionOverlayView` implements the full `NSDraggingDestination`
/// protocol. `prepareForDragOperation:` only returns `true` when both `sourceURLs`
/// AND `highlightedTarget` are set. `concludeDragOperation:` calls back through
/// `_onDragStateChanged` closure — bridging AppKit drag handling into SwiftUI.
final class ConversionOverlayView: NSView {

    // MARK: – Properties

    var wheelType: WheelType = .converter
    var highlightedSegment: WheelSegment?
    var sourceURLs: [URL] = []
    var onDismiss: (() -> Void)?
    var onFileDropped: (([URL], WheelSegment) -> Void)?

    // MARK: – Drawing

    override var isFlipped: Bool { false }

    override func draw(_ dirtyRect: NSRect) {
        // Transparent background — the SwiftUI wheel handles all rendering
        NSColor.clear.setFill()
        dirtyRect.fill()
    }

    // MARK: – NSDraggingDestination

    override func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation {
        guard let urls = extractFileURLs(from: sender), !urls.isEmpty else {
            return []
        }
        sourceURLs = urls
        return .copy
    }

    override func draggingUpdated(_ sender: any NSDraggingInfo) -> NSDragOperation {
        // The SwiftUI wheel handles visual hover feedback
        // We just need to confirm the drag is still valid
        guard !sourceURLs.isEmpty else { return [] }

        // Provide haptic feedback on segment transitions
        provideHapticFeedback()

        return .copy
    }

    override func draggingExited(_ sender: (any NSDraggingInfo)?) {
        sourceURLs = []
        highlightedSegment = nil
    }

    override func prepareForDragOperation(_ sender: any NSDraggingInfo) -> Bool {
        // Only accept the drop when BOTH source URLs AND a highlighted segment are set
        // (confirmed from Tangerine RE: prepareForDragOperation checks both conditions)
        return !sourceURLs.isEmpty && highlightedSegment != nil
    }

    override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
        guard let segment = highlightedSegment, !sourceURLs.isEmpty else {
            return false
        }
        onFileDropped?(sourceURLs, segment)
        return true
    }

    override func concludeDragOperation(_ sender: (any NSDraggingInfo)?) {
        sourceURLs = []
        highlightedSegment = nil
    }

    // MARK: – Mouse Handling (for click-to-dismiss)

    override func mouseDown(with event: NSEvent) {
        // Click outside wheel segments to dismiss
        let location = convert(event.locationInWindow, from: nil)
        let center = NSPoint(x: bounds.midX, y: bounds.midY)
        let distance = hypot(location.x - center.x, location.y - center.y)

        // If click is outside the wheel radius, dismiss
        let wheelRadius: CGFloat = 160
        if distance > wheelRadius || distance < 30 {
            onDismiss?()
        }
    }

    override func keyDown(with event: NSEvent) {
        // Escape key dismisses the wheel
        if event.keyCode == 53 { // Escape
            onDismiss?()
        }
    }

    override var acceptsFirstResponder: Bool { true }

    // MARK: – Helpers

    private func extractFileURLs(from info: NSDraggingInfo) -> [URL]? {
        let pasteboard = info.draggingPasteboard
        return pasteboard.readObjects(forClasses: [NSURL.self], options: [
            .urlReadingFileURLsOnly: true
        ]) as? [URL]
    }

    private func provideHapticFeedback() {
        // Haptic feedback on segment-to-segment transitions
        // Degrades silently on non-Force-Touch input devices (M10)
        NSHapticFeedbackManager.defaultPerformer.perform(
            .levelChange,
            performanceTime: .now
        )
    }
}
