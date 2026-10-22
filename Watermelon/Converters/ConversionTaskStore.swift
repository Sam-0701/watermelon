import Foundation

// MARK: - ConversionTaskStore

/// Tracks active and completed conversion tasks for progress reporting.
///
/// Thread-safe via `@MainActor` — all UI updates happen on the main thread.
@MainActor
final class ConversionTaskStore: ObservableObject {

    // MARK: – Types

    struct ConversionTask: Identifiable {
        let id = UUID()
        let sourceURL: URL
        let action: SegmentAction
        var status: Status = .pending
        var outputURL: URL?
        var error: String?
        let startTime = Date()
        var endTime: Date?

        enum Status: String {
            case pending = "Pending"
            case running = "Running"
            case completed = "Completed"
            case failed = "Failed"
        }

        var duration: TimeInterval? {
            guard let end = endTime else { return nil }
            return end.timeIntervalSince(startTime)
        }
    }

    // MARK: – Properties

    @Published var tasks: [ConversionTask] = []
    @Published var isProcessing = false

    // MARK: – Task Management

    func addTask(source: URL, action: SegmentAction) -> UUID {
        var task = ConversionTask(sourceURL: source, action: action)
        task.status = .running
        tasks.append(task)
        isProcessing = true
        return task.id
    }

    func completeTask(id: UUID, outputURL: URL) {
        guard let index = tasks.firstIndex(where: { $0.id == id }) else { return }
        tasks[index].status = .completed
        tasks[index].outputURL = outputURL
        tasks[index].endTime = Date()
        checkProcessingState()
    }

    func failTask(id: UUID, error: String) {
        guard let index = tasks.firstIndex(where: { $0.id == id }) else { return }
        tasks[index].status = .failed
        tasks[index].error = error
        tasks[index].endTime = Date()
        checkProcessingState()
    }

    func clearCompleted() {
        tasks.removeAll { $0.status == .completed || $0.status == .failed }
    }

    private func checkProcessingState() {
        isProcessing = tasks.contains { $0.status == .running || $0.status == .pending }
    }
}
