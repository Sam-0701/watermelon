import Testing
import Foundation
@testable import Watermelon

// MARK: - ConversionTaskStore Tests

/// Tests for the task tracking store.
@Suite("ConversionTaskStore Tests")
struct ConversionTaskStoreTests {

    @Test("Adding a task returns a valid UUID")
    @MainActor
    func addTaskReturnsUUID() {
        let store = ConversionTaskStore()
        let url = URL(fileURLWithPath: "/tmp/test.png")
        let id = store.addTask(source: url, action: .compress)
        #expect(store.tasks.count == 1)
        #expect(store.tasks.first?.id == id)
        #expect(store.tasks.first?.status == .running)
        #expect(store.isProcessing == true)
    }

    @Test("Completing a task updates status")
    @MainActor
    func completeTask() {
        let store = ConversionTaskStore()
        let url = URL(fileURLWithPath: "/tmp/test.png")
        let id = store.addTask(source: url, action: .compress)
        let outputURL = URL(fileURLWithPath: "/tmp/test_compressed.png")
        store.completeTask(id: id, outputURL: outputURL)

        #expect(store.tasks.first?.status == .completed)
        #expect(store.tasks.first?.outputURL == outputURL)
        #expect(store.tasks.first?.endTime != nil)
        #expect(store.tasks.first?.duration != nil)
        #expect(store.isProcessing == false)
    }

    @Test("Failing a task records error")
    @MainActor
    func failTask() {
        let store = ConversionTaskStore()
        let url = URL(fileURLWithPath: "/tmp/test.png")
        let id = store.addTask(source: url, action: .compress)
        store.failTask(id: id, error: "Test error")

        #expect(store.tasks.first?.status == .failed)
        #expect(store.tasks.first?.error == "Test error")
        #expect(store.isProcessing == false)
    }

    @Test("Clear completed removes finished tasks")
    @MainActor
    func clearCompleted() {
        let store = ConversionTaskStore()
        let url1 = URL(fileURLWithPath: "/tmp/a.png")
        let url2 = URL(fileURLWithPath: "/tmp/b.png")
        let url3 = URL(fileURLWithPath: "/tmp/c.png")

        let id1 = store.addTask(source: url1, action: .compress)
        let id2 = store.addTask(source: url2, action: .compress)
        _ = store.addTask(source: url3, action: .compress)

        store.completeTask(id: id1, outputURL: url1)
        store.failTask(id: id2, error: "err")

        #expect(store.tasks.count == 3)
        store.clearCompleted()
        #expect(store.tasks.count == 1)  // Only the running task remains
    }

    @Test("isProcessing is true while any task is running")
    @MainActor
    func isProcessingWhileRunning() {
        let store = ConversionTaskStore()
        let url1 = URL(fileURLWithPath: "/tmp/a.png")
        let url2 = URL(fileURLWithPath: "/tmp/b.png")

        let id1 = store.addTask(source: url1, action: .compress)
        _ = store.addTask(source: url2, action: .compress)

        #expect(store.isProcessing == true)

        store.completeTask(id: id1, outputURL: url1)
        #expect(store.isProcessing == true)  // Second task still running
    }
}

// MARK: - ConversionError Tests

@Suite("ConversionError Tests")
struct ConversionErrorTests {

    @Test("Error descriptions are non-empty")
    func errorDescriptions() {
        let errors: [ConversionError] = [
            .cannotReadSource(URL(fileURLWithPath: "/test")),
            .cannotCreateImage(URL(fileURLWithPath: "/test")),
            .cannotCreateDestination(URL(fileURLWithPath: "/test")),
            .conversionFailed(URL(fileURLWithPath: "/test"), .jpeg),
            .compressionFailed(URL(fileURLWithPath: "/test")),
            .unknownFormat(URL(fileURLWithPath: "/test")),
            .metadataStripFailed(URL(fileURLWithPath: "/test")),
            .pdfPageNotFound(0),
            .qrDetectionFailed,
            .noQRCodeFound,
        ]

        for error in errors {
            #expect(error.errorDescription != nil)
            #expect(!error.errorDescription!.isEmpty)
        }
    }

    @Test("Errors are equatable")
    func errorsAreEquatable() {
        let url = URL(fileURLWithPath: "/test")
        let e1 = ConversionError.cannotReadSource(url)
        let e2 = ConversionError.cannotReadSource(url)
        let e3 = ConversionError.qrDetectionFailed

        #expect(e1 == e2)
        #expect(e1 != e3)
    }
}

// MARK: - URL Extension Tests

@Suite("URL Extension Tests")
struct URLExtensionTests {

    @Test("stem returns filename without extension")
    func stemBasic() {
        let url = URL(fileURLWithPath: "/Users/test/photo.png")
        #expect(url.stem == "photo")
    }

    @Test("stem handles multiple dots")
    func stemMultipleDots() {
        let url = URL(fileURLWithPath: "/tmp/my.photo.2024.png")
        #expect(url.stem == "my.photo.2024")
    }

    @Test("stem handles no extension")
    func stemNoExtension() {
        let url = URL(fileURLWithPath: "/tmp/Makefile")
        #expect(url.stem == "Makefile")
    }

    @Test("stem handles spaces")
    func stemWithSpaces() {
        let url = URL(fileURLWithPath: "/tmp/my photo.png")
        #expect(url.stem == "my photo")
    }
}
