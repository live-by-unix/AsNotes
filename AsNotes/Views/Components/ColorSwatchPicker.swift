import SwiftUI

/// Grid of preset + recent ink colors.
struct ColorSwatchPicker: View {
    @Binding var selection: String
    var recent: [String] = []

    private let presets: [String] = [
        "#1C1C1E", "#8E8E93", "#5B8DEF", "#30B0C7",
        "#6BCB77", "#FFD60A", "#FF9F0A", "#FF453A",
        "#FF375F", "#BF5AF2", "#AC8E68", "#FFFFFF",
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            if !recent.isEmpty {
                Text("Recent")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                swatchRow(recent)
            }
            Text("Colors")
                .font(.caption)
                .foregroundStyle(.secondary)
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(32), spacing: 6), count: 6), spacing: 6) {
                ForEach(presets, id: \.self) { hex in
                    swatch(hex)
                }
            }
        }
        .padding(Spacing.md)
    }

    private func swatchRow(_ colors: [String]) -> some View {
        HStack(spacing: 6) {
            ForEach(colors, id: \.self) { hex in swatch(hex) }
        }
    }

    private func swatch(_ hex: String) -> some View {
        let isSelected = selection.lowercased() == hex.lowercased()
        return Button {
            selection = hex
        } label: {
            Circle()
                .fill(Color(hex: hex))
                .frame(width: 28, height: 28)
                .overlay(
                    Circle().strokeBorder(isSelected ? Color.AsNotes.accent : Color.secondary.opacity(0.3),
                                          lineWidth: isSelected ? 3 : 1)
                )
                .overlay {
                    if hex.lowercased() == "#ffffff" {
                        Circle().strokeBorder(Color.secondary.opacity(0.4), lineWidth: 1)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Color \(hex)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
