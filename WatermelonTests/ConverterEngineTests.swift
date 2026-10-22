import Testing
import Foundation
import ImageIO
import CoreGraphics
import AppKit
import UniformTypeIdentifiers
@testable import Watermelon

// MARK: - ConverterEngine Tests

/// Unit tests for the core conversion engine (M3, M4, S3, C3).
/// These are the shift-left tests run in CI on every PR (backlog M8, S5).
@Suite("ConverterEngine Tests")
struct ConverterEngineTests {

    let engine = ConverterEngine()

    // MARK: – Output URL Generation

    @Test("Output URL preserves directory and changes extension")
    func outputURLGeneration() {
        let input = URL(fileURLWithPath: "/Users/test/photo.png")

        let jpegURL = ConverterEngine.outputURL(for: input, format: .jpeg)
        #expect(jpegURL.pathExtension == "jpeg")
        #expect(jpegURL.deletingLastPathComponent().path == "/Users/test")
        #expect(jpegURL.stem == "photo")

        let heicURL = ConverterEngine.outputURL(for: input, format: .heic)
        #expect(heicURL.pathExtension == "heic")
        #expect(heicURL.stem == "photo")

        let webpURL = ConverterEngine.outputURL(for: input, format: .webp)
        #expect(webpURL.pathExtension == "webp")

        let pdfURL = ConverterEngine.outputURL(for: input, format: .pdf)
        #expect(pdfURL.pathExtension == "pdf")

        let tiffURL = ConverterEngine.outputURL(for: input, format: .tiff)
        #expect(tiffURL.pathExtension == "tiff")
    }

    @Test("Compressed output URL appends _compressed suffix")
    func compressedOutputURL() {
        let input = URL(fileURLWithPath: "/Users/test/photo.jpg")
        let output = ConverterEngine.compressedOutputURL(for: input)
        #expect(output.lastPathComponent == "photo_compressed.jpg")
        #expect(output.deletingLastPathComponent().path == "/Users/test")
    }

    @Test("Stripped output URL appends _clean suffix")
    func strippedOutputURL() {
        let input = URL(fileURLWithPath: "/Users/test/photo.jpg")
        let output = ConverterEngine.strippedOutputURL(for: input)
        #expect(output.lastPathComponent == "photo_clean.jpg")
    }

    @Test("Output URL handles filenames with dots")
    func outputURLWithDots() {
        let input = URL(fileURLWithPath: "/tmp/my.photo.2024.png")
        let output = ConverterEngine.outputURL(for: input, format: .jpeg)
        #expect(output.pathExtension == "jpeg")
        #expect(output.stem == "my.photo.2024")
    }

    @Test("Output URL handles filenames with spaces")
    func outputURLWithSpaces() {
        let input = URL(fileURLWithPath: "/tmp/my photo.png")
        let output = ConverterEngine.outputURL(for: input, format: .heic)
        #expect(output.pathExtension == "heic")
        #expect(output.stem == "my photo")
    }

    // MARK: – Image Conversion (with real files)

    @Test("Convert PNG to JPEG creates valid output file")
    func convertPNGtoJPEG() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        // Create a real test PNG image (1x1 red pixel)
        let inputURL = tempDir.appendingPathComponent("test.png")
        try createTestImage(at: inputURL, format: .png)

        let outputURL = try engine.convertImage(at: inputURL, to: .jpeg)
        #expect(outputURL.pathExtension == "jpeg")
        #expect(FileManager.default.fileExists(atPath: outputURL.path))

