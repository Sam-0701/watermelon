import Testing
import Foundation
@testable import Watermelon

// MARK: - WheelModel Tests

/// Unit tests for wheel types, segments, and data models.
@Suite("WheelModel Tests")
struct WheelModelTests {

    // MARK: – WheelType

    @Test("All three wheel types exist")
    func allWheelTypes() {
        let types = WheelType.allCases
        #expect(types.count == 3)
        #expect(types.contains(.converter))
        #expect(types.contains(.tools))
        #expect(types.contains(.actions))
    }

    @Test("Each wheel type has segments")
    func eachWheelHasSegments() {
        for type in WheelType.allCases {
            #expect(!type.segments.isEmpty, "Wheel \(type.rawValue) should have segments")
        }
    }

    @Test("Converter wheel has correct segment count")
    func converterSegmentCount() {
        let segments = WheelType.converter.segments
        #expect(segments.count == 6)  // PNG, JPEG, HEIC, WebP, PDF, TIFF
    }

    @Test("Tools wheel has correct segment count")
    func toolsSegmentCount() {
        let segments = WheelType.tools.segments
        #expect(segments.count == 6)  // Compress, Merge PDF, Split PDF, Metadata, Strip EXIF, Read QR
    }

    @Test("Actions wheel has correct segment count")
    func actionsSegmentCount() {
        let segments = WheelType.actions.segments
        #expect(segments.count == 6)  // AirDrop, Terminal, Copy Path, Copy, Move, Share
    }

    @Test("Modifier key labels are correct")
    func modifierKeyLabels() {
        #expect(WheelType.converter.modifierKeyLabel == "⇧ Shift")
        #expect(WheelType.tools.modifierKeyLabel == "⌘ Command")
        #expect(WheelType.actions.modifierKeyLabel == "⌃ Control")
    }

    // MARK: – WheelSegment

    @Test("All segments have unique IDs")
    func uniqueSegmentIDs() {
        for type in WheelType.allCases {
            let ids = type.segments.map(\.id)
            let uniqueIDs = Set(ids)
            #expect(ids.count == uniqueIDs.count,
                    "Wheel \(type.rawValue) has duplicate segment IDs")
        }
    }

    @Test("All segments have non-empty labels")
    func nonEmptyLabels() {
        for type in WheelType.allCases {
            for segment in type.segments {
                #expect(!segment.label.isEmpty,
                        "Segment \(segment.id) has empty label")
            }
        }
    }

    @Test("All segments have non-empty icon names")
    func nonEmptyIconNames() {
        for type in WheelType.allCases {
            for segment in type.segments {
                #expect(!segment.iconName.isEmpty,
                        "Segment \(segment.id) has empty icon name")
            }
        }
    }

    @Test("Converter segments all have convertImage actions")
    func converterSegmentsHaveConvertActions() {
        for segment in WheelType.converter.segments {
            if case .convertImage = segment.action {
                // Good — it's a convert action
            } else {
                Issue.record("Converter segment \(segment.id) does not have a convertImage action")
            }
        }
    }

    @Test("Segments are Hashable for use in Sets")
    func segmentsAreHashable() {
        let segment1 = WheelSegment.converterSegments[0]
        let segment2 = WheelSegment.converterSegments[1]
        let set: Set<WheelSegment> = [segment1, segment2]
        #expect(set.count == 2)
    }

    // MARK: – ImageFormat

    @Test("All image formats exist")
    func allImageFormats() {
        let formats = ImageFormat.allCases
        #expect(formats.count == 6)
    }

    @Test("Image format UTTypes are valid identifiers")
    func imageFormatUTTypes() {
        for format in ImageFormat.allCases {
            #expect(!format.utType.isEmpty, "\(format.rawValue) has empty UTType")
            #expect(format.utType.contains("."), "\(format.rawValue) UTType '\(format.utType)' looks invalid")
        }
    }

    @Test("Image format raw values are lowercase extensions")
    func imageFormatRawValues() {
        for format in ImageFormat.allCases {
            #expect(format.rawValue == format.rawValue.lowercased(),
                    "\(format.rawValue) should be lowercase")
        }
    }
}
