import Foundation
import AppKit
import UniformTypeIdentifiers

// MARK: - ConverterEngine

/// Core file conversion engine (M3, M4).
///
/// Uses Apple's `ImageIO` / `CoreImage` for image conversions.
/// No third-party dependencies for the MVP image pipeline.
/// All processing is local — no network calls (M6).
struct ConverterEngine: Sendable {

    // MARK: – Public API

    /// Process a file with the given wheel segment action.
    /// - Returns: URL of the output file.
    func process(file url: URL, action segment: WheelSegment) async throws -> URL {
        switch segment.action {
        case .convertImage(let format):
            return try convertImage(at: url, to: format)
        case .compress:
            return try compressImage(at: url)
        case .pdfMerge:
            // Single-file merge is a no-op; multi-file handled by batch
            return url
        case .pdfSplit:
            return try splitPDF(at: url)
        case .readMetadata:
            try printMetadata(for: url)
            return url
        case .stripMetadata:
            return try stripMetadata(from: url)
        case .readQRCode:
            _ = try readQRCode(from: url)
            return url
        case .copyPath:
            copyPathToClipboard(url)
            return url
        case .copyFile:
            return try copyFile(at: url)
        case .openInTerminal:
            openInTerminal(url)
            return url
        case .airdrop:
            shareViaAirDrop(url)
            return url
        case .moveFile:
            return url  // Requires destination picker — deferred
        case .share:
            shareViaAirDrop(url)  // Uses system Share Sheet
            return url
        }
    }

    // MARK: – Image Conversion (M3)

    /// Convert an image file to the specified format using ImageIO.
    /// Always uses highest-quality settings — no silent quality loss.
    func convertImage(at url: URL, to format: ImageFormat) throws -> URL {
        guard let imageSource = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            throw ConversionError.cannotReadSource(url)
        }

        guard let cgImage = CGImageSourceCreateImageAtIndex(imageSource, 0, nil) else {
            throw ConversionError.cannotCreateImage(url)
        }

        let outputURL = Self.outputURL(for: url, format: format)

        guard let destination = CGImageDestinationCreateWithURL(
            outputURL as CFURL,
            UTType(format.utType)!.identifier as CFString,
            1,
            nil
        ) else {
            throw ConversionError.cannotCreateDestination(outputURL)
        }

