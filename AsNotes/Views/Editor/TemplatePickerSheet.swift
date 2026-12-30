import SwiftUI

/// Sheet for choosing a paper template for the current page.
struct TemplatePickerSheet: View {
    var onSelect: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var selectedID = AppSettings.defaultTemplateID

    private let columns = [GridItem(.adaptive(minimum: 140), spacing: Spacing.md)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: Spacing.md) {
                    ForEach(PaperTemplate.all) { template in
                        Button {
                            selectedID = template.id
                            AppSettings.defaultTemplateID = template.id
                            onSelect(template.id)
                            dismiss()
                        } label: {
                            VStack(spacing: Spacing.xs) {
                                PaperTemplateBackground(
                                    template: template,
                                    size: CGSize(width: 120, height: 160)
                                )
                                .frame(width: 120, height: 160)
                                .clipShape(RoundedRectangle(cornerRadius: Radii.sm))
                                .overlay(
                                    RoundedRectangle(cornerRadius: Radii.sm)
                                        .strokeBorder(
                                            selectedID == template.id ? Color.AsNotes.accent : Color.secondary.opacity(0.2),
                                            lineWidth: selectedID == template.id ? 2.5 : 1
                                        )
                                )
                                Text(template.name)
                                    .font(.caption)
                                    .foregroundStyle(.primary)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(template.name) template")
                    }
                }
                .padding(Spacing.lg)
            }
            .navigationTitle("Paper Template")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
