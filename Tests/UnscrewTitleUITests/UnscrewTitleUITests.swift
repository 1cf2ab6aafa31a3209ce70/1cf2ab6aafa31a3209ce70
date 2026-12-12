import XCTest

final class UnscrewTitleUITests: XCTestCase {
    private let allowance: TimeInterval = 30

    @MainActor
    private func begin(_ arguments: [String] = []) -> XCUIApplication {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["--ui-test-fixture", UUID().uuidString] + arguments
        app.launch()
        tap(app, "shell.start")
        wait(app, "shell.play")
        return app
    }

    @MainActor
    func testCompleteThenRestoreAndUncover() throws {
        let app = begin()
        let first = app.buttons["panel.screw.0.11"]
        XCTAssertTrue(first.label.contains("Bar panel"))
        XCTAssertGreaterThanOrEqual(first.frame.width, 44)
        XCTAssertGreaterThanOrEqual(first.frame.height, 44)
        capture("opening")
        try app.performAccessibilityAudit(for: [.hitRegion, .sufficientElementDescription, .textClipped])
        tap(app, "panel.screw.0.11")
        tap(app, "shell.pause")
        wait(app, "shell.paused")
        tap(app, "shell.resume")
        wait(app, "shell.play")
        XCTAssertFalse(first.exists)
        tap(app, "panel.screw.0.13")
        wait(app, "shell.result.success")
        XCTAssertTrue(app.staticTexts["save.status"].wait(for: \.label, toEqual: "Local data saved", timeout: allowance))
        app.terminate()
        app.launch()
        wait(app, "save.progress")
        tap(app, "shell.start")
        wait(app, "shell.play")
        XCTAssertFalse(app.buttons["panel.screw.0.13"].exists)
        let layout = app.otherElements["panel.layout"]
        XCTAssertTrue((layout.value as? String)?.contains("Bar panel, 2 screws left, 1 covered") == true)
        capture("overlap")
        tap(app, "panel.screw.1.8")
        tap(app, "panel.screw.1.18")
        XCTAssertTrue(app.buttons["panel.screw.0.13"].waitForExistence(timeout: allowance))
        tap(app, "panel.undo")
        XCTAssertFalse(app.buttons["panel.screw.0.13"].exists)
    }

    @MainActor
    func testBlockedRackUndoAndFailure() {
        let app = begin()
        tap(app, "panel.screw.0.11")
        tap(app, "panel.screw.0.13")
        wait(app, "shell.result.success")
        tap(app, "shell.result.retry")
        wait(app, "shell.play")
        tap(app, "panel.screw.0.10")
        tap(app, "panel.screw.1.8")
        wait(app, "panel.blocked")
        XCTAssertFalse(app.buttons["panel.screw.1.18"].isEnabled)
        capture("rack-full")
        tap(app, "shell.fail")
        let keep = app.alerts.buttons["Keep playing"]
        XCTAssertTrue(keep.waitForExistence(timeout: allowance))
        capture("end-confirmation")
        keep.tap()
        wait(app, "panel.blocked")
        tap(app, "panel.undo")
        XCTAssertFalse(app.staticTexts["panel.blocked"].exists)
        XCTAssertTrue(app.staticTexts["panel.tip"].label.contains("Undo the bar screw"))
        tap(app, "panel.screw.1.8")
        wait(app, "panel.blocked")
        tap(app, "shell.fail")
        let end = app.alerts.buttons["End board"]
        XCTAssertTrue(end.waitForExistence(timeout: allowance))
        end.tap()
        wait(app, "shell.result.failure")
        XCTAssertEqual(app.staticTexts["save.progress"].label, "Completed levels: 1")
    }

    @MainActor
    func testPauseAndEndDecisionAtLargestTextSize() {
        let app = begin(["--shell-large-text"])
        tap(app, "panel.screw.0.13")
        tap(app, "shell.pause")
        wait(app, "shell.paused")
        tap(app, "shell.resume")
        wait(app, "shell.play")
        XCTAssertFalse(app.buttons["panel.screw.0.13"].exists)
        tap(app, "shell.fail")
        let alert = app.alerts["End this board?"]
        XCTAssertTrue(alert.waitForExistence(timeout: allowance))
        XCTAssertTrue(alert.buttons["Keep playing"].isHittable)
        capture("end-confirmation-AX5")
        alert.buttons["End board"].tap()
        wait(app, "shell.result.failure")
        XCTAssertFalse(app.staticTexts["save.progress"].exists)
    }

    @MainActor
    func testLargestTextAndReducedMotion() throws {
        let app = begin(["--shell-large-text", "--shell-reduced-motion"])
        capture("opening-AX5")
        try app.performAccessibilityAudit(for: [.hitRegion, .sufficientElementDescription, .textClipped])
        tap(app, "panel.screw.0.13")
        tap(app, "panel.undo")
        tap(app, "panel.screw.0.13")
        tap(app, "panel.screw.0.11")
        wait(app, "shell.result.success")
    }

    @MainActor
    private func capture(_ name: String) {
        let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screenshot.name = name
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    @MainActor
    private func wait(_ app: XCUIApplication, _ id: String) {
        XCTAssertTrue(app.staticTexts[id].waitForExistence(timeout: allowance), "Missing text \(id)")
    }

    @MainActor
    private func tap(_ app: XCUIApplication, _ id: String) {
        let button = app.buttons[id]
        XCTAssertTrue(button.waitForExistence(timeout: allowance), "Missing control \(id)")
        let scroll = app.scrollViews["shell.scroll"]
        for _ in 0..<10 where !button.isHittable {
            if button.frame.midY < scroll.frame.midY { scroll.swipeDown() } else { scroll.swipeUp() }
        }
        XCTAssertTrue(button.isHittable, "Unreachable control \(id)")
        button.press(forDuration: 0.15)
    }
}