        // High-quality conversion properties
        let properties: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: 1.0,  // Max quality
        ]

        CGImageDestinationAddImage(destination, cgImage, properties as CFDictionary)

        guard CGImageDestinationFinalize(destination) else {
            throw ConversionError.conversionFailed(url, format)
        }

        return outputURL
    }

    // MARK: – Image Compression (M4)

    /// Compress an image to reduce file size.
    /// Uses JPEG compression with configurable quality.
    func compressImage(at url: URL, quality: Double = 0.7) throws -> URL {
        guard let imageSource = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            throw ConversionError.cannotReadSource(url)
        }

        guard let cgImage = CGImageSourceCreateImageAtIndex(imageSource, 0, nil) else {
            throw ConversionError.cannotCreateImage(url)
        }

        let outputURL = Self.compressedOutputURL(for: url)

        guard let destination = CGImageDestinationCreateWithURL(
            outputURL as CFURL,
            UTType.jpeg.identifier as CFString,
            1,
            nil
        ) else {
            throw ConversionError.cannotCreateDestination(outputURL)
        }

        let properties: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: quality,
        ]

        CGImageDestinationAddImage(destination, cgImage, properties as CFDictionary)

        guard CGImageDestinationFinalize(destination) else {
            throw ConversionError.compressionFailed(url)
        }

        return outputURL
    }

    // MARK: – PDF Split (S2)

    /// Split a PDF into individual pages.
    func splitPDF(at url: URL) throws -> URL {
        guard let pdfDocument = PDFDocumentWrapper(url: url) else {
            throw ConversionError.cannotReadSource(url)
        }

        let outputDir = url.deletingLastPathComponent()
            .appendingPathComponent("\(url.stem)_pages", isDirectory: true)

        try FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

        for pageIndex in 0..<pdfDocument.pageCount {
            let pageURL = outputDir.appendingPathComponent("page_\(pageIndex + 1).pdf")
            try pdfDocument.writePage(at: pageIndex, to: pageURL)
        }

        return outputDir
    }

    // MARK: – Metadata (S3)

    /// Read and print metadata for a file.
    func printMetadata(for url: URL) throws {
        let metadata = try readMetadata(from: url)
        for (key, value) in metadata.sorted(by: { $0.key < $1.key }) {
            print("  \(key): \(value)")
        }
    }

    /// Read metadata dictionary from an image file.
    func readMetadata(from url: URL) throws -> [String: Any] {
        guard let imageSource = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            throw ConversionError.cannotReadSource(url)
        }

        guard let properties = CGImageSourceCopyPropertiesAtIndex(imageSource, 0, nil) as? [String: Any] else {
            return [:]
        }

        return properties
    }

    /// Strip EXIF/metadata from an image, returning a clean copy.
    func stripMetadata(from url: URL) throws -> URL {
        guard let imageSource = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            throw ConversionError.cannotReadSource(url)
        }

        guard let cgImage = CGImageSourceCreateImageAtIndex(imageSource, 0, nil) else {
            throw ConversionError.cannotCreateImage(url)
        }

        // Determine original format
        guard let uti = CGImageSourceGetType(imageSource) else {
            throw ConversionError.unknownFormat(url)
        }

        let outputURL = Self.strippedOutputURL(for: url)

        guard let destination = CGImageDestinationCreateWithURL(
            outputURL as CFURL, uti, 1, nil
        ) else {
            throw ConversionError.cannotCreateDestination(outputURL)
        }

        // Add image WITHOUT metadata (empty properties dict strips EXIF)
        CGImageDestinationAddImage(destination, cgImage, [:] as CFDictionary)

        guard CGImageDestinationFinalize(destination) else {
            throw ConversionError.metadataStripFailed(url)
        }

        return outputURL
    }

    // MARK: – QR Code (C3)

    /// Read QR codes from an image using Vision framework.
    func readQRCode(from url: URL) throws -> [String] {
        guard let imageSource = CGImageSourceCreateWithURL(url as CFURL, nil),
              let cgImage = CGImageSourceCreateImageAtIndex(imageSource, 0, nil) else {
            throw ConversionError.cannotReadSource(url)
        }

        // Use CIDetector for QR code detection
        let ciImage = CIImage(cgImage: cgImage)
        guard let detector = CIDetector(
            ofType: CIDetectorTypeQRCode,
            context: nil,
            options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]
        ) else {
            throw ConversionError.qrDetectionFailed
        }

        let features = detector.features(in: ciImage)
        let messages = features.compactMap { ($0 as? CIQRCodeFeature)?.messageString }

        if messages.isEmpty {
            throw ConversionError.noQRCodeFound
        }

        return messages
    }

    // MARK: – File Actions

    func copyPathToClipboard(_ url: URL) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(url.path, forType: .string)
    }

    func copyFile(at url: URL) throws -> URL {
        let outputURL = url.deletingLastPathComponent()
            .appendingPathComponent("\(url.stem)_copy.\(url.pathExtension)")
        try FileManager.default.copyItem(at: url, to: outputURL)
        return outputURL
    }

    func openInTerminal(_ url: URL) {
        let folder = url.hasDirectoryPath ? url : url.deletingLastPathComponent()
        NSWorkspace.shared.openApplication(
            at: URL(fileURLWithPath: "/System/Applications/Utilities/Terminal.app"),
            configuration: {
                let config = NSWorkspace.OpenConfiguration()
                config.arguments = [folder.path]
                return config
            }()
        )
    }

    func shareViaAirDrop(_ url: URL) {
        // Uses NSSharingServicePicker — system Share Sheet (C4)
        let _ = NSSharingServicePicker(items: [url])
        // The picker needs to be shown from a view — handled by the UI layer
    }

    // MARK: – Helpers

    /// Generate an output URL in the same directory with the new extension.
    static func outputURL(for inputURL: URL, format: ImageFormat) -> URL {
        let directory = inputURL.deletingLastPathComponent()
        let stem = inputURL.stem
        return directory.appendingPathComponent("\(stem).\(format.rawValue)")
    }

    /// Generate a compressed output URL.
    static func compressedOutputURL(for inputURL: URL) -> URL {
        let directory = inputURL.deletingLastPathComponent()
        let stem = inputURL.stem
        let ext = inputURL.pathExtension
        return directory.appendingPathComponent("\(stem)_compressed.\(ext)")
    }

    /// Generate a metadata-stripped output URL.
    static func strippedOutputURL(for inputURL: URL) -> URL {
        let directory = inputURL.deletingLastPathComponent()
        let stem = inputURL.stem
        let ext = inputURL.pathExtension
        return directory.appendingPathComponent("\(stem)_clean.\(ext)")
    }
}

