import AppKit

/// Report sheet position independently of platform icons and text rasterization.
enum SnapshotGeometry {
    // First broad band of sheet (or SOS dialog) surface in the reference JPGs,
    // excluding the outer device frame and normalized to the 402 × 874 viewport.
    private static let referenceTop = [
        "01-destination": 438,
        "02-options-pool": 210,
        "03-matching": 576,
        "04-enroute-compact": 433,
        "05-enroute-expanded": 433,
        "06-payment": 336,
        "07-receipt": 582,
        "08-sos-confirmation": 307
    ]

    static func measure(_ image: NSBitmapImageRep, filename: String) -> String {
        let name = filename.replacingOccurrences(of: "-dark.png", with: "")
        guard let target = referenceTop[name] else { return "Geometry \(name) has no reference" }
        let sample = image.colorAt(x: image.pixelsWide / 4, y: image.pixelsHigh * 97 / 100)
            .flatMap { $0.usingColorSpace(.sRGB) }
        let color = sample.map { pixel in
            [pixel.redComponent, pixel.greenComponent, pixel.blueComponent, pixel.alphaComponent]
                .map { Int(($0 * 255).rounded()) }
        } ?? []
        let columns = Array(stride(from: 0, to: image.pixelsWide, by: 8))
        let threshold = columns.count * 57 / 100
        let scale = Double(image.pixelsHigh) / 874
        let requiredRows = Int(ceil(4 * scale))
        var consecutive = 0
        for y in 0..<image.pixelsHigh {
            var matches = 0
            for x in columns {
                guard let pixel = image.colorAt(x: x, y: y)?.usingColorSpace(.sRGB) else { continue }
                // TIDE sheet (12,30,42) and dialog (14,30,42) differ from map ink.
                if abs(pixel.redComponent * 255 - 12) <= 5,
                   abs(pixel.greenComponent * 255 - 30) <= 4,
                   abs(pixel.blueComponent * 255 - 42) <= 4 {
                    matches += 1
                }
            }
            consecutive = matches > threshold ? consecutive + 1 : 0
            if consecutive == requiredRows {
                let top = Int((Double(y + 1 - consecutive) / scale).rounded())
                return "Geometry \(name) top=\(top)pt reference=\(target)pt delta=\(top - target)pt bottomRGBA=\(color)"
            }
        }
        return "Geometry \(name) surface undetected, bottomRGBA=\(color) size=\(image.pixelsWide)x\(image.pixelsHigh)"
    }
}
