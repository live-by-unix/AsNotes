import Foundation
import Vision
import UIKit

/// Performs on-device OCR over rendered page images using the Vision framework.
/// Runs off the main thread; results are cached on the Page model by callers.
final class HandwritingOCRService {
    private let queue = DispatchQueue(label: "com.livebyunix.AsNotes.ocr", qos: .utility)

    /// Recognize text in a rendered page image. Completion is delivered on a
    /// background queue — callers must hop to the main actor to persist.
    func recognizeText(in image: UIImage, completion: @escaping (String) -> Void) {
        queue.async {
            guard let cgImage = image.cgImage else {
                completion("")
                return
            }
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["en-US"]
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
                let text = (request.results ?? [])
                    .compactMap { $0.topCandidates(1).first?.string }
                    .joined(separator: "\n")
                completion(text)
            } catch {
                completion("")
            }
        }
    }
}
