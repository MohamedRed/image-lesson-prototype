import XCTest

#if targetEnvironment(simulator)
import UIKit

final class RideReferenceTests: XCTestCase {
    private let app = XCUIApplication()
    private let confirm = "Confirm Pickup · $9.50"

    private func visible(_ text: String, prefix: Bool = false) -> XCUIElement {
        let predicate = NSPredicate(format: prefix ? "label BEGINSWITH %@" : "label == %@", text)
        let element = app.descendants(matching: .any).matching(predicate).firstMatch
        XCTAssertTrue(element.waitForExistence(timeout: 20), "Missing \(text)")
        return element
    }

    private func waitForDestination() {
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 30), "Rider app did not reach the foreground")
        _ = visible("Where to?")
    }

    private var unionSquare: XCUIElement {
        app.buttons.matching(NSPredicate(format: "label == %@", "Union Square")).firstMatch
    }

    private func capture(_ name: String, screenshot: XCUIScreenshot = XCUIScreen.main.screenshot()) {
        let attachment = XCTAttachment(data: screenshot.pngRepresentation, uniformTypeIdentifier: "public.png")
        attachment.name = name + ".png"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private enum PinPosition {
        case compact, expanded

        var sample: CGRect {
            switch self {
            case .compact: return CGRect(x: 137, y: 396, width: 26, height: 35)
            case .expanded: return CGRect(x: 164, y: 205, width: 86, height: 45)
            }
        }

        func matches(_ r: UInt8, _ g: UInt8, _ b: UInt8) -> Bool {
            switch self {
            case .compact: return r < 140 && g > 155 && b > 140 && Int(g) - Int(r) > 70
            case .expanded: return min(r, g, b) > 160
            }
        }
    }

    private func pinDistance(_ screenshot: XCUIScreenshot, at position: PinPosition) -> (passed: Bool, error: CGFloat)? {
        guard let screen = screenshot.image.cgImage else { return nil }
        let scale = CGAffineTransform(scaleX: CGFloat(screen.width) / 402, y: CGFloat(screen.height) / 874)
        let area = position.sample.applying(scale).integral
        guard let sample = screen.cropping(to: area),
              let context = CGContext(
                data: nil, width: sample.width, height: sample.height, bitsPerComponent: 8,
                bytesPerRow: sample.width * 4, space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
              ), let data = context.data else { return nil }
        context.draw(sample, in: CGRect(origin: .zero, size: area.size))
        let rgb = data.assumingMemoryBound(to: UInt8.self)
        var left = sample.width
        var right = 0
        var firstRow = sample.height
        var lastRow = 0
        for i in stride(from: 0, to: context.bytesPerRow * sample.height, by: 4) {
            guard position.matches(rgb[i], rgb[i + 1], rgb[i + 2]) else { continue }
            let x = (i % context.bytesPerRow) / 4
            let row = i / context.bytesPerRow
            firstRow = min(firstRow, row)
            lastRow = max(lastRow, row + 1)
            left = min(left, x)
            right = max(right, x + 1)
        }
        let width = CGFloat(right - left) / scale.a
        let visibleHeight = CGFloat(lastRow - firstRow) / scale.d
        switch position {
        case .compact:
            // The transfer label covers the top of the car. Follow the aqua tip
            // as it moves up, just inside the reference's white border at y=420.
            guard width >= 16 else { return nil }
            let bottom = position.sample.minY + visibleHeight
            return (bottom <= 416, abs(bottom - 416))
        case .expanded:
            // This crop includes the white rim and ends above the moving caption.
            guard (34...42).contains(width) else { return nil }
            let centerX = (area.minX + CGFloat(left + right) / 2) / scale.a
            let top = position.sample.maxY - visibleHeight
            return (centerX >= 205, max(abs(centerX - 205), abs(top - 226)))
        }
    }

    private func nearestFrame(_ position: PinPosition, start: Date) -> XCUIScreenshot? {
        var preceding: (frame: XCUIScreenshot, distance: CGFloat)?
        Thread.sleep(until: start.addingTimeInterval((position == .compact ? 0.28 : 0.66) * 11))
        let deadline = start.addingTimeInterval(position == .compact ? 6 : 11)
        repeat {
            let nextSample = Date().addingTimeInterval(0.02)
            let frame = XCUIScreen.main.screenshot()
            if let sample = pinDistance(frame, at: position) {
                if sample.passed {
                    if let preceding, preceding.distance < sample.error { return preceding.frame }
                    return frame
                }
                preceding = (frame, sample.error)
            }
            Thread.sleep(until: nextSample)
        } while Date() < deadline
        XCTFail("The moving car did not reach the \(position) ride waypoint")
        return nil
    }

    private func choosePool() {
        let destination = unionSquare
        XCTAssertTrue(destination.waitForExistence(timeout: 20), "Missing Union Square button")
        XCTAssertTrue(destination.isHittable, "Union Square button is not hittable")
        let screen = app.frame
        let target = CGPoint(x: screen.minX + screen.width * 150 / 402, y: screen.minY + screen.height * 726 / 874)
        XCTAssertTrue(destination.frame.contains(target), "Union Square row missed its reference position")
        destination.tap()
        visible("Pool", prefix: true).tap()
        XCTAssertTrue(visible(confirm).isHittable, "Pool confirmation is not hittable")
    }

    func testOfflinePool() {
        continueAfterFailure = false
        app.launch()
        waitForDestination()
        capture("01-destination")
        choosePool()
        capture("02-options-pool")

        visible(confirm).tap()
        // Anchor to the matching delay. Accessibility queries can return well into the ride.
        let start = Date().addingTimeInterval(2.6)
        // visible already asserts existence. A second query can outlast matching.
        _ = visible("Finding your driver…")
        capture("03-matching")
        _ = visible("On leg 2 of 2")
        // Defer both PNG encodes until the two original frames are in hand.
        guard let compact = nearestFrame(.compact, start: start),
              let expanded = nearestFrame(.expanded, start: start) else { return }
        capture("04-enroute-compact", screenshot: compact)
        capture("05-enroute-expanded", screenshot: expanded)

        let pay = visible("Pay $9.50")
        _ = visible("Apple Pay")
        capture("06-payment")
        pay.tap()
        _ = visible("Thanks for riding")
        capture("07-receipt")

        visible("Done").tap()
        choosePool()
        visible(confirm).tap()
        _ = visible("On leg 2 of 2")
        visible("Emergency SOS").tap()
        let alert = visible("Emergency Alert")
        capture("08-sos-confirmation")
        // Touch the dimmed Cancel Ride location. Only the alert controls should respond.
        app.coordinate(withNormalizedOffset: CGVector(dx: 296.0 / 402, dy: 799.0 / 874)).tap()
        XCTAssertTrue(alert.exists, "A tap outside the SOS alert dismissed it")
        visible("Cancel").tap()
        XCTAssertFalse(alert.exists)
        XCTAssertFalse(app.staticTexts["Where to?"].exists)
    }
}
#endif
