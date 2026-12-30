import Foundation

/// Lightweight, UserDefaults-backed application settings.
enum AppearanceMode: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
}

enum SyncSettings {
    private static let defaults = UserDefaults.standard

    static var iCloudSyncEnabled: Bool {
        get { defaults.bool(forKey: "settings.iCloudSyncEnabled") }
        set { defaults.set(newValue, forKey: "settings.iCloudSyncEnabled") }
    }
}

enum AppSettings {
    private static let d = UserDefaults.standard

    // Appearance
    static var appearance: AppearanceMode {
        get { AppearanceMode(rawValue: d.string(forKey: "settings.appearance") ?? "") ?? .system }
        set { d.set(newValue.rawValue, forKey: "settings.appearance") }
    }

    // Defaults for new pages / tools
    static var defaultTemplateID: String {
        get { d.string(forKey: "settings.defaultTemplate") ?? PaperTemplate.blank.id }
        set { d.set(newValue, forKey: "settings.defaultTemplate") }
    }
    static var defaultInkColorHex: String {
        get { d.string(forKey: "settings.defaultInkColor") ?? "#1C1C1E" }
        set { d.set(newValue, forKey: "settings.defaultInkColor") }
    }
    static var defaultStrokeWidth: Double {
        get { d.object(forKey: "settings.defaultStrokeWidth") as? Double ?? 3.0 }
        set { d.set(newValue, forKey: "settings.defaultStrokeWidth") }
    }
    static var defaultToolRaw: String {
        get { d.string(forKey: "settings.defaultTool") ?? DrawingTool.pen.rawValue }
        set { d.set(newValue, forKey: "settings.defaultTool") }
    }

    // Autosave
    static var autosaveEnabled: Bool {
        get { d.object(forKey: "settings.autosaveEnabled") as? Bool ?? true }
        set { d.set(newValue, forKey: "settings.autosaveEnabled") }
    }
    static var autosaveInterval: Double {
        get { d.object(forKey: "settings.autosaveInterval") as? Double ?? 2.0 }
        set { d.set(newValue, forKey: "settings.autosaveInterval") }
    }

    // Toolbar
    static var compactToolbar: Bool {
        get { d.bool(forKey: "settings.compactToolbar") }
        set { d.set(newValue, forKey: "settings.compactToolbar") }
    }

    // Export
    static var exportScale: Double {
        get { d.object(forKey: "settings.exportScale") as? Double ?? 2.0 }
        set { d.set(newValue, forKey: "settings.exportScale") }
    }

    // Recent colors (hex strings, most recent first, max 8)
    static var recentColors: [String] {
        get { d.stringArray(forKey: "settings.recentColors") ?? [] }
        set { d.set(Array(newValue.prefix(8)), forKey: "settings.recentColors") }
    }
    static func recordRecentColor(_ hex: String) {
        var colors = recentColors.filter { $0 != hex }
        colors.insert(hex, at: 0)
        recentColors = colors
    }

    // Search history
    static var recentSearches: [String] {
        get { d.stringArray(forKey: "settings.recentSearches") ?? [] }
        set { d.set(Array(newValue.prefix(10)), forKey: "settings.recentSearches") }
    }
    static func recordSearch(_ query: String) {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        var searches = recentSearches.filter { $0 != query }
        searches.insert(query, at: 0)
        recentSearches = searches
    }

    static func reset() {
        let keys = [
            "settings.appearance", "settings.defaultTemplate", "settings.defaultInkColor",
            "settings.defaultStrokeWidth", "settings.defaultTool", "settings.autosaveEnabled",
            "settings.autosaveInterval", "settings.compactToolbar", "settings.exportScale",
            "settings.recentColors", "settings.recentSearches",
        ]
        keys.forEach { d.removeObject(forKey: $0) }
    }
}
