# Watermelon — macOS DevSecOps Project Plan

*Open-source macOS utility, reverse-engineered from a radial drag-and-drop file-tool app, built end-to-end on the DevSecOps lifecycle*

## 1. Concept

**Watermelon** is a macOS menu-bar utility for converting and manipulating files without leaving Finder. The core interaction model is borrowed from the reference app in your screenshots: hold a modifier key while dragging a file, and a radial menu appears around the cursor; drop the file on a segment to act on it instantly, entirely on-device.

The visual identity is a watermelon slice built on Apple's Liquid Glass material, not a generic painted wheel:

- **Glass body** — the wheel sits on a translucent Liquid Glass material (Apple's macOS 26 design system), not a flat painted color
- **Red accent** — the single highlight color, used the way the reference app uses orange: only the active/hovered segment goes solid red, everything else stays a neutral glass tint
- **Black seeds (optional)** — small seed-shaped marks used sparingly as icon accents, not a base color, keeping the palette mostly red-on-glass like the reference app's accent-on-dark-glass look
- **Center hub** — shows a live thumbnail of the dragged file plus its size/name, matching the reference app's behavior

## 2. Reverse-Engineering the Reference App

From the screenshots, here's what the reference app actually does, broken into things worth replicating (for the project's learning value) vs reinterpreting:

**Interaction model**

- Lives in the menu bar, not the Dock — a background-only utility
- A drag-and-hold-modifier gesture (not a click) summons a radial menu near the pointer, while a file is already mid-drag out of Finder
- The modifier key held determines which wheel appears: **Shift** → Converter, **⌘ (Command)** → Tools, **⌃ (Control)** → Actions
- While the wheel is open, the dragged file's thumbnail and filename float near the cursor with the system's green "+" copy badge; dropping on a segment runs that action and the center hub updates to the resulting file size
- The hovered segment is the only one that goes solid-color (orange in the reference app); every other segment stays a neutral frosted-glass tint — the pattern Watermelon's red accent should follow
- Supports multi-file drags, processed as a batch

**Capability surface** (grouped into three wheels)

- *Converter*: image, video, audio, and document/archive format conversion
- *Tools*: compress, crop/annotate/redact, trim/split/join, normalize audio, metadata read/strip, PDF merge/split, QR reading
- *Actions*: AirDrop, open in Terminal, float-on-top, copy path, copy, move

**System behavior**

- Explicitly markets "processing happens on your Mac, nothing uploaded" — a privacy/security claim that's also good DevSecOps hygiene (no network egress surface to secure)
- Has an onboarding flow that requests Home Folder access up front via a macOS permission dialog, rather than per-folder prompts — this is a security-scoped bookmark / sandbox entitlement pattern
- Gives haptic feedback through the trackpad as the cursor moves between segments — the same pattern PowerPoint uses for alignment snapping

For Watermelon, the honest scope for a single-semester college project is to **reimplement the interaction model and a representative slice of the capability surface**, not the entire tool catalog — more on this in the backlog below.

## 3. DevSecOps Lifecycle Applied to Watermelon

Your notes lay out the lifecycle as Plan → Code → Build → Test → Release → Deploy → Operate → Monitor, with security folded into every stage rather than bolted on at the end (DevSecOps = DevOps + Security). Here's what each stage means concretely for this project:

### Plan

- Define scope via a prioritized backlog (Section 5) — initial needs, platform (macOS only), infra (none — client-only app), security/compliance posture, governance (license, contribution rules)
- Tooling: GitHub Issues + a Projects board (Kanban) as the backlog; GitHub itself as the single source of truth

### Code

