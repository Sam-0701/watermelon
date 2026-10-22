import SwiftUI

// MARK: - WelcomeWindowController

/// Manages the onboarding/welcome window that requests folder access.
///
/// Matches Tangerine's pattern: a single onboarding screen that requests
/// Home Folder access via a macOS permission dialog using security-scoped
/// bookmarks (M5).
final class WelcomeWindowController: NSWindowController {

    static let shared: WelcomeWindowController = {
        let welcomeView = WelcomeView()
        let hostingController = NSHostingController(rootView: welcomeView)

        let window = NSWindow(contentViewController: hostingController)
        window.title = "Welcome to Watermelon"
        window.setContentSize(NSSize(width: 520, height: 480))
        window.styleMask = [.titled, .closable, .fullSizeContentView]
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.center()

        let controller = WelcomeWindowController(window: window)
        return controller
    }()
}

// MARK: - WelcomeView

struct WelcomeView: View {
    @State private var hasGrantedAccess = false
    @State private var showingFolderPicker = false

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            // Watermelon icon
            Image(systemName: "circle.hexagongrid.fill")
                .font(.system(size: 72))
                .foregroundStyle(.red.gradient)
                .shadow(color: .red.opacity(0.3), radius: 20)

            Text("Welcome to Watermelon")
                .font(.largeTitle)
                .fontWeight(.bold)

            Text("Convert, compress, and manipulate files\nright from your menu bar. All on-device.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Spacer()

            // Folder access request (M5)
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    Image(systemName: "folder.badge.plus")
                        .font(.title2)
                        .foregroundStyle(.blue)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Folder Access")
                            .font(.headline)
                        Text("Grant access to your files so Watermelon can process them.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if hasGrantedAccess {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                            .font(.title2)
                    }
                }
                .padding()
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))

                Button(action: requestFolderAccess) {
                    Text(hasGrantedAccess ? "Access Granted ✓" : "Grant Folder Access")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(hasGrantedAccess ? .green : .red)
                .controlSize(.large)
                .disabled(hasGrantedAccess)
            }
            .padding(.horizontal)

            Spacer()

            // Privacy note (M6)
            Label {
                Text("Everything stays on your Mac. No files are uploaded. No telemetry.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } icon: {
                Image(systemName: "lock.shield.fill")
                    .foregroundStyle(.green)
            }
            .padding(.bottom)
        }
        .padding(32)
        .frame(width: 520, height: 480)
    }

    private func requestFolderAccess() {
        let openPanel = NSOpenPanel()
        openPanel.message = "Select your home folder to grant Watermelon access to your files."
        openPanel.prompt = "Grant Access"
        openPanel.canChooseFiles = false
        openPanel.canChooseDirectories = true
        openPanel.allowsMultipleSelection = false
        openPanel.directoryURL = FileManager.default.homeDirectoryForCurrentUser

        if openPanel.runModal() == .OK, let url = openPanel.url {
            let manager = FolderAccessManager()
            manager.saveBookmark(for: url)
            hasGrantedAccess = true
        }
    }
}
