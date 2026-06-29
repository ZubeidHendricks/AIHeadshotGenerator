import UIKit
import Vision
import CoreImage
import CoreImage.CIFilterBuiltins

/// A studio background preset (gradient) for the generated headshot.
struct HeadshotStyle: Identifiable, Hashable {
    let id: String
    let name: String
    let top: UIColor
    let bottom: UIColor
    /// Free tier gets the first style; the rest are premium.
    let isPremium: Bool

    static let all: [HeadshotStyle] = [
        .init(id: "slate", name: "Slate", top: UIColor(white: 0.32, alpha: 1), bottom: UIColor(white: 0.12, alpha: 1), isPremium: false),
        .init(id: "azure", name: "Azure", top: UIColor(red: 0.20, green: 0.42, blue: 0.78, alpha: 1), bottom: UIColor(red: 0.06, green: 0.15, blue: 0.36, alpha: 1), isPremium: true),
        .init(id: "linen", name: "Linen", top: UIColor(red: 0.96, green: 0.94, blue: 0.90, alpha: 1), bottom: UIColor(red: 0.82, green: 0.78, blue: 0.72, alpha: 1), isPremium: true),
        .init(id: "forest", name: "Forest", top: UIColor(red: 0.18, green: 0.40, blue: 0.32, alpha: 1), bottom: UIColor(red: 0.05, green: 0.16, blue: 0.12, alpha: 1), isPremium: true),
    ]
}

enum HeadshotError: Error { case noPerson, badImage, notConfigured }

/// The seam every "AI" app shares: a service protocol with an on-device
/// implementation that works today, and a remote implementation you drop a real
/// generative model behind later — without touching the UI.
protocol HeadshotGenerating {
    func generate(from image: UIImage, style: HeadshotStyle) async throws -> UIImage
}

/// Fully on-device: segments the person out, composites them onto a studio
/// gradient, and applies a portrait-friendly enhancement. No network, no API cost.
struct OnDeviceHeadshotService: HeadshotGenerating {
    private let context = CIContext()

    func generate(from image: UIImage, style: HeadshotStyle) async throws -> UIImage {
        try await Task.detached(priority: .userInitiated) {
            try Self.render(image: image, style: style, context: context)
        }.value
    }

    private static func render(image: UIImage, style: HeadshotStyle, context: CIContext) throws -> UIImage {
        guard let cg = image.normalizedUp().cgImage else { throw HeadshotError.badImage }
        let input = CIImage(cgImage: cg)
        let extent = input.extent

        // 1. Person segmentation mask.
        let request = VNGeneratePersonSegmentationRequest()
        request.qualityLevel = .accurate
        request.outputPixelFormat = kCVPixelFormatType_OneComponent8
        // Person segmentation requires the Neural Engine (unavailable on Simulator).
        try? VNImageRequestHandler(cgImage: cg, options: [:]).perform([request])
        guard let mask = request.results?.first?.pixelBuffer else { throw HeadshotError.noPerson }
        var maskImage = CIImage(cvPixelBuffer: mask)
        maskImage = maskImage.transformed(by: CGAffineTransform(
            scaleX: extent.width / maskImage.extent.width,
            y: extent.height / maskImage.extent.height))

        // 2. Studio gradient background.
        let gradient = CIFilter.smoothLinearGradient()
        gradient.point0 = CGPoint(x: extent.midX, y: extent.maxY)
        gradient.point1 = CGPoint(x: extent.midX, y: extent.minY)
        gradient.color0 = CIColor(color: style.top)
        gradient.color1 = CIColor(color: style.bottom)
        let background = (gradient.outputImage ?? CIImage(color: CIColor(color: style.bottom)))
            .cropped(to: extent)

        // 3. Portrait enhancement on the subject.
        let controls = CIFilter.colorControls()
        controls.inputImage = input
        controls.saturation = 1.06
        controls.contrast = 1.05
        let enhanced = controls.outputImage ?? input

        // 4. Composite subject over background through the mask.
        let blend = CIFilter.blendWithMask()
        blend.inputImage = enhanced
        blend.backgroundImage = background
        blend.maskImage = maskImage
        guard let output = blend.outputImage,
              let result = context.createCGImage(output, from: extent) else {
            throw HeadshotError.badImage
        }
        return UIImage(cgImage: result)
    }
}

/// Drop-in remote variant. Wire FAL/Replicate/your endpoint here and switch the
/// app over by changing one line in ContentView — the UI never changes.
struct RemoteHeadshotService: HeadshotGenerating {
    let apiKey: String
    func generate(from image: UIImage, style: HeadshotStyle) async throws -> UIImage {
        // TODO: POST the image + style prompt to your generative endpoint.
        throw HeadshotError.notConfigured
    }
}

extension UIImage {
    /// Redraw with orientation baked in so Vision/Core Image see upright pixels.
    func normalizedUp() -> UIImage {
        if imageOrientation == .up { return self }
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = scale
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: size))
        }
    }
}
