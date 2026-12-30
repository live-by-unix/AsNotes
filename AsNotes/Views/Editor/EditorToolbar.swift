import SwiftUI

/// Bottom toolbar with drawing tools, undo/redo, and tool settings.
struct EditorToolbar: View {
    @ObservedObject var viewModel: NotebookViewModel
    @ObservedObject var canvasRegistry: CanvasRegistry
    @Binding var showToolSettings: Bool
    @Binding var showTemplatePicker: Bool
    @Binding var showExportSheet: Bool
    @Binding var showRecordingControls: Bool

    var body: some View {
        VStack(spacing: 0) {
            Divider()
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Spacing.xs) {
                    toolButton(.pen)
                    toolButton(.pencil)
                    toolButton(.highlighter)
                    toolButton(.fountainPen)
                    toolButton(.eraser)
                    toolButton(.lasso)
                    toolButton(.text)
                    toolButton(.shapes)
                    toolButton(.image)

                    Divider().frame(height: 28).padding(.horizontal, Spacing.xs)

                    Button { canvasRegistry.undo() } label: {
                        Image(systemName: "arrow.uturn.backward")
                    }
                    .disabled(!canvasRegistry.canUndo)
                    .accessibilityLabel("Undo")

                    Button { canvasRegistry.redo() } label: {
                        Image(systemName: "arrow.uturn.forward")
                    }
                    .disabled(!canvasRegistry.canRedo)
                    .accessibilityLabel("Redo")

                    Divider().frame(height: 28).padding(.horizontal, Spacing.xs)

                    Button { showToolSettings.toggle() } label: {
                        Image(systemName: "slider.horizontal.3")
                    }
                    .accessibilityLabel("Tool settings")

                    Button { showTemplatePicker.toggle() } label: {
                        Image(systemName: "doc.text")
                    }
                    .accessibilityLabel("Paper template")

                    Button { showExportSheet.toggle() } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel("Export")
                }
                .padding(.horizontal, Spacing.sm)
                .padding(.vertical, Spacing.sm)
            }
        }
        .background(.regularMaterial)
    }

    private func toolButton(_ tool: DrawingTool) -> some View {
        let isSelected = viewModel.currentTool == tool
        return Button {
            viewModel.currentTool = tool
            if tool == .image { /* handled by editor via binding */ }
        } label: {
            Image(systemName: tool.systemImage)
                .font(.system(size: 19, weight: .medium))
                .frame(width: 44, height: 44)
                .background(
                    RoundedRectangle(cornerRadius: Radii.sm)
                        .fill(isSelected ? Color.AsNotes.accentSoft : Color.clear)
                )
                .foregroundStyle(isSelected ? Color.AsNotes.accent : Color.primary)
        }
        .accessibilityLabel(tool.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
