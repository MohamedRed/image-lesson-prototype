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
        // Sample inside the sheet's bottom inset or the left padding of the centered dialog.
        // This keeps the comparison local to the rendered bitmap's color profile.
        let dialog = name == "08-sos-confirmation"
        let x = dialog ? image.pixelsWide / 5 : image.pixelsWide / 4
        let y = dialog ? image.pixelsHigh / 2 : image.pixelsHigh * 97 / 100
        guard let surface = image.colorAt(x: x, y: y)?.usingColorSpace(.sRGB) else {
            return "Geometry \(name) missing surface sample"
        }
        let tolerance = CGFloat(3) / 255
        let columns = Array(stride(from: 0, to: image.pixelsWide, by: 8))
        let threshold = columns.count * 57 / 100
        let scale = Double(image.pixelsHigh) / 874
        let requiredRows = Int(ceil(4 * scale))
        var consecutive = 0
        for y in 0..<image.pixelsHigh {
            var matches = 0
            for x in columns {
                guard let pixel = image.colorAt(x: x, y: y)?.usingColorSpace(.sRGB) else { continue }
                if abs(pixel.redComponent - surface.redComponent) <= tolerance,
                   abs(pixel.greenComponent - surface.greenComponent) <= tolerance,
                   abs(pixel.blueComponent - surface.blueComponent) <= tolerance {
                    matches += 1
                }
            }
            consecutive = matches > threshold ? consecutive + 1 : 0
            if consecutive == requiredRows {
                let top = Int((Double(y + 1 - consecutive) / scale).rounded())
                guard top > 0 else { return "Geometry \(name) ambiguous full-height surface" }
                return "Geometry \(name) top=\(top)pt reference=\(target)pt delta=\(top - target)pt"
            }
        }
        return "Geometry \(name) surface undetected, size=\(image.pixelsWide)x\(image.pixelsHigh)"
    }
}
