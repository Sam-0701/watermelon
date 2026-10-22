import SwiftUI

// MARK: - SettingsView

/// App settings/preferences window.
struct SettingsView: View {
    @AppStorage("launchAtLogin") private var launchAtLogin = false
    @AppStorage("showInDock") private var showInDock = false
    @AppStorage("hapticFeedback") private var hapticFeedback = true
    @AppStorage("soundFeedback") private var soundFeedback = true
    @AppStorage("defaultOutputSameFolder") private var outputToSameFolder = true
    @AppStorage("imageQuality") private var imageQuality: Double = 0.9

    var body: some View {
        TabView {
            generalTab
                .tabItem {
                    Label("General", systemImage: "gear")
                }

            conversionTab
                .tabItem {
                    Label("Conversion", systemImage: "arrow.triangle.2.circlepath")
                }

            aboutTab
                .tabItem {
                    Label("About", systemImage: "info.circle")
                }
        }
        .frame(width: 450, height: 300)
    }

    // MARK: – General Tab

    private var generalTab: some View {
        Form {
            Section("Startup") {
                Toggle("Launch at login", isOn: $launchAtLogin)
            }

            Section("Feedback") {
                Toggle("Haptic feedback on segment hover", isOn: $hapticFeedback)
                Toggle("Sound feedback on segment hover", isOn: $soundFeedback)
            }

            Section("Output") {
                Toggle("Save output to same folder as input", isOn: $outputToSameFolder)
            }
        }
        .formStyle(.grouped)
        .padding()
    }

    // MARK: – Conversion Tab

    private var conversionTab: some View {
        Form {
            Section("Image Quality") {
                VStack(alignment: .leading) {
                    Text("JPEG/HEIC quality: \(Int(imageQuality * 100))%")
                    Slider(value: $imageQuality, in: 0.1...1.0, step: 0.05)
                }
            }

            Section("Info") {
                Label("All processing happens on your Mac.\nNothing is uploaded anywhere.", systemImage: "lock.shield.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding()
    }

    // MARK: – About Tab

    private var aboutTab: some View {
        VStack(spacing: 16) {
            Image(systemName: "circle.hexagongrid.fill")
                .font(.system(size: 48))
                .foregroundStyle(.red.gradient)

            Text("Watermelon")
                .font(.title)
                .fontWeight(.bold)

            Text("Open-source macOS file utility")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text("v0.1.0")
                .font(.caption)
                .foregroundStyle(.tertiary)

            Divider()

            VStack(spacing: 4) {
                Text("🍉 No telemetry • No analytics • No network")
                    .font(.caption)
                Text("MIT License • github.com/Sam-0701/watermelon")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding()
    }
}

#Preview {
    SettingsView()
}
