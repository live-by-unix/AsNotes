import SwiftUI
import UIKit

/// Rich-text overlay for a page. Renders NSAttributedString via UITextView.
/// Editing is enabled only when the Text tool is active.
struct RichTextOverlay: UIViewRepresentable {
    @Binding var attributedText: NSAttributedString
    var isEditable: Bool
    var onBeginEditing: () -> Void
    var onEndEditing: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> UITextView {
        let textView = UITextView()
        textView.isEditable = isEditable
        textView.isScrollEnabled = false
        textView.backgroundColor = .clear
        textView.textContainerInset = .zero
        textView.textContainer.lineFragmentPadding = 0
        textView.font = UIFont.preferredFont(forTextStyle: .body)
        textView.adjustsFontForContentSizeCategory = true
        textView.delegate = context.coordinator
        textView.attributedText = attributedText
        return textView
    }

    func updateUIView(_ textView: UITextView, context: Context) {
        textView.isEditable = isEditable
        if textView.attributedText != attributedText && !textView.isFirstResponder {
            textView.attributedText = attributedText
        }
    }

    @MainActor
    final class Coordinator: NSObject, UITextViewDelegate {
        var parent: RichTextOverlay

        init(parent: RichTextOverlay) {
            self.parent = parent
        }

        func textViewDidBeginEditing(_ textView: UITextView) {
            parent.onBeginEditing()
        }

        func textViewDidEndEditing(_ textView: UITextView) {
            parent.onEndEditing()
            parent.attributedText = textView.attributedText ?? NSAttributedString()
        }

        func textViewDidChange(_ textView: UITextView) {
            parent.attributedText = textView.attributedText ?? NSAttributedString()
        }
    }
}