// MARK: - URL Extension

extension URL {
    /// The filename without extension.
    var stem: String {
        deletingPathExtension().lastPathComponent
    }
}

// MARK: - PDFDocumentWrapper

/// Lightweight wrapper around PDFKit's PDFDocument for testability.
struct PDFDocumentWrapper {
    private let url: URL

    init?(url: URL) {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        self.url = url
    }

    var pageCount: Int {
        // Use PDFKit lazily (imported only here)
        guard let doc = loadDocument() else { return 0 }
        return doc.pageCount
    }

    func writePage(at index: Int, to outputURL: URL) throws {
        guard let doc = loadDocument(),
              let page = doc.page(at: index) else {
            throw ConversionError.pdfPageNotFound(index)
        }

        let singlePageDoc = PDFDocumentClass()
        singlePageDoc.insert(page, at: 0)
        singlePageDoc.write(to: outputURL)
    }

    private func loadDocument() -> PDFDocumentClass? {
        PDFDocumentClass(url: url)
    }
}

// Typealias to avoid naming collision
import PDFKit
typealias PDFDocumentClass = PDFKit.PDFDocument

// MARK: - ConversionError

/// Errors that can occur during file conversion.
enum ConversionError: LocalizedError, Equatable {
    case cannotReadSource(URL)
    case cannotCreateImage(URL)
    case cannotCreateDestination(URL)
    case conversionFailed(URL, ImageFormat)
    case compressionFailed(URL)
    case unknownFormat(URL)
    case metadataStripFailed(URL)
    case pdfPageNotFound(Int)
    case qrDetectionFailed
    case noQRCodeFound

    var errorDescription: String? {
        switch self {
        case .cannotReadSource(let url):
            return "Cannot read file: \(url.lastPathComponent)"
        case .cannotCreateImage(let url):
            return "Cannot decode image: \(url.lastPathComponent)"
        case .cannotCreateDestination(let url):
            return "Cannot create output: \(url.lastPathComponent)"
        case .conversionFailed(let url, let format):
            return "Failed to convert \(url.lastPathComponent) to \(format.rawValue)"
        case .compressionFailed(let url):
            return "Failed to compress \(url.lastPathComponent)"
        case .unknownFormat(let url):
            return "Unknown format: \(url.lastPathComponent)"
        case .metadataStripFailed(let url):
            return "Failed to strip metadata from \(url.lastPathComponent)"
        case .pdfPageNotFound(let index):
            return "PDF page \(index) not found"
        case .qrDetectionFailed:
            return "QR code detection failed"
        case .noQRCodeFound:
            return "No QR code found in image"
        }
    }
}
