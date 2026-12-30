import AppKit
import RideSharingFeature
import SwiftUI

@main
struct RideSharingFeatureSnapshot {
    @MainActor
    static func main() throws {
        guard #available(macOS 13.0, *) else {
            throw SnapshotError.unsupportedPlatform
        }

        let outputDirectory = outputURL()
        try FileManager.default.createDirectory(
            at: outputDirectory,
            withIntermediateDirectories: true
        )

        for snapshot in SnapshotState.all {
            try render(snapshot, into: outputDirectory)
        }

        print("Liive Ride iOS snapshots written to \(outputDirectory.path)")
    }

    private static func outputURL() -> URL {
        if CommandLine.arguments.count > 1 {
            return URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
        }

        return URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
            .appendingPathComponent("liive-ride-ios-snapshots", isDirectory: true)
    }

    @available(macOS 13.0, *)
    @MainActor
    private static func render(_ snapshot: SnapshotState, into directory: URL) throws {
        let previousAppearance = NSApplication.shared.appearance
        NSApplication.shared.appearance = snapshot.appearance
        defer { NSApplication.shared.appearance = previousAppearance }

        let view = RideSharingView(
            service: MockRideSharingService(),
            preferredColorScheme: snapshot.colorScheme,
            initialState: snapshot.state
        )
        .environment(\.colorScheme, snapshot.colorScheme)
        .frame(width: SnapshotMetrics.width, height: SnapshotMetrics.height)

        let renderer = ImageRenderer(content: view)
        renderer.proposedSize = ProposedViewSize(
            width: SnapshotMetrics.width,
            height: SnapshotMetrics.height
        )
        renderer.scale = SnapshotMetrics.scale

        var rendered: NSImage?
        snapshot.appearance?.performAsCurrentDrawingAppearance {
            rendered = renderer.nsImage
        }
        guard let image = rendered else {
            throw SnapshotError.renderFailed(snapshot.filename)
        }

        let destination = directory.appendingPathComponent(snapshot.filename)
        try writePNG(image, to: destination, checkGeometry: snapshot.colorScheme == .dark)
        print("captured \(destination.path)")
    }

    private static func writePNG(_ image: NSImage, to url: URL, checkGeometry: Bool) throws {
        guard
            let tiffData = image.tiffRepresentation,
            let bitmap = NSBitmapImageRep(data: tiffData),
            let pngData = bitmap.representation(using: .png, properties: [:])
        else {
            throw SnapshotError.pngEncodingFailed(url.lastPathComponent)
        }

        try pngData.write(to: url)
        if checkGeometry {
            print(SnapshotGeometry.measure(bitmap, filename: url.lastPathComponent))
        }
    }
}

private enum SnapshotMetrics {
    static let width = 402.0
    static let height = 874.0
    static let scale = 2.0
}

private struct SnapshotState {
    let filename: String
    let colorScheme: ColorScheme
    let state: RideUIState

    init(_ filename: String, _ colorScheme: ColorScheme, _ state: RideUIState) {
        self.filename = filename
        self.colorScheme = colorScheme
        self.state = state
    }

    var appearance: NSAppearance? {
        switch colorScheme {
        case .dark:
            return NSAppearance(named: .darkAqua)
        case .light:
            return NSAppearance(named: .aqua)
        @unknown default:
            return NSAppearance(named: .darkAqua)
        }
    }

    static let all: [SnapshotState] = RidePreviewStates.flow.flatMap { screen in
        [
            SnapshotState("\(screen.name)-dark.png", .dark, screen.state),
            SnapshotState("\(screen.name)-light.png", .light, screen.state)
        ]
    }
}

private enum SnapshotError: Error, CustomStringConvertible {
    case unsupportedPlatform
    case renderFailed(String)
    case pngEncodingFailed(String)

    var description: String {
        switch self {
        case .unsupportedPlatform:
            return "RideSharingFeatureSnapshot requires macOS 13 or newer."
        case .renderFailed(let name):
            return "SwiftUI rendering returned no image for \(name)."
        case .pngEncodingFailed(let name):
            return "Could not encode \(name) as PNG."
        }
    }
}
