import SwiftUI

/// Horizontal strip of page thumbnails for quick navigation.
struct PageStripView: View {
    let pages: [Page]
    @Binding var currentIndex: Int
    var onAddPage: () -> Void
    var onDuplicate: (Page) -> Void
    var onDelete: (Page) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.sm) {
                ForEach(Array(pages.enumerated()), id: \.element.id) { index, page in
                    pageThumb(page: page, index: index)
                        .contextMenu {
                            Button { onDuplicate(page) } label: { Label("Duplicate", systemImage: "doc.on.doc") }
                            Button(role: .destructive) { onDelete(page) } label: { Label("Delete", systemImage: "trash") }
                        }
                }
                Button(action: onAddPage) {
                    Image(systemName: "plus")
                        .font(.title3)
                        .frame(width: 72, height: 96)
                        .background(Color.AsNotes.paper)
                        .clipShape(RoundedRectangle(cornerRadius: Radii.sm))
                        .overlay(
                            RoundedRectangle(cornerRadius: Radii.sm)
                                .strokeBorder(Color.secondary.opacity(0.3), style: StrokeStyle(lineWidth: 1, dash: [4]))
                        )
                }
                .accessibilityLabel("Add page")
            }
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.sm)
        }
    }

    private func pageThumb(page: Page, index: Int) -> some View {
        let isCurrent = index == currentIndex
        return Button {
            currentIndex = index
        } label: {
            ZStack(alignment: .bottomTrailing) {
                RoundedRectangle(cornerRadius: Radii.sm)
                    .fill(Color.white)
                    .frame(width: 72, height: 96)
                    .overlay(
                        RoundedRectangle(cornerRadius: Radii.sm)
                            .strokeBorder(isCurrent ? Color.AsNotes.accent : Color.secondary.opacity(0.25),
                                          lineWidth: isCurrent ? 2.5 : 1)
                    )
                    .overlay {
                        VStack {
                            Spacer()
                            Text("\(index + 1)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .padding(2)
                        }
                    }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Page \(index + 1)")
    }
}
