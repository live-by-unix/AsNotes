import SwiftUI

/// Common spacing scale.
enum Spacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
}

/// Corner radii.
enum Radii {
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 24
}

extension Color {
    enum AsNotes {
        static let accent = Color(red: 0.357, green: 0.557, blue: 0.937)   // #5B8DEF
        static let accentSoft = Color(red: 0.357, green: 0.557, blue: 0.937).opacity(0.15)
        static let ink = Color.primary
        static let paper = Color(UIColor.secondarySystemBackground)
        static let danger = Color(red: 0.93, green: 0.27, blue: 0.27)
    }

    init(hex: String) {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        hexSanitized = hexSanitized.replacingOccurrences(of: "#", with: "")
        var rgb: UInt64 = 0
        Scanner(string: hexSanitized).scanHexInt64(&rgb)
        self.init(
            red: Double((rgb >> 16) & 0xFF) / 255.0,
            green: Double((rgb >> 8) & 0xFF) / 255.0,
            blue: Double(rgb & 0xFF) / 255.0
        )
    }

    var hexString: String {
        guard let components = UIColor(self).cgColor.components, components.count >= 3 else { return "#000000" }
        let r = Int(components[0] * 255)
        let g = Int(components[1] * 255)
        let b = Int(components[2] * 255)
        return String(format: "#%02X%02X%02X", r, g, b)
    }
}

/// Notebook cover palette.
enum CoverPalette {
    static let colors: [String] = [
        "#5B8DEF", "#F2A65A", "#6BCB77", "#E57373",
        "#BA68C8", "#4DB6AC", "#FFB74D", "#90A4AE",
        "#7986CB", "#A1887F", "#F06292", "#9575CD",
    ]
}

/// Time formatting helpers.
enum Formatters {
    static let dateTime: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f
    }()

    static func relative(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }

    static func duration(_ seconds: Double) -> String {
        let s = Int(seconds)
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}
