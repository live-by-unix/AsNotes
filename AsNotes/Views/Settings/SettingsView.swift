import SwiftUI
import SwiftData

/// Application settings.
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var dependencies: AppDependencies
    @AppStorage("settings.appearance") private var appearanceRaw = AppearanceMode.system.rawValue
    @AppStorage("settings.defaultTemplate") private var defaultTemplate = PaperTemplate.blank.id
    @AppStorage("settings.defaultInkColor") private var defaultInkColor = "#1C1C1E"
    @AppStorage("settings.defaultStrokeWidth") private var defaultStrokeWidth = 3.0
    @AppStorage("settings.defaultTool") private var defaultTool = DrawingTool.pen.rawValue
    @AppStorage("settings.autosaveEnabled") private var autosaveEnabled = true
    @AppStorage("settings.autosaveInterval") private var autosaveInterval = 2.0
    @AppStorage("settings.compactToolbar") private var compactToolbar = false
    @AppStorage("settings.exportScale") private var exportScale = 2.0
    @AppStorage("settings.iCloudSyncEnabled") private var iCloudSyncEnabled = false

    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Appearance") {
                    Picker("Theme", selection: $appearanceRaw) {
                        ForEach(AppearanceMode.allCases) { mode in
                            Text(mode.displayName).tag(mode.rawValue)
                        }
                    }
                }

                Section("Writing Defaults") {
                    Picker("Default Tool", selection: $defaultTool) {
                        ForEach(DrawingTool.allCases.filter { $0.isDrawingTool || $0 == .text }) { tool in
                            Text(tool.title).tag(tool.rawValue)
                        }
                    }
                    ColorSwatchPicker(selection: $defaultInkColor)
                    VStack(alignment: .leading) {
                        Text("Default stroke width: \(Int(defaultStrokeWidth))pt")
                        Slider(value: $defaultStrokeWidth, in: 1...20)
                    }
                    Picker("Default Paper", selection: $defaultTemplate) {
                        ForEach(PaperTemplate.all) { template in
                            Text(template.name).tag(template.id)
                        }
                    }
                }

                Section("Autosave") {
                    Toggle("Autosave", isOn: $autosaveEnabled)
                    if autosaveEnabled {
                        VStack(alignment: .leading) {
                            Text("Save interval: \(Int(autosaveInterval))s")
                            Slider(value: $autosaveInterval, in: 1...10, step: 1)
                        }
                    }
                }

                Section("iCloud Sync") {
                    Toggle("Sync with iCloud", isOn: $iCloudSyncEnabled)
                    LabeledContent("Status", value: dependencies.syncManager.status.displayText)
                    Text("Requires an Apple Developer iCloud container. See docs/ICLOUD.md.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .onChange(of: iCloudSyncEnabled) { _, newValue in
                    dependencies.syncManager.syncEnabled = newValue
                }

                Section("Storage") {
                    LabeledContent("Attachments", value: ByteCountFormatter.string(fromByteCount: dependencies.fileStorage.storageUsage(), countStyle: .file))
                }

                Section("Export") {
                    VStack(alignment: .leading) {
                        Text("Export resolution: \(Int(exportScale))×")
                        Slider(value: $exportScale, in: 1...4, step: 1)
                    }
                }

                Section("About") {
                    LabeledContent("Version", value: "0.1.0")
                    LabeledContent("License", value: "BSD-3-Clause")
                    Link("Privacy Policy", destination: URL(string: "https://live-by-unix.github.io/AsNotes/privacy")!)
                    Button("Reset Settings", role: .destructive) { confirmReset = true }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog("Reset all settings?", isPresented: $confirmReset) {
                Button("Reset", role: .destructive) { AppSettings.reset() }
                Button("Cancel", role: .cancel) {}
            }
        }
    }
}