- Git from commit one, trunk-based with short-lived feature branches (`feat/converter-core`, `feat/wheel-ui`, …)
- Unit tests written alongside each conversion/tool function, not after
- Peer review substitute: since this is a solo/small-team student project, use GitHub PR review (even self-review against a checklist) before merging to `main` — this is what "peer reviews" becomes in a one-person team, and it's still worth documenting in your report as the DevSecOps practice you followed
- Static analysis / linting from day one: SwiftLint (or your toolchain's equivalent) run on every commit

### Build

- CI builds the app on every push — GitHub Actions with a `macos-latest` runner, `xcodebuild` (or your toolchain's build command)
- Build artifacts (the `.app` bundle) archived as a workflow artifact, not committed to the repo

### Test

- Unit tests (conversion correctness, file-size math, entitlement checks) run in CI on every PR
- Shift-left testing: run the linter + unit tests + a dependency vulnerability scan *before* merge, not after — this is literally what "shift-left" in your notes means: push testing earlier in the pipeline instead of waiting for a dedicated QA stage

### Release

- Semantic version tags (`v0.1.0`, …), GitHub Releases with a changelog
- Security standard: code-sign the build if you have an Apple Developer ID; if not (common for a student project — a Developer ID costs $99/yr), document in the README that the app is unsigned and explain Gatekeeper's "Open Anyway" step — transparency here *is* the security practice when notarization isn't affordable
- Compliance check: license file present (MIT/GPL — pick one, Section 6), third-party library licenses audited and listed

### Deploy

- "Prod" for a desktop open-source app = a tagged GitHub Release with a downloadable `.dmg`/`.zip`, plus optionally a Homebrew Cask formula later
- No server infra to deploy — this simplifies the pipeline considerably versus a typical DevSecOps web-app example, worth noting explicitly in your report since it's a deliberate architectural choice (client-only, no backend attack surface)

### Operate

- Automation: the GitHub Actions pipeline *is* your automation — build, lint, test, release all triggered by git events, no manual steps
- Workable security: sandboxed app (App Sandbox entitlement), least-privilege folder access via security-scoped bookmarks rather than full-disk access
- Documentation: README (setup, usage, architecture), CONTRIBUTING.md, CHANGELOG.md

### Monitor

- Feedback loop: GitHub Issues/Discussions as the user feedback channel
- Optional, strictly opt-in crash reporting (e.g., a local crash log the user can voluntarily attach to a GitHub issue) rather than any always-on telemetry — this keeps the "nothing leaves your Mac" privacy claim intact end to end, a deliberate security/privacy decision worth calling out in your report
- Improvement: triage feedback back into the Plan-stage backlog, closing the loop

## 4. Language & Framework Feasibility

The reference app's two defining technical challenges aren't the file conversions themselves — they're **(a)** intercepting a system-wide Finder drag gesture and reacting to modifier keys mid-drag, and **(b)** doing it all inside the macOS sandbox/permission model (the Home Folder access screen in your screenshots is a security-scoped bookmark grant). Both are OS-level hooks, which narrows the realistic choices more than it might first appear:

| Option | Global drag/modifier detection? | Native sandbox + folder-access prompts? | Fit with your current skills | Verdict |
| --- | --- | --- | --- | --- |
| **Swift + AppKit/SwiftUI** | Yes — confirmed via static analysis (Section 9): a dedicated monitor class plus `CGEventSource` state polling detects the modifier key, and a standard `NSDraggingDestination`-conforming overlay view (not a raw `NSEvent` global monitor) catches the drag — no Accessibility permission needed | Yes — this is what the APIs are built for | New language, but your C++/OOP background transfers well to Swift's syntax and type system; Xcode is free | **Recommended** |
| **Python (rumps/PyObjC)** | Possible via PyObjC bridging to the same AppKit APIs, but you lose Xcode's tooling and most tutorials/coverage target Swift, not PyObjC, for this exact feature | Workable but clunky — entitlements and sandbox profiles still need to be hand-written as if it were a Swift/Obj-C app | Leverages your strongest language | Fallback only — expect to fight the tooling more than the logic |
| **Electron / JS+HTML** | No clean path — Electron has no first-class access to global drag-session or Finder Sync Extension APIs; you'd still need a native Swift helper underneath, which defeats the point | No — sandboxing an Electron app for this use case is awkward and heavy | Low — no JS experience noted | Not recommended |
| **C++ (Objective-C++ bridge)** | Possible in theory (call AppKit from C++ via `.mm` files) but you'd be hand-rolling everything Swift gives you for free, for no real gain | Same APIs, more boilerplate | You're already setting up C++ on your Mac, but this path adds friction without adding capability | Not recommended for this project |

**Confirmed stack: Swift + SwiftUI for the UI** (the wheel is a great fit for SwiftUI's `Path`/`Canvas` drawing, built and signed via Xcode) **and AppKit for the system-level plumbing** (`NSStatusItem` for the menu bar icon, an `NSDraggingDestination`-conforming overlay view plus `CGEventSource` polling for the held modifier key — confirmed via static analysis, see Section 9, not a raw `NSEvent` global monitor — and `NSOpenPanel` + security-scoped bookmarks for folder access). File conversion leans on Apple's own frameworks where they're sufficient — `ImageIO`/`Core Image` for images, `PDFKit` for PDFs — plus a bundled `ffmpeg` and embedded JVM (Apache POI/PDFBox) for audio/video and Office-document formats Apple's frameworks don't cover, matching the reference app's own approach (Section 9).

**Liquid Glass**: the wheel and its segments are built with SwiftUI's Liquid Glass material (`glassEffect(_:in:)`, wrapped in one `GlassEffectContainer` so segments don't stack glass-on-glass and so the renderer can optimize the hover-to-hover morph), with the active segment switching to `.buttonStyle(.glassProminent)` or a solid red tint on hover — this produces the "neutral glass, one segment lights up" look from Section 2. Per Apple's own adoption guidance, glass should be used sparingly on the most important functional layer (exactly what the wheel is) rather than on every element, and the app should respect the system's Reduce Transparency / Reduce Motion accessibility settings rather than hard-coding the effect. Liquid Glass ships in the macOS 26 (Tahoe) SDK, so **Watermelon's minimum target becomes macOS 26**, built with Xcode 26+ — flag this as a scope decision for your report, since it means the app won't run (or won't look right) on pre-Tahoe Macs.

**Haptics**: segment-to-segment transitions trigger feedback via `NSHapticFeedbackManager` on the built-in trackpad or a Force Touch Magic Trackpad; on a non-Force-Touch input device (external mouse, older trackpad) this should degrade silently rather than error.

If the global-drag-monitor route proves too time-consuming to get right before your deadline, the fallback that keeps the rest of the project identical is to trigger the wheel from a **menu bar click or a global hotkey** instead of a live drag gesture — same wheel UI, same conversion core, same DevSecOps pipeline, just a simpler trigger. Time-box the drag-gesture feature (Section 5) rather than let it block the rest of the pipeline.

## 5. Feature Backlog

Prioritized MoSCoW-style, grouped into milestones. "Slice" = which wheel the feature lives on (Converter / Tools / Actions), matching the reference app's three-wheel structure reinterpreted as watermelon slices.

### Must Have — MVP

| # | Feature | Slice | Notes |
| --- | --- | --- | --- |
| M1 | Menu-bar presence (`NSStatusItem`) with watermelon icon | — | App has no Dock icon, background-only |
| M2 | Trigger the wheel via click or global hotkey | — | Defer live drag-gesture detection to Should-Have |
| M3 | Image format conversion: PNG, JPEG, HEIC, WebP, PDF | Converter | `ImageIO`/`Core Image`, no third-party deps; always highest-quality/lossless settings — no silent quality loss |
| M4 | Image compression (quality slider or target size) | Tools | Reuses M3's `ImageIO` pipeline |
| M5 | Folder/file access permission flow (security-scoped bookmark) | — | Matches the reference app's onboarding screen |
| M6 | Local-only processing, verified by a "no network entitlement" build setting | — | Security requirement, also simplifies threat model — notably stricter than the reference app itself, which declares `network.client` for a RevenueCat paywall and four analytics SDKs (see Section 9) |
| M7 | Repo scaffold: README, LICENSE, CONTRIBUTING.md, `.gitignore` | — | Plan-stage governance deliverable |
| M8 | CI pipeline: build + lint + unit test on every push (GitHub Actions) | — | Core DevSecOps deliverable for the report |
| M9 | Liquid Glass UI for the wheel (`GlassEffectContainer` + `.glassEffect()`) | — | Minimum target macOS 26 (Tahoe); gives the "one segment lights up" look from Section 2 |
| M10 | Haptic feedback on segment hover (`NSHapticFeedbackManager`) | — | Degrades silently on non-Force-Touch input devices |

### Should Have — v1

| # | Feature | Slice | Notes |
| --- | --- | --- | --- |
| S1 | Live drag + modifier-key wheel summon (Shift → Converter, ⌘ → Tools, ⌃ → Actions) | — | The reference app's signature interaction; time-box it |
| S2 | PDF tools: merge, split, PDF↔image | Converter/Tools | `PDFKit` |
| S3 | Metadata read/strip (EXIF) | Tools | Privacy-relevant, good DevSecOps talking point |
| S4 | Batch processing (multi-file drop) | — |  |
| S5 | Unit test coverage for the conversion core (target a concrete %, e.g. 70%) | — | Feeds the Test-stage report section |
| S6 | Dependency vulnerability scan in CI (e.g. GitHub Dependabot / `brew audit`) | — | Shift-left security scanning |

### Could Have — v2 / stretch

| # | Feature | Slice | Notes |
| --- | --- | --- | --- |
| C1 | Audio/video conversion, bundling `ffmpeg` | Converter | Decided: match Tangerine's approach and bundle `ffmpeg` (\~22MB) for full format coverage (FLAC/OGG/Opus/MKV/WMV) rather than staying `AVFoundation`-only — accept the larger binary and bigger dependency-scan surface (S6 covers scanning it) |
| C2 | Crop/annotate/redact for images | Tools |  |
| C3 | QR code reader | Tools | `Vision` framework |
| C4 | AirDrop / Terminal / copy-path / Share quick actions | Actions | The reference app's third wheel. Share routes through macOS's native Share Sheet (`NSSharingServicePicker`) rather than custom per-service code — if Blip (blip.net: cross-platform, end-to-end encrypted, no-size-limit direct transfer, positioned as an AirDrop alternative that works over the internet) registers a macOS Share Extension, it appears there automatically; this also future-proofs the action for anything else installed |
| C5 | Alternate "skin" presets (reuse the color/shape system for other fruits) | — | Clean demo of a theming layer |
| C6 | Code signing + notarization (if a Developer ID becomes available) | — | Otherwise documented as a known limitation |
| C7 | Office document conversion (DOCX/PPTX/XLSX) via a bundled JVM + Apache POI/PDFBox | Converter | Decided: match Tangerine's approach rather than native TextKit, which doesn't round-trip Office formats well; adds a bundled JVM (tens of MB) alongside `ffmpeg` — same dependency-scan trade-off as C1 |

### Won't Have (this iteration)

- Any cloud sync, account system, or always-on telemetry
- Windows/Linux ports

## 6. Open Decisions for You

- **License**: MIT (simplest, most permissive) vs GPLv3 (copyleft, keeps forks open) — either is a fine DevSecOps "governance" answer; pick based on how you want forks handled
- **Repo name**: `watermelon` vs something like `watermelon-app` if the short name is taken on GitHub
- **Drag-gesture time-box**: how many days/weeks you're willing to spend on the real Shift/⌘/⌃ drag mechanism (S1) before falling back to M2's click/hotkey trigger
- **Minimum macOS version**: Liquid Glass requires macOS 26 (Tahoe) or later — worth confirming this is fine for your demo/grading environment, since older Macs won't run it or won't render it correctly
- **Share mechanism**: planned as the system Share Sheet so Blip appears automatically if it's installed and registers a Share Extension — worth a quick manual check (right-click a file → Share in Finder, see if Blip is listed) before relying on this, since no public Blip SDK/API turned up for a direct integration

## 7. Suggested Repo Structure

```
watermelon/
├── Watermelon/              # App source (Swift)
│   ├── App/                 # App delegate, status item, entry point
│   ├── Wheel/                # Radial menu UI (SwiftUI)
│   ├── Converters/           # Image/PDF/etc. conversion logic
│   ├── Security/             # Sandbox, bookmarks, entitlements
│   └── Resources/            # Assets, watermelon icon set
├── WatermelonTests/          # Unit tests
├── .github/workflows/        # CI pipeline (build, lint, test, release)
├── docs/                     # Architecture notes, DevSecOps writeup for your report
├── CONTRIBUTING.md
├── CHANGELOG.md
├── LICENSE
└── README.md
```

## 8. Suggested Milestones

| Sprint | Focus | DevSecOps stages covered |
| --- | --- | --- |
| 1 | Repo scaffold, CI skeleton, backlog finalized | Plan |
| 2 | M1–M6 (MVP conversion core + menu bar + permissions) | Code, Build |
| 3 | Testing + first tagged release | Test, Release |
| 4 | S1–S4 (drag gesture, more tools, batch) | Code, Build, Test |
| 5 | Security scan hardening, docs, demo, write-up | Operate, Monitor |

## 9. Reverse-Engineering Findings — Tangerine 2.0.2 (static analysis)

Static analysis of the actual `.app` bundle (triage + metadata parsing + string search — nothing executed), confirming and extending what the screenshots showed:

**Bundle facts** (confirmed: Info.plist)

- Bundle ID `com.th.Tangerine`, version 2.0.2 (build 9), minimum macOS 13.0 — notably more backward-compatible than Watermelon's planned macOS 26 floor, a trade-off worth naming in your report (Liquid Glass vs. wider reach)
- arm64-only slice in this copy (no x86\_64 build present)

**Entitlements** (confirmed: embedded entitlements)

- `com.apple.security.app-sandbox: true` — confirms the sandboxed, security-scoped-bookmark pattern assumed in Section 2
- `com.apple.security.network.client: true` — the app can make outbound connections (see below)

**What it actually bundles** (confirmed: file inventory, 179 MB unpacked)

- A 22 MB `ffmpeg` binary (`Contents/Resources/Tools/ffmpeg`) — audio/video conversion isn't pure `AVFoundation`; it shells out to ffmpeg for format coverage (`AVFoundation` alone doesn't cover FLAC, OGG, Opus, MKV, WMV)
- A full embedded JVM plus Apache POI, PDFBox, FontBox, and XMLBeans (`Contents/Resources/PowerPoint/`, both arm64 and x86\_64 builds, tens of MB of JARs) — Office-document conversion runs through a bundled Java toolchain, not a native framework
- Decided to match this breadth: Watermelon will bundle `ffmpeg` and an embedded JVM too (see the updated C1/C7), accepting the larger binary size and bigger dependency-scanning surface as a deliberate trade-off rather than a shortcut

**Business model and network use** (confirmed: strings in the main executable; *not* dynamically verified — these are linked SDK/endpoint strings, not captured traffic)

- RevenueCat endpoints (`api.revenuecat.com`, `api-paywalls.revenuecat.com`, etc.) plus `Bundle.appStoreReceiptURL` — Tangerine is a paid/subscription app, not free or open-source
- Symbol names for four analytics SDKs — Firebase, Amplitude, Mixpanel, and PostHog — so the "nothing uploaded" claim in Section 2 is best read as "your files aren't uploaded," not "zero network activity": usage telemetry does appear to leave the Mac
- This sharpens Watermelon's own Monitor-stage decision (Section 3, M6): shipping literally zero telemetry — not even the four SDKs the reference app includes — is a real, citable point of differentiation for your report, not an assumption

*Method note: the bundle facts, entitlements, and business-model findings above are static string/metadata analysis (nothing executed). The drag-detection architecture below is confirmed via a headless Ghidra decompile of `Contents/MacOS/Tangerine` — solid for class names, protocol conformances, and linked APIs recovered from the Mach-O symbol table and ObjC selector metadata, but the binary strips its own Swift function names, so exact line-by-line logic (the precise modifier-key branch) wasn't recoverable without much deeper, slower analysis.*

## Drag-Detection Architecture (confirmed via headless Ghidra decompile)

Decompiling `Contents/MacOS/Tangerine` (filtered on functions whose name contains "drag") recovered four of the app's own classes by name — Swift strips its own function symbols on release builds, but class names and ObjC-bridged method selectors survive:

- `DragGestureMonitor` — a dedicated class for detecting the trigger gesture
- `ConversionOverlayView` — an `NSView` that implements the full `NSDraggingDestination` protocol (`draggingEntered:`, `draggingUpdated:`, `draggingExited:`, `prepareForDragOperation:`, `performDragOperation:`, `concludeDragOperation:`)
- `FileToolOptionsPanel` and `FileToolOptionsWindowController` — almost certainly the floating wheel itself and its window controller

Two concrete, citable findings:

- The binary links `CGEventSourceFlagsState`, `CGEventSourceButtonState`, and `CGEventSourceKeyState` — low-level polling APIs that read the *current* modifier-key/mouse/keyboard state on demand. This is a lighter-weight alternative to `NSEvent.addGlobalMonitorForEvents`: it doesn't require the Accessibility/Input Monitoring permission prompt, which lines up with the onboarding screenshots only asking for Home Folder access, never Accessibility.
- `ConversionOverlayView`'s `prepareForDragOperation:` only returns true when both `sourceURLs` and a `highlightedTarget` are set — confirming the drop is only accepted while a wheel segment is actively highlighted. `concludeDragOperation:` calls back through a stored closure property (`_onDragStateChanged`), almost certainly the bridge from this AppKit drag-handling view into the SwiftUI-based wheel UI (the binary also links Combine's `@Published`/`ObservableObject`, consistent with a SwiftUI front end reacting to that callback).

**Recommendation for Watermelon (updates S1/Section 4):** replicate this pattern rather than `NSEvent.addGlobalMonitorForEvents` — an `NSDraggingDestination`-conforming overlay view (AppKit) for the actual drag session, with `CGEventSource` polling to read which modifier key is held, bridged into SwiftUI via a closure or Combine publisher. This is both more idiomatic (the sanctioned AppKit drag-and-drop protocol, not an event-tap workaround) and avoids an extra permission prompt in your own onboarding flow.

*Caveat: this confirms the architecture, not the exact logic. `DragGestureMonitor`'s own methods are pure Swift and fully stripped, so the precise modifier-key-to-wheel branching code itself wasn't recoverable from this pass.*

Also noticed in the same decompile (tangential, not the main mechanism): `FloatingFileDragSourceView`, `FloatingWindowDragSourceView`, and `FloatingRubberBandSelectionView` — separate classes implementing drag-*source* behavior, almost certainly backing the reference app's "Float" action in the Actions wheel.
