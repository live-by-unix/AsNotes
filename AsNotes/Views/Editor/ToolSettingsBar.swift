import SwiftUI

/// Popover with ink color, stroke width, and recent colors for the active tool.
struct ToolSettingsBar: View {
    @ObservedObject var viewModel: NotebookViewModel
    @Binding var isPresented: Bool

    private var style: ToolStyle { viewModel.style(for: viewModel.currentTool) }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            HStack {
                Text(viewModel.currentTool.title)
                    .font(.headline)
                Spacer()
                Button("Done") { isPresented = false }
            }

            if viewModel.currentTool.isDrawingTool && viewModel.currentTool != .eraser && viewModel.currentTool != .lasso {
                ColorSwatchPicker(
                    selection: Binding(
                        get: { style.inkColorHex },
                        set: { hex in
                            viewModel.setColor(hex, for: viewModel.currentTool)
                        }
                    ),
                    recent: AppSettings.recentColors
                )

                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text("Stroke width")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Slider(
                        value: Binding(
                            get: { Double(style.width) },
                            set: { viewModel.setWidth(CGFloat($0), for: viewModel.currentTool) }
                        ),
                        in: 1...20
                    )
                    .accessibilityLabel("Stroke width")
                }
            } else {
                Text("This tool has no adjustable settings.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(Spacing.lg)
        .frame(width: 320)
        .presentationCompactAdaptation(.popover)
    }
}
