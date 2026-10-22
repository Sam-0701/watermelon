# 🍉 Watermelon

> Open-source macOS menu-bar utility for converting and manipulating files — right from Finder.

[![Build & Test](https://github.com/Sam-0701/watermelon/actions/workflows/ci.yml/badge.svg)](https://github.com/Sam-0701/watermelon/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![macOS 26+](https://img.shields.io/badge/macOS-26%2B-blue.svg)](#requirements)

## What is Watermelon?

Watermelon is a **background-only macOS utility** that lives in your menu bar. Hold a modifier key while dragging a file, and a radial wheel appears — drop the file on a segment to instantly convert, compress, or manipulate it.

**🔒 Everything stays on your Mac.** No files are uploaded. No telemetry. No analytics. Zero network activity.

### Three Wheels, Three Modifier Keys

| Modifier | Wheel | What It Does |
|----------|-------|-------------|
| **⇧ Shift** | Converter | Image format conversion (PNG, JPEG, HEIC, WebP, PDF, TIFF) |
| **⌘ Command** | Tools | Compress, merge/split PDF, read/strip EXIF metadata, QR reader |
| **⌃ Control** | Actions | AirDrop, open in Terminal, copy path, copy, move, share |

### How It Works

1. Start dragging a file from Finder
2. Hold a modifier key (Shift / ⌘ / ⌃)
3. A radial wheel appears around your cursor
4. Drop the file on a segment — done!

Or click the 🍉 menu bar icon to open the wheel manually.

## Requirements

- **macOS 26 (Tahoe)** or later — required for Liquid Glass UI
- **Apple Silicon or Intel Mac** (arm64 or x86_64)

> ⚠️ **Unsigned build**: This is a student/open-source project without a paid Apple Developer ID ($99/yr). macOS Gatekeeper will block the first launch — right-click → "Open" → "Open Anyway" to bypass. See [Apple's support article](https://support.apple.com/en-us/HT202491).

## Installation

### From GitHub Releases
1. Download the latest `.zip` from [Releases](https://github.com/Sam-0701/watermelon/releases)
2. Unzip and drag `Watermelon.app` to `/Applications`
3. Right-click → Open → Open Anyway (unsigned build)

### Build from Source
```bash
git clone https://github.com/Sam-0701/watermelon.git
cd watermelon
swift build
swift test
```

## Architecture

```
Watermelon/
├── App/                  # AppDelegate, DragGestureMonitor, overlay controllers
├── Wheel/                # Radial wheel SwiftUI views and data models
├── Converters/           # Image/PDF/file conversion engine (ImageIO, PDFKit)
├── Security/             # Sandbox, security-scoped bookmarks
└── Resources/            # Assets, icon set
```

**Stack:** Swift 6 + SwiftUI (wheel UI) + AppKit (system-level plumbing)

**Key design decisions:**
- `CGEventSource` polling for modifier-key detection (no Accessibility permission needed)
- `NSDraggingDestination` overlay view for drag-and-drop (standard AppKit protocol)
- Combine `@Published` bridge from AppKit → SwiftUI
- Liquid Glass material (`.glassEffect()`) for the wheel segments
- `NSHapticFeedbackManager` for trackpad feedback (degrades silently on non-Force-Touch)

## Privacy & Security

| Claim | How |
|-------|-----|
| No files uploaded | No `com.apple.security.network.client` entitlement |
| No telemetry | Zero analytics SDKs bundled |
| No tracking | No usage counts, no crash reporting phoning home |
| Sandboxed | `com.apple.security.app-sandbox = true` |
| Minimal permissions | Only folder access via security-scoped bookmarks |

## DevSecOps Pipeline

This project follows the full DevSecOps lifecycle:

- **Plan**: GitHub Issues + Projects board (Kanban)
- **Code**: Trunk-based development, feature branches, PR reviews
- **Build**: GitHub Actions CI on every push (`swift build`)
- **Test**: Unit tests run in CI, shift-left testing before merge
- **Release**: Semantic versioning, GitHub Releases with changelog
- **Deploy**: Tagged releases with downloadable `.zip`
- **Operate**: Sandboxed app, least-privilege access, documentation
- **Monitor**: GitHub Issues/Discussions for feedback (no telemetry)

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines.

## License

[MIT](LICENSE) — Samyak (Sam-0701), 2026