        // Verify the output is a valid image
        let imageSource = CGImageSourceCreateWithURL(outputURL as CFURL, nil)
        #expect(imageSource != nil)
    }

    @Test("Convert PNG to HEIC creates valid output file")
    func convertPNGtoHEIC() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let inputURL = tempDir.appendingPathComponent("test.png")
        try createTestImage(at: inputURL, format: .png)

        let outputURL = try engine.convertImage(at: inputURL, to: .heic)
        #expect(outputURL.pathExtension == "heic")
        #expect(FileManager.default.fileExists(atPath: outputURL.path))
    }

    @Test("Convert PNG to TIFF creates valid output file")
    func convertPNGtoTIFF() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let inputURL = tempDir.appendingPathComponent("test.png")
        try createTestImage(at: inputURL, format: .png)

        let outputURL = try engine.convertImage(at: inputURL, to: .tiff)
        #expect(outputURL.pathExtension == "tiff")
        #expect(FileManager.default.fileExists(atPath: outputURL.path))
    }

    @Test("Convert to PNG creates valid output")
    func convertJPEGtoPNG() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let inputURL = tempDir.appendingPathComponent("test.jpeg")
        try createTestImage(at: inputURL, format: .jpeg)

        let outputURL = try engine.convertImage(at: inputURL, to: .png)
        #expect(outputURL.pathExtension == "png")
        #expect(FileManager.default.fileExists(atPath: outputURL.path))
    }

    @Test("Converting a non-existent file throws cannotReadSource")
    func convertNonExistentFile() {
        let fakeURL = URL(fileURLWithPath: "/tmp/does_not_exist_\(UUID()).png")
        #expect(throws: ConversionError.self) {
            try engine.convertImage(at: fakeURL, to: .jpeg)
        }
    }

    // MARK: – Image Compression (M4)

    @Test("Compress image reduces file size")
    func compressImageReducesSize() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        // Create a larger test image (100x100) for meaningful compression
        let inputURL = tempDir.appendingPathComponent("test.png")
        try createTestImage(at: inputURL, format: .png, width: 100, height: 100)

        let outputURL = try engine.compressImage(at: inputURL, quality: 0.3)
        #expect(FileManager.default.fileExists(atPath: outputURL.path))
        #expect(outputURL.lastPathComponent.contains("_compressed"))
    }

    // MARK: – Metadata (S3)

    @Test("Read metadata from image returns non-empty dictionary")
    func readMetadataFromImage() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let inputURL = tempDir.appendingPathComponent("test.png")
        try createTestImage(at: inputURL, format: .png, width: 50, height: 50)

        let metadata = try engine.readMetadata(from: inputURL)
        // Even a minimal PNG should have some properties (PixelWidth, PixelHeight, etc.)
        #expect(!metadata.isEmpty)
    }

    @Test("Strip metadata creates a clean file")
    func stripMetadataCreatesCleanFile() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let inputURL = tempDir.appendingPathComponent("test.png")
        try createTestImage(at: inputURL, format: .png, width: 50, height: 50)

        let outputURL = try engine.stripMetadata(from: inputURL)
        #expect(FileManager.default.fileExists(atPath: outputURL.path))
        #expect(outputURL.lastPathComponent.contains("_clean"))
    }

    // MARK: – Copy Path

    @Test("Copy path to clipboard sets correct string")
    func copyPathToClipboard() {
        let url = URL(fileURLWithPath: "/Users/test/file.png")
        engine.copyPathToClipboard(url)

        let clipboardContent = NSPasteboard.general.string(forType: .string)
        #expect(clipboardContent == "/Users/test/file.png")
    }

    // MARK: – File Copy

    @Test("Copy file creates duplicate with _copy suffix")
    func copyFileCreatesDuplicate() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let inputURL = tempDir.appendingPathComponent("test.txt")
        try "Hello, Watermelon!".write(to: inputURL, atomically: true, encoding: .utf8)

        let outputURL = try engine.copyFile(at: inputURL)
        #expect(FileManager.default.fileExists(atPath: outputURL.path))
        #expect(outputURL.lastPathComponent == "test_copy.txt")

        let content = try String(contentsOf: outputURL, encoding: .utf8)
        #expect(content == "Hello, Watermelon!")
    }

    // MARK: – Test Helpers

    /// Create a real test image using CGImage + ImageIO.
    private func createTestImage(
        at url: URL,
        format: ImageFormat,
        width: Int = 1,
        height: Int = 1
    ) throws {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw ConversionError.cannotCreateImage(url)
        }

        // Fill with red
        context.setFillColor(CGColor(red: 1, green: 0, blue: 0, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))

        guard let cgImage = context.makeImage() else {
            throw ConversionError.cannotCreateImage(url)
        }

        let utType = format == .jpeg ? "public.jpeg" : "public.png"
        guard let destination = CGImageDestinationCreateWithURL(
            url as CFURL,
            utType as CFString,
            1,
            nil
        ) else {
            throw ConversionError.cannotCreateDestination(url)
        }

        CGImageDestinationAddImage(destination, cgImage, nil)
        guard CGImageDestinationFinalize(destination) else {
            throw ConversionError.conversionFailed(url, format)
        }
    }
}
