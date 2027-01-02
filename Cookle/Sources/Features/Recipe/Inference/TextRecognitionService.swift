#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif
import Vision

/// Text recognition utility using Vision.
public enum TextRecognitionService {
    #if os(iOS)
    /// Recognizes text lines from a `UIImage`.
    /// - Parameter image: Source image.
    /// - Returns: Joined text lines separated by newlines.
    nonisolated public static func recognize(in image: UIImage) throws -> String {
        guard let cgImage = image.cgImage else {
            return ""
        }
        return try recognize(in: cgImage)
    }
    #elseif os(macOS)
    /// Recognizes text lines from a native Mac image.
    nonisolated public static func recognize(in image: NSImage) throws -> String {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return ""
        }
        return try recognize(in: cgImage)
    }
    #endif

    nonisolated private static func recognize(in cgImage: CGImage) throws -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        // Without this, recognition reads only its default English, which
        // turns a Japanese recipe into a few stray digits.
        request.automaticallyDetectsLanguage = true
        let handler = VNImageRequestHandler(cgImage: cgImage)
        try handler.perform([request])
        let texts = request.results?.compactMap { $0.topCandidates(1).first?.string }
        return texts?.joined(separator: "\n") ?? ""
    }
}
