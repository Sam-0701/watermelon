import AppKit
import CoreGraphics

// MARK: - DragGestureMonitor

/// Monitors for modifier-key-held-during-drag gestures system-wide.
///
/// **Architecture note (from Tangerine RE):**
/// Uses `CGEventSource` polling (`CGEventSourceFlagsState`, `CGEventSourceKeyState`,
/// `CGEventSourceButtonState`) rather than `NSEvent.addGlobalMonitorForEvents`.
/// This is lighter-weight and **does not require Accessibility permission**,
/// matching Tangerine's onboarding which only asks for Home Folder access.
///
/// The monitor runs a timer that polls the current modifier-key state.
/// When a drag pasteboard is active AND a supported modifier is held,
/// it fires the callback.
final class DragGestureMonitor {

    // MARK: – Types

    enum ModifierState: Sendable {
        case none
        case shift      // → Converter wheel
        case command    // → Tools wheel
        case control    // → Actions wheel
    }

    // MARK: – Properties

    private var pollTimer: Timer?
    private let onModifierDrag: @Sendable (ModifierState) -> Void
    private var lastReportedState: ModifierState = .none
    private let pollInterval: TimeInterval = 0.05  // 50ms = 20 Hz, responsive but not heavy

    // MARK: – Init

    /// - Parameter onModifierDrag: Called when a modifier+drag combination is detected.
    init(onModifierDrag: @escaping @Sendable (ModifierState) -> Void) {
        self.onModifierDrag = onModifierDrag
    }

    deinit {
        stopMonitoring()
    }

    // MARK: – Monitoring

    func startMonitoring() {
        guard pollTimer == nil else { return }

        pollTimer = Timer.scheduledTimer(withTimeInterval: pollInterval, repeats: true) { [weak self] _ in
            self?.pollModifierState()
        }
        // Ensure the timer fires during event tracking (e.g. during drags)
        RunLoop.current.add(pollTimer!, forMode: .common)
    }

    func stopMonitoring() {
        pollTimer?.invalidate()
        pollTimer = nil
    }

    // MARK: – Polling (CGEventSource)

    /// Polls the current modifier flags from `CGEventSource`.
    /// This is the same approach Tangerine uses (confirmed via decompile:
    /// `CGEventSourceFlagsState`, `CGEventSourceButtonState`, `CGEventSourceKeyState`).
    private func pollModifierState() {
        // Read current modifier flags from the combined HID state
        let flags = CGEventSource.flagsState(.combinedSessionState)

        // Only act if a drag pasteboard is active (i.e. the user is actually dragging)
        guard isDragActive() else {
            if lastReportedState != .none {
                lastReportedState = .none
            }
            return
        }

        let currentState: ModifierState
        if flags.contains(.maskShift) {
            currentState = .shift
        } else if flags.contains(.maskCommand) {
            currentState = .command
        } else if flags.contains(.maskControl) {
            currentState = .control
        } else {
            currentState = .none
        }

        // Only fire callback on state change to avoid flooding
        if currentState != lastReportedState {
            lastReportedState = currentState
            onModifierDrag(currentState)
        }
    }

    /// Checks whether a system drag operation is currently in progress
    /// by inspecting the drag pasteboard.
    private func isDragActive() -> Bool {
        let dragPasteboard = NSPasteboard(name: .drag)
        // If the drag pasteboard has items, a drag is likely in progress
        return (dragPasteboard.pasteboardItems?.count ?? 0) > 0
    }
}
