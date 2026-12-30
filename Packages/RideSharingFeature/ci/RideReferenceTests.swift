import XCTest

#if targetEnvironment(simulator)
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
        XCTAssertTrue(visible("Where to?").exists)
        let destination = visible("Union Square", prefix: true)
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: destination)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 20), .completed, "Union Square was not hittable")
    }

    private func capture(_ name: String) {
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(data: screenshot.pngRepresentation, uniformTypeIdentifier: "public.png")
        attachment.name = name + ".png"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func choosePool() {
        visible("Union Square", prefix: true).tap()
        visible("Pool", prefix: true).tap()
        XCTAssertTrue(visible(confirm).isHittable)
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
        XCTAssertTrue(visible("Finding your driver…").exists)
        capture("03-matching")
        let enroute = visible("On leg 2 of 2")
        // The two enroute references show different points on the same 11s ride.
        for (progress, name) in [(0.32, "04-enroute-compact"), (0.75, "05-enroute-expanded")] {
            Thread.sleep(until: start.addingTimeInterval(progress * 11))
            capture(name)
            XCTAssertTrue(enroute.exists)
        }

        let pay = visible("Pay $9.50")
        XCTAssertTrue(visible("Apple Pay").exists)
        capture("06-payment")
        pay.tap()
        XCTAssertTrue(visible("Thanks for riding").exists)
        capture("07-receipt")

        visible("Done").tap()
        choosePool()
        visible(confirm).tap()
        XCTAssertTrue(visible("On leg 2 of 2").exists)
        visible("Emergency SOS").tap()
        let alert = visible("Emergency Alert")
        capture("08-sos-confirmation")
        // Touch the dimmed Cancel Ride location. Only the alert controls should respond.
        app.coordinate(withNormalizedOffset: CGVector(dx: 296.0 / 402, dy: 799.0 / 874)).tap()
        XCTAssertTrue(alert.exists)
        visible("Cancel").tap()
        XCTAssertFalse(alert.exists)
        XCTAssertFalse(app.staticTexts["Where to?"].exists)
    }
}
#endif
