import SwiftUI
import PencilKit
import UIKit
import PDFKit

/// Registry so the toolbar can reach the active PKCanvasView's undo manager.
@MainActor
final class CanvasRegistry: ObservableObject {
    weak var activeCanvas: PKCanvasView?

    func undo() { activeCanvas?.undoManager?.undo() }
    func redo() { activeCanvas?.undoManager?.redo() }
    var canUndo: Bool { activeCanvas?.undoManager?.canUndo ?? false }
    var canRedo: Bool { activeCanvas?.undoManager?.canRedo ?? false }
}

/// A single notebook page: paper template (or PDF page) background,
/// PencilKit drawing surface, rich-text overlay, and image attachments.
struct CanvasPageView: View {
    let page: Page
    let notebook: Notebook
    @ObservedObject var viewModel: NotebookViewModel
    @Environment(\.modelContext) private var context
    @EnvironmentObject private var dependencies: AppDependencies
    @ObservedObject var canvasRegistry: CanvasRegistry

    @State private var textEditing = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                background(in: geo.size)

                CanvasRepresentable(
                    drawingData: page.drawingData,
                    tool: viewModel.currentTool,
                    style: viewModel.style(for: viewModel.currentTool),
                    isEnabled: viewModel.currentTool.isDrawingTool || viewModel.currentTool == .lasso,
                    onDrawingChange: { drawing in
                        viewModel.persistDrawing(drawing, to: page, context: context)
                    },
                    registry: canvasRegistry
                )
                .allowsHitTesting(viewModel.currentTool.isDrawingTool || viewModel.currentTool == .lasso)

                textOverlay(in: geo.size)

                imagesOverlay(in: geo.size)
            }
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: Radii.md))
        .shadow(color: .black.opacity(0.08), radius: 8, y: 3)
        .padding(.horizontal, Spacing.lg)
        .padding(.vertical, Spacing.md)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Page \(page.index + 1)")
    }

    @ViewBuilder
    private func background(in size: CGSize) -> some View {
        if let pdfName = page.pdfFileName,
           let pdfData = try? dependencies.fileStorage.data(forFile: pdfName, in: notebook.id),
           let doc = PDFDocument(data: pdfData),
           page.pdfPageIndex < doc.pageCount,
           let pdfPage = doc.page(at: page.pdfPageIndex) {
            let image = PDFRenderer.image(for: pdfPage)
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.white)
        } else {
            PaperTemplateBackground(template: PaperTemplate.template(id: page.templateID), size: size)
        }
    }

    @ViewBuilder
    private func textOverlay(in size: CGSize) -> some View {
        if let data = page.richTextData,
           let attributed = try? NSAttributedString(data: data, options: [.documentType: NSAttributedString.DocumentType.rtf], documentAttributes: nil),
           attributed.length > 0 || textEditing {
            RichTextOverlay(
                attributedText: Binding(
                    get: { attributed },
                    set: { newValue in
                        viewModel.persistRichText(newValue, to: page, context: context)
                    }
                ),
                isEditable: textEditing && viewModel.currentTool == .text,
                onBeginEditing: { textEditing = true },
                onEndEditing: { textEditing = false }
            )
            .padding(.horizontal, 48)
            .padding(.top, 48)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .allowsHitTesting(viewModel.currentTool == .text || textEditing)
        }
    }

    @ViewBuilder
    private func imagesOverlay(in size: CGSize) -> some View {
        if !page.imageFileNames.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Spacing.sm) {
                    ForEach(page.imageFileNames, id: \.self) { name in
                        if let data = try? dependencies.fileStorage.data(forFile: name, in: notebook.id),
                           let image = UIImage(data: data) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFit()
                                .frame(height: 90)
                                .clipShape(RoundedRectangle(cornerRadius: Radii.sm))
                        }
                    }
                }
                .padding(Spacing.sm)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .allowsHitTesting(false)
        }
    }
}

/// Live paper template rendered via CoreGraphics.
struct PaperTemplateBackground: UIViewRepresentable {
    let template: PaperTemplate
    let size: CGSize

    func makeUIView(context: Context) -> PaperBackgroundView {
        let view = PaperBackgroundView()
        view.template = template
        return view
    }

    func updateUIView(_ uiView: PaperBackgroundView, context: Context) {
        uiView.template = template
        uiView.setNeedsDisplay()
    }
}

final class PaperBackgroundView: UIView {
    var template: PaperTemplate = .blank {
        didSet { setNeedsDisplay() }
    }

    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        PaperRenderer.draw(template: template, in: bounds, context: context)
    }
}
