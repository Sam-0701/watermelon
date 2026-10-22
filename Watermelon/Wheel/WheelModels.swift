import Foundation

// MARK: - WheelType

/// The three wheels, mapped to modifier keys (S1).
/// - Shift → Converter (format conversions)
/// - ⌘ → Tools (compress, crop, metadata, etc.)
/// - ⌃ → Actions (AirDrop, Terminal, copy path, etc.)
enum WheelType: String, CaseIterable, Sendable {
    case converter = "Converter"
    case tools = "Tools"
    case actions = "Actions"

    var segments: [WheelSegment] {
        switch self {
        case .converter:
            return WheelSegment.converterSegments
        case .tools:
            return WheelSegment.toolsSegments
        case .actions:
            return WheelSegment.actionsSegments
        }
    }

    var modifierKeyLabel: String {
        switch self {
        case .converter: return "⇧ Shift"
        case .tools:     return "⌘ Command"
        case .actions:   return "⌃ Control"
        }
    }
}

// MARK: - WheelSegment

/// A single segment (petal) in the radial wheel.
struct WheelSegment: Identifiable, Hashable, Sendable {
    let id: String
    let label: String
    let iconName: String           // SF Symbol name
    let action: SegmentAction

    // MARK: – Converter Segments (M3)

    static let converterSegments: [WheelSegment] = [
        WheelSegment(id: "png",  label: "PNG",  iconName: "photo",          action: .convertImage(.png)),
        WheelSegment(id: "jpeg", label: "JPEG", iconName: "photo.fill",     action: .convertImage(.jpeg)),
        WheelSegment(id: "heic", label: "HEIC", iconName: "photo.on.rectangle", action: .convertImage(.heic)),
        WheelSegment(id: "webp", label: "WebP", iconName: "globe",          action: .convertImage(.webp)),
        WheelSegment(id: "pdf",  label: "PDF",  iconName: "doc.richtext",   action: .convertImage(.pdf)),
        WheelSegment(id: "tiff", label: "TIFF", iconName: "rectangle.split.3x3", action: .convertImage(.tiff)),
    ]

    // MARK: – Tools Segments (M4, S2, S3)

    static let toolsSegments: [WheelSegment] = [
        WheelSegment(id: "compress",    label: "Compress",    iconName: "arrow.down.doc",       action: .compress),
        WheelSegment(id: "pdfMerge",    label: "Merge PDF",   iconName: "doc.on.doc",           action: .pdfMerge),
        WheelSegment(id: "pdfSplit",    label: "Split PDF",   iconName: "scissors",             action: .pdfSplit),
        WheelSegment(id: "metadata",    label: "Metadata",    iconName: "info.circle",          action: .readMetadata),
        WheelSegment(id: "stripMeta",   label: "Strip EXIF",  iconName: "xmark.shield",         action: .stripMetadata),
        WheelSegment(id: "qrRead",      label: "Read QR",     iconName: "qrcode.viewfinder",    action: .readQRCode),
    ]

    // MARK: – Actions Segments (C4)

    static let actionsSegments: [WheelSegment] = [
        WheelSegment(id: "airdrop",   label: "AirDrop",    iconName: "airplayaudio",            action: .airdrop),
        WheelSegment(id: "terminal",  label: "Terminal",    iconName: "terminal",                action: .openInTerminal),
        WheelSegment(id: "copyPath",  label: "Copy Path",  iconName: "doc.on.clipboard",        action: .copyPath),
        WheelSegment(id: "copy",      label: "Copy",       iconName: "doc.on.doc.fill",         action: .copyFile),
        WheelSegment(id: "move",      label: "Move",       iconName: "folder",                  action: .moveFile),
        WheelSegment(id: "share",     label: "Share",       iconName: "square.and.arrow.up",     action: .share),
    ]
}

// MARK: - SegmentAction

/// What happens when a file is dropped on a segment.
enum SegmentAction: Hashable, Sendable {
    case convertImage(ImageFormat)
    case compress
    case pdfMerge
    case pdfSplit
    case readMetadata
    case stripMetadata
    case readQRCode
    case airdrop
    case openInTerminal
    case copyPath
    case copyFile
    case moveFile
    case share
}

// MARK: - ImageFormat

/// Supported image output formats (M3).
enum ImageFormat: String, CaseIterable, Sendable {
    case png  = "png"
    case jpeg = "jpeg"
    case heic = "heic"
    case webp = "webp"
    case pdf  = "pdf"
    case tiff = "tiff"

    /// The UTType string for this format.
    var utType: String {
        switch self {
        case .png:  return "public.png"
        case .jpeg: return "public.jpeg"
        case .heic: return "public.heic"
        case .webp: return "org.webmproject.webp"
        case .pdf:  return "com.adobe.pdf"
        case .tiff: return "public.tiff"
        }
    }
}
