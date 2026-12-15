import UIKit
import XCTest

final class UnscrewTitleUITests: XCTestCase {
    private let allowance: TimeInterval = 30
    private let failureAdvice = "Finish one panel first."

    @MainActor
    private func launch(_ arguments: [String]) -> XCUIApplication {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["--ui-test-fixture", UUID().uuidString] + arguments
        app.launch()
        return app
    }

    @MainActor
    private func begin(_ arguments: [String] = []) -> XCUIApplication {
        let app = launch(arguments)
        tap(app, "shell.start")
        wait(app, "shell.play")
        return app
    }

    @MainActor
    func testMenuSettingsAtLargestTextSize() throws {
        let app = launch(["--shell-large-text"])
        assertMenuVisible(app, snapshot: "menu-fresh-AX5")
        app.buttons["shell.settings"].press(forDuration: 0.15)
        let form = app.collectionViews["settings.form"]
        XCTAssertTrue(form.waitForExistence(timeout: allowance))
        capture("settings-largest-text")
        let viewport = form.frame.intersection(app.windows.firstMatch.frame)
        let barBottom = app.navigationBars.firstMatch.frame.maxY
        for id in ["settings.sound", "settings.music", "settings.haptics"] {
            let toggle = form.switches[id]
            XCTAssertTrue(toggle.isEnabled && toggle.isHittable, id)
            let frame = toggle.frame
            XCTAssertGreaterThanOrEqual(frame.minY, barBottom, id)
            XCTAssertTrue(!frame.isEmpty && viewport.contains(frame), "\(id) \(frame) outside \(viewport)")
        }
        if UIDevice.current.userInterfaceIdiom == .pad {
            // The old iPad sheet stopped halfway through the first row below Feedback.
            let language = form.cells.containing(NSPredicate(
                format: "label == 'English' OR value == 'English' OR label == 'Language, English'"
            )).firstMatch
            XCTAssertTrue(language.exists)
            let frame = language.frame
            XCTAssertTrue(!frame.isEmpty && viewport.contains(frame), "Language \(frame) outside \(viewport)")
        }
        try app.performAccessibilityAudit(for: .textClipped)
        let materials = form.buttons["settings.materials"]
        revealSetting(materials, in: form, app: app)
        materials.press(forDuration: 0.15)
        let materialsForm = app.collectionViews["settings.materials-form"]
        XCTAssertTrue(materialsForm.waitForExistence(timeout: allowance))
        for material in Self.materialPickerNames {
            let choice = materialsForm.buttons["settings.material.\(material)"]
            revealSetting(choice, in: materialsForm, app: app)
            XCTAssertEqual(choice.label, material)
            XCTAssertEqual(choice.isSelected, material == "FutureMechanics")
        }
        capture("materials-largest-text")
        let legacySettings = usesIOS18SettingsAuditTracking
        if legacySettings {
            _ = visibleMaterialHeights(app, in: materialsForm)
        }
        var recordedUnassignedClipping = false
        try app.performAccessibilityAudit(for: .textClipped) { issue in
            guard legacySettings, issue.element == nil, !recordedUnassignedClipping else { return false }
            recordedUnassignedClipping = true
            let report = XCTAttachment(string: issue.detailedDescription)
            report.name = "materials-ios18-unassigned-clipping"
            report.lifetime = .keepAlways
            self.add(report)
            return true
        }
        app.navigationBars["Materials"].buttons.firstMatch.tap()
        let done = app.buttons["settings.done"]
        XCTAssertTrue(done.isHittable)
        done.tap()
        XCTAssertTrue(form.waitForNonExistence(timeout: allowance))
        wait(app, "shell.menu")
        XCTAssertTrue(app.buttons["shell.settings"].isHittable)
    }

    @MainActor
    func testBoardMaterialsPersistPerFixture() {
        let standard = "FutureMechanics"
        func openMaterials(_ app: XCUIApplication, expecting name: String) {
            let status = app.staticTexts["save.status"]
            XCTAssertTrue(status.wait(for: \.label, toEqual: "Local data saved", timeout: allowance))
            tap(app, "shell.settings")
            let form = app.collectionViews["settings.form"]
            XCTAssertTrue(form.waitForExistence(timeout: allowance))
            let link = form.buttons["settings.materials"]
            revealSetting(link, in: form, app: app)
            XCTAssertTrue(link.label.contains(name) || (link.value as? String) == name, name)
            link.press(forDuration: 0.15)
            let selected = app.buttons["settings.material.\(name)"]
            XCTAssertTrue(selected.waitForExistence(timeout: allowance) && selected.isSelected, name)
        }

        let app = begin()
        tap(app, "panel.screw.0.11")
        tap(app, "panel.screw.0.13")
        wait(app, "shell.result.success")
        tap(app, "shell.result.retry")
        wait(app, "shell.play")
        capture("board-default-continuity")
        let screw = app.buttons["panel.screw.1.18"]
        tap(app, "panel.screw.1.18")
        let rack = app.descendants(matching: .any)["panel.rack"]
        let rackValue = "1 of 2 holes filled. Plus"
        XCTAssertEqual(rack.value as? String, rackValue)
        capture("board-\(standard)")
        var current = standard
        for name in ["WoodCarpentry", "Twigs&Berries", "SteelMagnolia"] {
            tap(app, "shell.pause")
            wait(app, "shell.paused")
            openMaterials(app, expecting: current)
            let choice = app.buttons["settings.material.\(name)"]
            XCTAssertTrue(choice.isEnabled && choice.isHittable && !choice.isSelected, name)
            choice.press(forDuration: 0.15)
            XCTAssertTrue(choice.wait(for: \.isSelected, toEqual: true, timeout: allowance), name)
            XCTAssertFalse(app.buttons["settings.material.\(current)"].isSelected)
            capture("materials-\(name)")
            app.navigationBars["Materials"].buttons.firstMatch.tap()
            tap(app, "settings.done")
            tap(app, "shell.resume")
            wait(app, "shell.play")
            XCTAssertEqual(app.staticTexts["shell.play"].label, "Board 2 of 7")
            XCTAssertFalse(screw.exists)
            XCTAssertEqual(rack.value as? String, rackValue)
            capture("board-\(name)")
            current = name
        }

        XCTAssertTrue(app.staticTexts["save.status"].wait(for: \.label, toEqual: "Local data saved", timeout: allowance))
        app.terminate()
        app.launch()
        wait(app, "save.progress")
        XCTAssertEqual(app.staticTexts["save.progress"].label, "Completed levels: 1")
        openMaterials(app, expecting: current)
        app.terminate()
        let fresh = launch([])
        openMaterials(fresh, expecting: standard)
    }

    @MainActor
    func testWoodCarpentryBoardSevenRevealAndUndo() throws {
        let app = launch(["--ui-test-panel-last-board"])
        wait(app, "save.progress")
        XCTAssertEqual(app.staticTexts["save.progress"].label, "Completed levels: 6")
        XCTAssertTrue(app.buttons["shell.start"].wait(for: \.label, toEqual: "Play board 7", timeout: allowance))
        assertMenuVisible(app, snapshot: "home-board-seven")

        tap(app, "shell.settings")
        let settings = app.collectionViews["settings.form"]
        XCTAssertTrue(settings.waitForExistence(timeout: allowance))
        let materials = settings.buttons["settings.materials"]
        revealSetting(materials, in: settings, app: app)
        materials.press(forDuration: 0.15)

        let choices = app.collectionViews["settings.materials-form"]
        XCTAssertTrue(choices.waitForExistence(timeout: allowance))
        let wood = choices.buttons["settings.material.WoodCarpentry"]
        revealSetting(wood, in: choices, app: app)
        wood.press(forDuration: 0.15)
        XCTAssertTrue(wood.wait(for: \.isSelected, toEqual: true, timeout: allowance))
        app.navigationBars["Materials"].buttons.firstMatch.tap()
        tap(app, "settings.done")
        XCTAssertTrue(settings.waitForNonExistence(timeout: allowance))

        tap(app, "shell.start")
        wait(app, "shell.play")
        XCTAssertEqual(app.staticTexts["shell.play"].label, "Board 7 of 7")
        let layout = app.otherElements["panel.layout"]
        let rack = app.descendants(matching: .any)["panel.rack"]
        let first = app.buttons["panel.screw.5.10"]
        let second = app.buttons["panel.screw.5.12"]
        let square = app.buttons["panel.screw.3.10"]
        let opening = try XCTUnwrap(layout.value as? String)
        let empty = try XCTUnwrap(rack.value as? String)
        let viewport = app.scrollViews["shell.scroll"].frame
            .intersection(app.windows.firstMatch.frame.insetBy(dx: 0, dy: 44))

        func assertReachable(_ screw: XCUIElement, line: UInt = #line) {
            XCTAssertTrue(screw.exists && screw.isEnabled && screw.isHittable, line: line)
            let frame = screw.frame
            XCTAssertTrue(!frame.isEmpty && viewport.contains(frame), "\(frame) outside \(viewport)", line: line)
            XCTAssertGreaterThanOrEqual(min(frame.width, frame.height), 44, line: line)
        }

        XCTAssertFalse(square.exists)
        XCTAssertTrue(empty.hasPrefix("0 of 3 holes filled."))
        assertReachable(first)
        capture("wood-board-seven-opening")
        first.press(forDuration: 0.15)
        XCTAssertFalse(first.exists)
        XCTAssertFalse(square.exists)
        XCTAssertEqual(rack.value as? String, "1 of 3 holes filled. Hexagon")

        // The Hexagon strip hinges off the Square at the same cell as the first screw.
        assertReachable(second)
        second.press(forDuration: 0.15)
        XCTAssertEqual(rack.value as? String, "2 of 3 holes filled. Hexagon, Hexagon")
        assertReachable(square)
        XCTAssertTrue(square.label.contains("Square panel"))
        XCTAssertEqual(square.value as? String, "3 screws left, 0 covered")
        assertUndoAvailable(app, beside: "panel.tip")
        capture("wood-board-seven-reveal")

        let undo = app.buttons["panel.undo"]
        undo.press(forDuration: 0.15)
        XCTAssertFalse(square.exists)
        XCTAssertTrue(second.waitForExistence(timeout: allowance))
        assertReachable(second)
        XCTAssertEqual(rack.value as? String, "1 of 3 holes filled. Hexagon")
        undo.press(forDuration: 0.15)
        XCTAssertEqual(layout.value as? String, opening)
        XCTAssertEqual(rack.value as? String, empty)
        XCTAssertFalse(undo.isEnabled)
        assertReachable(first)
        capture("wood-board-seven-restored")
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
        let last = app.buttons["panel.screw.0.13"]
        let boardWidth = app.otherElements["panel.layout"].frame.width
        XCTAssertEqual(last.frame.width, boardWidth / 5, accuracy: 1)
        XCTAssertGreaterThan(last.frame.midX, app.otherElements["panel.layout"].frame.midX)
        tap(app, "panel.screw.0.13")
        wait(app, "shell.result.success")
        XCTAssertTrue(app.staticTexts["save.status"].wait(for: \.label, toEqual: "Local data saved", timeout: allowance))
        app.terminate()
        app.launch()
        wait(app, "save.progress")
        tap(app, "shell.start")
        wait(app, "shell.play")
        let layout = app.otherElements["panel.layout"]
        let rack = app.descendants(matching: .any)["panel.rack"]
        let bar = app.buttons["panel.screw.0.13"]
        let bottomPlus = app.buttons["panel.screw.1.18"]
        let opening = try XCTUnwrap(layout.value as? String)
        XCTAssertTrue(opening.contains("Bar panel, 2 screws left, 1 covered"))
        XCTAssertFalse(bar.exists)
        let anchorY = bottomPlus.frame.midY
        capture("overlap")

        // The Plus hangs from its bottom anchor and uncovers the Bar before release.
        tap(app, "panel.screw.1.8")
        XCTAssertTrue(bar.waitForExistence(timeout: allowance))
        XCTAssertTrue(bottomPlus.exists)
        XCTAssertEqual(bottomPlus.frame.midY, anchorY, accuracy: 1)
        XCTAssertEqual(bar.value as? String, "2 screws left, 0 covered")
        XCTAssertEqual(rack.value as? String, "1 of 2 holes filled. Plus")
        capture("hinged-uncover")

        tap(app, "panel.undo")
        XCTAssertFalse(bar.exists)
        XCTAssertTrue(app.buttons["panel.screw.1.8"].waitForExistence(timeout: allowance))
        XCTAssertEqual(layout.value as? String, opening)
        XCTAssertTrue((rack.value as? String)?.hasPrefix("0 of 2 holes filled.") == true)
    }

    @MainActor
    func testBoardThreeRestsAgainstPlusAndUndoRestoresBothPoses() throws {
        let app = begin()
        for screws in [["panel.screw.0.11", "panel.screw.0.13"],
                       ["panel.screw.1.18", "panel.screw.1.8", "panel.screw.0.10", "panel.screw.0.13"]] {
            for screw in screws { tap(app, screw) }
            wait(app, "shell.result.success")
            tap(app, "shell.result.retry")
            wait(app, "shell.play")
        }
        XCTAssertEqual(app.staticTexts["shell.play"].label, "Board 3 of 7")

        let layout = app.otherElements["panel.layout"]
        let rack = app.descendants(matching: .any)["panel.rack"]
        let firstBar = app.buttons["panel.screw.0.5"]
        let barAnchor = app.buttons["panel.screw.0.8"]
        let plusAnchor = app.buttons["panel.screw.1.16"]
        let contact = "Bar panel is resting against another panel."
        let opening = try XCTUnwrap(layout.value as? String)
        let empty = try XCTUnwrap(rack.value as? String)
        XCTAssertFalse(opening.contains(contact))
        capture("board-three-before-contact")

        tap(app, "panel.screw.0.5")
        let resting = try XCTUnwrap(layout.value as? String)
        XCTAssertTrue(resting.hasSuffix(contact), resting)
        XCTAssertFalse(firstBar.exists)
        XCTAssertTrue(barAnchor.isEnabled && plusAnchor.isEnabled)
        XCTAssertEqual(rack.value as? String, "1 of 2 holes filled. Bar")
        // Accessibility describes the settled pose before the visual swing ends.
        Thread.sleep(forTimeInterval: 0.65)
        capture("board-three-contact")

        tap(app, "panel.undo")
        XCTAssertTrue(firstBar.waitForExistence(timeout: allowance))
        XCTAssertEqual(layout.value as? String, opening)
        XCTAssertEqual(rack.value as? String, empty)

        tap(app, "panel.screw.0.5")
        XCTAssertEqual(layout.value as? String, resting)
        tap(app, "panel.screw.0.8")
        let released = try XCTUnwrap(layout.value as? String)
        XCTAssertFalse(released.contains("Bar panel"))
        XCTAssertFalse(barAnchor.exists)
        XCTAssertEqual(rack.value as? String, empty)
        capture("board-three-bar-released")

        tap(app, "panel.undo")
        XCTAssertTrue(barAnchor.waitForExistence(timeout: allowance))
        XCTAssertFalse(firstBar.exists)
        XCTAssertEqual(layout.value as? String, resting)
        XCTAssertEqual(rack.value as? String, "1 of 2 holes filled. Bar")

        tap(app, "panel.screw.0.8")
        tap(app, "panel.screw.1.19")
        XCTAssertTrue(plusAnchor.isEnabled)
        XCTAssertEqual(rack.value as? String, "1 of 2 holes filled. Plus")
        tap(app, "panel.screw.1.16")
        wait(app, "shell.result.success")
        XCTAssertEqual(app.staticTexts["shell.result.success"].label, "Board cleared")
        XCTAssertTrue(app.staticTexts["save.status"].wait(for: \.label, toEqual: "Local data saved", timeout: allowance))
        XCTAssertEqual(app.staticTexts["save.progress"].label, "Completed levels: 3")
    }

    @MainActor
    func testRapidBoardThreeSwingBlocksAndUndoRestoresBothPoses() throws {
        let app = launch(["--ui-test-panel-rapid-swing"])
        wait(app, "save.progress")
        XCTAssertEqual(app.staticTexts["save.progress"].label, "Completed levels: 2")
        tap(app, "shell.start")
        wait(app, "shell.play")
        XCTAssertEqual(app.staticTexts["shell.play"].label, "Board 3 of 7")

        let layout = app.otherElements["panel.layout"]
        let rack = app.descendants(matching: .any)["panel.rack"]
        let bar = app.buttons["panel.screw.0.8"]
        let plus = app.buttons["panel.screw.1.16"]
        let blocked = app.staticTexts["panel.blocked"]
        let evidence = app.staticTexts["ui-test.panel-rapid-swing.evidence"]
        let opening = try XCTUnwrap(layout.value as? String)
        let empty = try XCTUnwrap(rack.value as? String)
        XCTAssertTrue(bar.exists && plus.exists)

        tap(app, "ui-test.panel-rapid-swing")
        XCTAssertTrue(plus.waitForNonExistence(timeout: allowance))
        XCTAssertTrue(blocked.waitForExistence(timeout: allowance))
        XCTAssertTrue(evidence.wait(for: \.label, toEqual: "Queued during swing", timeout: allowance))
        XCTAssertFalse(bar.exists)
        XCTAssertEqual(rack.value as? String, "2 of 2 holes filled. Bar, Plus")
        capture("board-three-rapid-swing-blocked")

        tap(app, "panel.undo")
        XCTAssertFalse(blocked.exists)
        XCTAssertFalse(bar.exists)
        XCTAssertTrue(plus.waitForExistence(timeout: allowance) && plus.isEnabled)
        XCTAssertEqual(rack.value as? String, "1 of 2 holes filled. Bar")
        let restored = try XCTUnwrap(layout.value as? String)
        XCTAssertTrue(restored.contains("Bar panel is resting against another panel."), restored)

        tap(app, "panel.undo")
        XCTAssertTrue(bar.waitForExistence(timeout: allowance) && plus.exists)
        XCTAssertEqual(layout.value as? String, opening)
        XCTAssertEqual(rack.value as? String, empty)
        XCTAssertFalse(app.buttons["panel.undo"].isEnabled)
    }

    @MainActor
    func testPendingBoardThreeSwingIsDiscardedOnPauseAndUndo() throws {
        let app = launch(["--ui-test-panel-rapid-swing", "--ui-test-panel-rapid-swing-interruptions"])
        wait(app, "save.progress")
        XCTAssertEqual(app.staticTexts["save.progress"].label, "Completed levels: 2")
        tap(app, "shell.start")
        wait(app, "shell.play")
        XCTAssertEqual(app.staticTexts["shell.play"].label, "Board 3 of 7")

        let layout = app.otherElements["panel.layout"]
        let rack = app.descendants(matching: .any)["panel.rack"]
        let bar = app.buttons["panel.screw.0.8"]
        let plus = app.buttons["panel.screw.1.16"]
        let blocked = app.staticTexts["panel.blocked"]
        let undo = app.buttons["panel.undo"]
        let evidence = app.staticTexts["ui-test.panel-rapid-swing.evidence"]
        let opening = try XCTUnwrap(layout.value as? String)
        let empty = try XCTUnwrap(rack.value as? String)

        func assertQueued(_ action: String, line: UInt = #line) {
            // The action value ensures the second arm cannot reuse the first arm's evidence.
            let predicate = NSPredicate(format: "exists == YES AND label == %@ AND value == %@",
                                        "Queued during swing", action)
            let observation = XCTNSPredicateExpectation(predicate: predicate, object: evidence)
            XCTAssertEqual(XCTWaiter.wait(for: [observation], timeout: allowance), .completed,
                           "Missing queued swing evidence for \(action)", line: line)
        }

        func assertOpening(line: UInt = #line) {
            XCTAssertTrue(bar.exists && plus.exists, line: line)
            XCTAssertEqual(layout.value as? String, opening, line: line)
            XCTAssertEqual(rack.value as? String, empty, line: line)
            XCTAssertFalse(blocked.exists || undo.isEnabled, line: line)
        }

        tap(app, "ui-test.panel-rapid-swing.pause")
        wait(app, "shell.paused")
        assertQueued("Pause")
        tap(app, "shell.resume")
        wait(app, "shell.play")
        XCTAssertFalse(bar.exists || blocked.exists)
        XCTAssertTrue(plus.exists && plus.isEnabled && plus.isHittable)
        // Observe past the end of the interrupted swing before delivering a real tap.
        XCTAssertFalse(plus.waitForNonExistence(timeout: 1), "Queued Plus played after Resume")
        XCTAssertEqual(rack.value as? String, "1 of 2 holes filled. Bar")
        capture("board-three-pending-resumed")

        plus.press(forDuration: 0.15)
        wait(app, "panel.blocked")
        XCTAssertFalse(plus.exists)
        XCTAssertEqual(rack.value as? String, "2 of 2 holes filled. Bar, Plus")
        tap(app, "panel.undo")
        XCTAssertTrue(plus.waitForExistence(timeout: allowance) && !bar.exists)
        XCTAssertEqual(rack.value as? String, "1 of 2 holes filled. Bar")
        tap(app, "panel.undo")
        XCTAssertTrue(bar.waitForExistence(timeout: allowance))
        assertOpening()

        tap(app, "ui-test.panel-rapid-swing.undo")
        assertQueued("Undo")
        XCTAssertFalse(plus.waitForNonExistence(timeout: 1), "Queued Plus played after Undo")
        assertOpening()
        capture("board-three-pending-undone")
    }

    @MainActor
    func testRapidBoardThreeUndoRestoresOpeningAfterCoupledReverse() throws {
        let app = launch(["--ui-test-panel-rapid-swing", "--ui-test-panel-rapid-undo"])
        wait(app, "save.progress")
        tap(app, "shell.start")
        wait(app, "shell.play")
        XCTAssertEqual(app.staticTexts["shell.play"].label, "Board 3 of 7")

        let layout = app.otherElements["panel.layout"]
        let rack = app.descendants(matching: .any)["panel.rack"]
        let bar = app.buttons["panel.screw.0.8"]
        let plus = app.buttons["panel.screw.1.16"]
        let opening = try XCTUnwrap(layout.value as? String)
        let empty = try XCTUnwrap(rack.value as? String)
        XCTAssertTrue(bar.exists && plus.exists)
        XCTAssertTrue(empty.hasPrefix("0 of 2 holes filled."))

        tap(app, "ui-test.panel-rapid-swing")
        wait(app, "panel.blocked")
        XCTAssertEqual(rack.value as? String, "2 of 2 holes filled. Bar, Plus")
        XCTAssertFalse(bar.exists || plus.exists)

        tap(app, "ui-test.panel-rapid-swing.double-undo")
        let evidence = app.staticTexts["ui-test.panel-rapid-swing.undo-evidence"]
        XCTAssertTrue(evidence.wait(for: \.label, toEqual: "Undo waiting during reverse", timeout: allowance))
        XCTAssertTrue(bar.waitForExistence(timeout: allowance))
        XCTAssertTrue(bar.isEnabled && plus.exists && plus.isEnabled)
        XCTAssertEqual(layout.value as? String, opening)
        XCTAssertEqual(rack.value as? String, empty)
        XCTAssertFalse(app.staticTexts["panel.blocked"].exists || app.buttons["panel.undo"].isEnabled)
        capture("board-three-double-undo-restored")
    }

    @MainActor
    func testRestoredBoardThreeScrewWaitsForReverseLanding() {
        assertRestoredBoardThreeScrew(reducedMotion: false)
    }

    @MainActor
    func testRestoredBoardThreeScrewIsReadyWithReduceMotion() {
        assertRestoredBoardThreeScrew(reducedMotion: true)
    }

    @MainActor
    private func assertRestoredBoardThreeScrew(reducedMotion: Bool) {
        var arguments = ["--ui-test-panel-rapid-swing", "--ui-test-panel-restore-screw"]
        if reducedMotion { arguments.append("--shell-reduced-motion") }
        let app = launch(arguments)
        wait(app, "save.progress")
        tap(app, "shell.start")
        wait(app, "shell.play")
        XCTAssertEqual(app.staticTexts["shell.play"].label, "Board 3 of 7")

        let layout = app.otherElements["panel.layout"]
        let rack = app.descendants(matching: .any)["panel.rack"]
        let plus = app.buttons["panel.screw.1.16"]
        let fullRack = "2 of 2 holes filled. Bar, Plus"
        func plusCenterInLayout() -> CGPoint {
            let frame = plus.frame
            let board = layout.frame
            return CGPoint(x: frame.midX - board.minX, y: frame.midY - board.minY)
        }
        XCTAssertTrue(plus.exists && plus.isEnabled)
        let openingCenter = plusCenterInLayout()

        tap(app, "panel.screw.0.8")
        tap(app, "panel.screw.1.16")
        wait(app, "panel.blocked")
        XCTAssertFalse(plus.exists)
        XCTAssertEqual(rack.value as? String, fullRack)

        tap(app, "ui-test.panel-restore-screw.undo")
        let evidence = app.staticTexts["ui-test.panel-restore-screw.evidence"]
        let expected = reducedMotion ? "Restored screw ready with Reduce Motion" : "Restored screw held during reverse"
        XCTAssertTrue(evidence.wait(for: \.label, toEqual: expected, timeout: allowance))
        XCTAssertTrue(plus.waitForExistence(timeout: allowance))
        XCTAssertTrue(plus.isEnabled && plus.isHittable)
        XCTAssertEqual(rack.value as? String, "1 of 2 holes filled. Bar")
        let restoredCenter = plusCenterInLayout()
        XCTAssertEqual(restoredCenter.x, openingCenter.x, accuracy: 1)
        XCTAssertEqual(restoredCenter.y, openingCenter.y, accuracy: 1)
        capture(reducedMotion ? "board-three-restored-screw-reduced-motion" : "board-three-restored-screw-normal-motion")

        plus.press(forDuration: 0.15)
        wait(app, "panel.blocked")
        XCTAssertFalse(plus.exists)
        XCTAssertEqual(rack.value as? String, fullRack)
    }

    @MainActor
    func testReduceMotionDuringBoardThreeUndoPlaysQueuedBarOnce() throws {
        let app = launch(["--ui-test-panel-rapid-swing", "--ui-test-panel-restore-screw", "--ui-test-panel-live-motion"])
        wait(app, "save.progress")
        XCTAssertEqual(app.staticTexts["save.progress"].label, "Completed levels: 2")
        tap(app, "shell.start")
        wait(app, "shell.play")
        XCTAssertEqual(app.staticTexts["shell.play"].label, "Board 3 of 7")

        let layout = app.otherElements["panel.layout"]
        let rack = app.descendants(matching: .any)["panel.rack"]
        let tip = app.staticTexts["panel.tip"]
        let bar = app.buttons["panel.screw.0.8"]
        let barAnchor = app.buttons["panel.screw.0.5"]
        let plus = app.buttons["panel.screw.1.16"]
        let blocked = app.staticTexts["panel.blocked"]
        let lastBarHint = "Take the last Bar screw."
        let barRack = "1 of 2 holes filled. Bar"
        let fullRack = "2 of 2 holes filled. Bar, Plus"
        let emptyRack = try XCTUnwrap(rack.value as? String)
        XCTAssertTrue(emptyRack.hasPrefix("0 of 2 holes filled."))

        func plusCenterInLayout() -> CGPoint {
            let frame = plus.frame
            let board = layout.frame
            return CGPoint(x: frame.midX - board.minX, y: frame.midY - board.minY)
        }

        XCTAssertTrue(plus.exists && plus.isEnabled)
        let openingCenter = plusCenterInLayout()
        tap(app, "panel.screw.0.8")
        XCTAssertTrue(tip.wait(for: \.label, toEqual: lastBarHint, timeout: allowance))
        XCTAssertEqual(rack.value as? String, barRack)
        tap(app, "panel.screw.1.16")
        wait(app, "panel.blocked")
        XCTAssertEqual(blocked.label, "Rack full. Undo, then finish Bar.")
        XCTAssertFalse(plus.exists)
        XCTAssertEqual(rack.value as? String, fullRack)

        tap(app, "ui-test.panel-restore-screw.undo")
        let evidence = app.staticTexts["ui-test.panel-restore-screw.evidence"]
        let predicate = NSPredicate(format: "exists == YES AND label == %@ AND value == %@",
                                    "Bar queued during reverse", "Reduce Motion on")
        let observation = XCTNSPredicateExpectation(predicate: predicate, object: evidence)
        XCTAssertEqual(XCTWaiter.wait(for: [observation], timeout: allowance), .completed)

        XCTAssertTrue(plus.waitForExistence(timeout: allowance))
        XCTAssertTrue(plus.isEnabled && plus.isHittable)
        XCTAssertFalse(bar.exists || barAnchor.exists || blocked.exists)
        XCTAssertEqual(rack.value as? String, emptyRack)
        XCTAssertEqual(tip.label, "Remove both Plus screws.")
        XCTAssertEqual(layout.value as? String, "Plus panel, 2 screws left, 0 covered.")
        XCTAssertEqual(plus.value as? String, "2 screws left, 0 covered")
        let restoredCenter = plusCenterInLayout()
        XCTAssertEqual(restoredCenter.x, openingCenter.x, accuracy: 1)
        XCTAssertEqual(restoredCenter.y, openingCenter.y, accuracy: 1)
        capture("board-three-live-reduce-motion")

        tap(app, "panel.undo")
        XCTAssertTrue(tip.wait(for: \.label, toEqual: lastBarHint, timeout: allowance))
        XCTAssertTrue(barAnchor.exists && barAnchor.isEnabled)
        XCTAssertTrue(plus.exists && plus.isEnabled && plus.isHittable)
        XCTAssertFalse(bar.exists || blocked.exists)
        XCTAssertEqual(rack.value as? String, barRack)
        capture("board-three-live-reduce-motion-undone")

        plus.press(forDuration: 0.15)
        wait(app, "panel.blocked")
        XCTAssertFalse(plus.exists)
        XCTAssertEqual(rack.value as? String, fullRack)

        // Reversing the order must reverse the recommendation.
        tap(app, "panel.undo")
        tap(app, "panel.undo")
        tap(app, "panel.screw.1.16")
        tap(app, "panel.screw.0.8")
        wait(app, "panel.blocked")
        XCTAssertEqual(blocked.label, "Rack full. Undo, then finish Plus.")
        tap(app, "panel.undo")
        XCTAssertTrue(tip.wait(for: \.label, toEqual: "Take the last Plus screw.", timeout: allowance))
    }

    @MainActor
    func testBoardFourCountsUndosToAWinnableRack() {
        checkRackRecovery(plusFirst: false)
    }

    @MainActor
    func testBoardFourCountsUndosAtLargestText() {
        checkRackRecovery(plusFirst: true)
    }

    @MainActor
    private func checkRackRecovery(plusFirst: Bool) {
        var arguments = ["--ui-test-panel-board-four"]
        if plusFirst { arguments += ["--shell-large-text", "--shell-reduced-motion"] }
        let app = begin(arguments)
        XCTAssertEqual(app.staticTexts["shell.play"].label, "Board 4 of 7")
        let tip = app.staticTexts["panel.tip"]
        let blocked = app.staticTexts["panel.blocked"]
        let rack = app.descendants(matching: .any)["panel.rack"]
        let mark = plusFirst ? "Plus" : "Bar"
        let pair = plusFirst ? ["1.15", "0.5"] : ["0.5", "1.15"]
        for id in ["2.2", "2.22"] + pair { tap(app, "panel.screw.\(id)") }
        XCTAssertEqual(tip.label, "Dead end. Undo once.")
        let layout = app.otherElements["panel.layout"]
        let boardY = layout.frame.midY
        tap(app, "panel.screw.0.7")
        wait(app, "panel.blocked")
        XCTAssertEqual(blocked.label, "Rack full. Undo twice.")
        XCTAssertEqual(layout.frame.midY, boardY, accuracy: 1)
        assertUndoAvailable(app, beside: "panel.blocked")
        capture("rack-\(mark)-two-undos")

        tap(app, "panel.undo")
        XCTAssertTrue(tip.wait(for: \.label, toEqual: "Dead end. Undo once.", timeout: allowance))
        XCTAssertFalse(blocked.exists)
        assertUndoAvailable(app, beside: "panel.tip")
        XCTAssertEqual(layout.frame.midY, boardY, accuracy: 1)
        capture("rack-\(mark)-one-undo")

        tap(app, "panel.undo")
        XCTAssertTrue(tip.wait(for: \.label, toEqual: "Finish the \(mark) panel.", timeout: allowance))
        XCTAssertEqual(layout.frame.midY, boardY, accuracy: 1)
        XCTAssertEqual(rack.value as? String, "1 of 3 holes filled. \(mark)")
        capture("rack-\(mark)-recovered")
        for id in (plusFirst ? ["1.17", "1.19"] : ["0.7", "0.9"]) { tap(app, "panel.screw.\(id)") }
        XCTAssertTrue((rack.value as? String)?.hasPrefix("0 of 3 holes filled.") == true)
    }

    @MainActor
    func testBoardFivePreservesUsefulMovesInRecoveryAdvice() {
        let app = begin(["--ui-test-panel-board-five", "--shell-reduced-motion"])
        // Same full rack as the restart case, but Plus was safely released first.
        for id in ["1.5", "1.15", "0.2", "2.9", "2.19", "3.10", "3.12"] { tap(app, "panel.screw.\(id)") }
        wait(app, "panel.blocked")
        XCTAssertEqual(app.staticTexts["panel.blocked"].label, "Rack full. Undo 5 moves.")
    }

    @MainActor
    func testBoardFiveRestartGuidance() throws {
        try checkBoardFiveRestartGuidance(largestText: false)
    }

    @MainActor
    func testBoardFiveRestartGuidanceAtLargestText() throws {
        try checkBoardFiveRestartGuidance(largestText: true)
    }

    @MainActor
    private func checkBoardFiveRestartGuidance(largestText: Bool) throws {
        var arguments = ["--ui-test-panel-board-five"]
        if largestText { arguments += ["--shell-large-text", "--shell-reduced-motion"] }
        let app = begin(arguments)
        let size = largestText ? "AX5" : "default"
        let progress = app.staticTexts["save.progress"]
        XCTAssertEqual(app.staticTexts["shell.play"].label, "Board 5 of 7")
        XCTAssertEqual(progress.label, "Completed levels: 4")

        let layout = app.otherElements["panel.layout"]
        let rack = app.descendants(matching: .any)["panel.rack"]
        let blocked = app.staticTexts["panel.blocked"]
        let pause = app.buttons["shell.pause"]
        let undo = app.buttons["panel.undo"]
        let screws = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "panel.screw."))
        func screwIDs() -> Set<String> { Set(screws.allElementsBoundByIndex.map(\.identifier)) }
        let opening = try XCTUnwrap(layout.value as? String)
        let empty = try XCTUnwrap(rack.value as? String)
        let openingScrews = screwIDs()
        XCTAssertTrue(empty.hasPrefix("0 of 3 holes filled."))
        XCTAssertEqual(openingScrews, Set(["0.2", "0.22", "1.5", "1.15", "2.9", "2.19", "3.10", "3.12", "3.14"]
            .map { "panel.screw.\($0)" }))

        func assertOpeningInReach(line: UInt = #line) {
            let safe = app.scrollViews["shell.scroll"].frame
                .intersection(app.windows.firstMatch.frame.insetBy(dx: 0, dy: 44))
            XCTAssertEqual(app.staticTexts["panel.tip"].label,
                           "The count for each mark includes covered screws.", line: line)
            for id in openingScrews.sorted() {
                let screw = app.buttons[id]
                let frame = screw.frame
                XCTAssertTrue(safe.contains(frame), "\(id) \(frame) outside \(safe)", line: line)
                XCTAssertGreaterThanOrEqual(min(frame.width, frame.height), 44, id, line: line)
                XCTAssertTrue(screw.isEnabled && screw.isHittable, id, line: line)
            }
        }

        if largestText {
            capture("restart-initial-AX5")
            assertOpeningInReach()
            // The tap helper scrolls, which could hide a clipped bottom row.
            let bottom = app.buttons["panel.screw.0.22"]
            bottom.press(forDuration: 0.15)
            XCTAssertFalse(bottom.exists)
            XCTAssertTrue(undo.isEnabled && undo.isHittable)
            undo.press(forDuration: 0.15)
            XCTAssertTrue(bottom.waitForExistence(timeout: allowance))
            XCTAssertEqual(layout.value as? String, opening)
            XCTAssertEqual(screwIDs(), openingScrews)
            capture("restart-undone-AX5")
            assertOpeningInReach()
        }

        func assertRackVisible(line: UInt = #line) {
            let viewport = app.windows.firstMatch.frame.intersection(app.scrollViews["shell.scroll"].frame)
            let frame = rack.frame
            XCTAssertFalse(frame.isEmpty, line: line)
            XCTAssertTrue(viewport.contains(frame), "Rack \(frame) outside \(viewport)", line: line)
        }

        for id in ["0.2", "1.5"] { tap(app, "panel.screw.\(id)") }
        if largestText {
            let two = rack.frame
            func checkRecovery(_ name: String, tip: String, slots: String, line: UInt = #line) {
                XCTAssertEqual(app.staticTexts["panel.tip"].label, tip, line: line)
                XCTAssertEqual(rack.value as? String, slots, line: line)
                capture("restart-\(name)-AX5")
                assertRackVisible(line: line)
                if app.windows.firstMatch.frame.width < 600 {
                    XCTAssertEqual(rack.frame.minY, two.minY, accuracy: 1, line: line)
                }
                assertPauseVisible(app, line: line)
                assertUndoAvailable(app, beside: "panel.tip", line: line)
            }
            let pair = "2 of 3 holes filled. Bar, Plus"
            checkRecovery("two", tip: "Dead end. Undo twice.", slots: pair)
            let plus = app.buttons["panel.screw.1.15"]
            plus.press(forDuration: 0.15)
            checkRecovery("three", tip: "Dead end. Undo 3 moves or restart from Pause.",
                          slots: "1 of 3 holes filled. Bar")
            undo.press(forDuration: 0.15)
            checkRecovery("back", tip: "Dead end. Undo twice.", slots: pair)
        }
        for id in ["1.15", "2.9", "2.19", "3.10"] { tap(app, "panel.screw.\(id)") }
        XCTAssertEqual(app.staticTexts["panel.tip"].label, "Dead end. Undo 6 moves or restart from Pause.")
        tap(app, "panel.screw.3.12")
        let warning = "Rack full. Undo 7 moves or restart from Pause."
        XCTAssertTrue(blocked.wait(for: \.label, toEqual: warning, timeout: allowance))
        assertPauseVisible(app)
        assertUndoAvailable(app, beside: "panel.blocked")
        let blockedLayout = try XCTUnwrap(layout.value as? String)
        let full = try XCTUnwrap(rack.value as? String)
        let blockedScrews = screwIDs()
        XCTAssertTrue(full.hasPrefix("3 of 3 holes filled."))
        XCTAssertFalse(blockedScrews.contains("panel.screw.0.2"))
        capture("restart-warning-\(size)")
        assertRackVisible()

        pause.press(forDuration: 0.15)
        wait(app, "shell.paused")
        let viewport = app.windows.firstMatch.frame.intersection(app.scrollViews["shell.scroll"].frame)
        XCTAssertTrue(viewport.contains(app.buttons["shell.resume"].frame))
        capture("restart-paused-\(size)")
        tap(app, "shell.resume")
        wait(app, "shell.play")
        XCTAssertEqual(blocked.label, warning)
        XCTAssertEqual(layout.value as? String, blockedLayout)
        XCTAssertEqual(rack.value as? String, full)
        XCTAssertEqual(screwIDs(), blockedScrews)

        tap(app, "shell.pause")
        wait(app, "shell.paused")
        let restart = app.buttons["shell.restart"]
        XCTAssertEqual(restart.label, "Restart board")
        if largestText {
            tap(app, "shell.restart")
        } else {
            XCTAssertTrue(viewport.contains(restart.frame), "Restart clipped at \(restart.frame)")
            XCTAssertTrue(restart.isEnabled && restart.isHittable)
            restart.press(forDuration: 0.15)
        }
        wait(app, "shell.play")
        XCTAssertEqual(app.staticTexts["shell.play"].label, "Board 5 of 7")
        XCTAssertEqual(layout.value as? String, opening)
        XCTAssertEqual(rack.value as? String, empty)
        XCTAssertEqual(screwIDs(), openingScrews)
        XCTAssertTrue(app.buttons["panel.screw.0.2"].isEnabled)
        XCTAssertTrue(undo.exists && !undo.isEnabled)
        XCTAssertFalse(blocked.exists)
        XCTAssertEqual(progress.label, "Completed levels: 4")
        capture("restart-opening-\(size)")
        if largestText { assertOpeningInReach() }
    }

    @MainActor
    func testBoardFourRestoresTwoScrewsOnTheSameStrip() throws {
        let app = launch(["--ui-test-panel-same-strip-undo"])
        wait(app, "save.progress")
        XCTAssertEqual(app.staticTexts["save.progress"].label, "Completed levels: 3")
        tap(app, "shell.start")
        wait(app, "shell.play")
        XCTAssertEqual(app.staticTexts["shell.play"].label, "Board 4 of 7")

        for id in ["2.2", "2.22", "1.15", "1.17", "1.19"] {
            tap(app, "panel.screw.\(id)")
        }
        let layout = app.otherElements["panel.layout"]
        let rack = app.descendants(matching: .any)["panel.rack"]
        let targets = [app.buttons["panel.screw.0.5"], app.buttons["panel.screw.0.7"]]
        let empty = try XCTUnwrap(rack.value as? String)
        XCTAssertTrue(empty.hasPrefix("0 of 3 holes filled."))

        func centersInLayout() -> [CGPoint] {
            let board = layout.frame
            return targets.map { target in
                let frame = target.frame
                return CGPoint(x: frame.midX - board.minX, y: frame.midY - board.minY)
            }
        }

        for target in targets { XCTAssertTrue(target.exists && target.isEnabled) }
        let openingCenters = centersInLayout()
        tap(app, "panel.screw.0.5")
        tap(app, "panel.screw.0.7")
        let parked = "2 of 3 holes filled. Bar, Bar"
        XCTAssertEqual(rack.value as? String, parked)
        for target in targets { XCTAssertFalse(target.exists) }

        tap(app, "ui-test.panel-same-strip-undo.replay")
        let evidence = app.staticTexts["ui-test.panel-same-strip-undo.evidence"]
        XCTAssertTrue(evidence.wait(for: \.label, toEqual: "Both Bar screws held during reverse", timeout: allowance))
        XCTAssertEqual(evidence.value as? String, "3 screws left, 0 covered, 2 settling")
        for target in targets {
            XCTAssertTrue(target.waitForExistence(timeout: allowance))
            XCTAssertTrue(target.isEnabled && target.isHittable)
        }
        for (restored, opening) in zip(centersInLayout(), openingCenters) {
            XCTAssertEqual(restored.x, opening.x, accuracy: 1)
            XCTAssertEqual(restored.y, opening.y, accuracy: 1)
        }
        XCTAssertEqual(rack.value as? String, empty)
        let legend = app.descendants(matching: .any)["panel.legend.0"]
        XCTAssertTrue(legend.exists)
        XCTAssertTrue(legend.label.contains("3 left") && legend.label.contains("All visible"), legend.label)
        XCTAssertEqual(app.buttons["panel.screw.0.9"].value as? String, "3 screws left, 0 covered")
        capture("board-four-same-strip-restored")

        for target in targets {
            target.press(forDuration: 0.15)
            XCTAssertTrue(target.waitForNonExistence(timeout: allowance))
        }
        XCTAssertEqual(rack.value as? String, parked)
    }

    @MainActor
    func testBackgroundDuringPanelReleaseKeepsBoardAndUndo() throws {
        let app = begin(["--ui-test-panel-release-interruption"])
        tap(app, "panel.screw.0.11")
        tap(app, "panel.screw.0.13")
        wait(app, "shell.result.success")
        let status = app.staticTexts["save.status"]
        XCTAssertTrue(status.wait(for: \.label, toEqual: "Local data saved", timeout: allowance))
        tap(app, "shell.result.retry")
        wait(app, "shell.play")
        XCTAssertEqual(app.staticTexts["shell.play"].label, "Board 2 of 7")

        let rack = app.descendants(matching: .any)["panel.rack"]
        let layout = app.otherElements["panel.layout"]
        let lastPlus = app.buttons["panel.screw.1.8"]
        let coveredBar = app.buttons["panel.screw.0.13"]
        tap(app, "panel.screw.1.18")
        XCTAssertEqual(rack.value as? String, "1 of 2 holes filled. Plus")
        XCTAssertTrue(lastPlus.exists)
        XCTAssertFalse(coveredBar.exists)

        tap(app, "ui-test.panel-release.arm")
        // Give the scheduled release time to start without an accessibility
        // query waiting for the artwork to settle before Home is sent.
        Thread.sleep(forTimeInterval: 2)
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.state == .runningBackgroundSuspended
                      || app.wait(for: .runningBackground, timeout: allowance)
                      || app.state == .runningBackgroundSuspended)
        app.activate()
        wait(app, "shell.paused")

        let evidence = app.staticTexts["ui-test.panel-release.evidence"]
        XCTAssertTrue(evidence.waitForExistence(timeout: allowance))
        XCTAssertEqual(evidence.label, "overlap",
                       "Backgrounding must interrupt the departing panel's animation")

        tap(app, "shell.resume")
        wait(app, "shell.play")
        let resumed = try panelSamples(in: layout, attachmentName: "panel-artwork-resumed")
        XCTAssertGreaterThan(resumed.bar, 20, "Resume must show the Bar artwork")
        XCTAssertLessThan(resumed.plus, 4, "Resume must discard departing Plus artwork")
        XCTAssertTrue(coveredBar.waitForExistence(timeout: allowance))
        XCTAssertFalse(lastPlus.exists)
        XCTAssertTrue((rack.value as? String)?.hasPrefix("0 of 2 holes filled.") == true)
        XCTAssertEqual(app.staticTexts["save.progress"].label, "Completed levels: 1")
        capture("panel-release-resumed")

        tap(app, "panel.undo")
        XCTAssertTrue(lastPlus.waitForExistence(timeout: allowance))
        XCTAssertFalse(coveredBar.exists)
        XCTAssertEqual(rack.value as? String, "1 of 2 holes filled. Plus")
        let undone = try panelSamples(in: layout, attachmentName: "panel-artwork-undone")
        XCTAssertGreaterThan(undone.plus, 20, "Undo must redraw the orange Plus panel")
        capture("panel-release-undone")
    }

    /// Board 2's default finish uses teal for Bar and orange for Plus.
    /// Sample both in an sRGB thumbnail to catch a leftover strip.
    @MainActor
    private func panelSamples(in layout: XCUIElement, attachmentName: String) throws -> (bar: Int, plus: Int) {
        let screenshot = layout.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = attachmentName
        attachment.lifetime = .keepAlways
        add(attachment)
        let image = try XCTUnwrap(screenshot.image.cgImage)
        let space = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB))
        let side = 64
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        try pixels.withUnsafeMutableBytes { bytes in
            let context = try XCTUnwrap(CGContext(
                data: bytes.baseAddress, width: side, height: side, bitsPerComponent: 8,
                bytesPerRow: side * 4, space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue))
            context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
        }
        var bar = 0
        var plus = 0
        for index in stride(from: 0, to: pixels.count, by: 4) {
            let r = Int(pixels[index]), g = Int(pixels[index + 1]), b = Int(pixels[index + 2])
            if g > 140 && b > 115 && r * 2 < g { bar += 1 }
            if r > 120 && g > 40 && r * 100 > g * 155 && g * 2 > b * 3 { plus += 1 }
        }
        return (bar, plus)
    }

    @MainActor
    func testBlockedRackUndoAndFailure() throws {
        let app = begin()
        tap(app, "panel.screw.0.11")
        tap(app, "panel.screw.0.13")
        wait(app, "shell.result.success")
        tap(app, "shell.result.retry")
        wait(app, "shell.play")
        tap(app, "panel.screw.0.10")
        pauseAndResumeMistake(app, screw: "panel.screw.0.10", snapshot: "paused-02")
        tap(app, "panel.screw.1.18")
        wait(app, "panel.blocked")
        XCTAssertFalse(app.buttons["panel.screw.1.8"].isEnabled)
        assertUndoAvailable(app)
        capture("rack-full")
        tap(app, "shell.fail")
        let keep = app.alerts.buttons["Keep playing"]
        XCTAssertTrue(keep.waitForExistence(timeout: allowance))
        XCTAssertTrue(app.alerts.staticTexts["You can’t resume this attempt."].exists)
        capture("end-confirmation")
        keep.tap()
        wait(app, "panel.blocked")
        tap(app, "panel.undo")
        XCTAssertFalse(app.staticTexts["panel.blocked"].exists)
        XCTAssertTrue(app.staticTexts["panel.tip"].label.contains("Undo the bar screw"))
        tap(app, "panel.screw.1.18")
        wait(app, "panel.blocked")
        tap(app, "shell.fail")
        let end = app.alerts.buttons["End board"]
        XCTAssertTrue(end.waitForExistence(timeout: allowance))
        end.tap()
        wait(app, "shell.result.failure")
        XCTAssertEqual(app.staticTexts["save.progress"].label, "Completed levels: 1")
        try reopenAfterFailure(app, board: 2, screw: "panel.screw.0.10", snapshot: "end-board-result")
    }

    @MainActor
    func testPauseAndEndDecisionAtLargestTextSize() throws {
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
        let message = alert.staticTexts["You can’t resume this attempt."]
        let keep = alert.buttons["Keep playing"]
        let end = alert.buttons["End board"]
        // The native alert can scroll its message behind the fixed buttons
        // even when both choices are hittable at the system text size.
        let visible = app.windows.firstMatch.frame.intersection(alert.frame)
        for element in [message, keep, end] {
            let frame = element.frame
            XCTAssertTrue(!frame.isEmpty && visible.contains(frame), "\(frame) outside \(visible)")
        }
        XCTAssertLessThanOrEqual(message.frame.maxY, min(keep.frame.minY, end.frame.minY))
        XCTAssertTrue(keep.isHittable && end.isHittable)
        capture("end-confirmation-AX5")
        keep.tap()
        XCTAssertTrue(alert.waitForNonExistence(timeout: allowance))
        XCTAssertFalse(app.buttons["panel.screw.0.13"].exists)
        XCTAssertTrue(app.buttons["panel.undo"].isEnabled)
        tap(app, "shell.fail")
        XCTAssertTrue(end.waitForExistence(timeout: allowance))
        end.tap()
        wait(app, "shell.result.failure")
        XCTAssertFalse(app.staticTexts["save.progress"].exists)
        try reopenAfterFailure(app, board: 1, screw: "panel.screw.0.13", snapshot: "end-board-result-AX5")
    }

    @MainActor
    private func reopenAfterFailure(_ app: XCUIApplication, board: Int, screw: String, snapshot: String) throws {
        capture(snapshot)
        let advice = app.staticTexts[failureAdvice]
        let back = app.buttons["shell.result.menu"]
        XCTAssertEqual(back.label, "Back to menu")
        let scroll = app.scrollViews["shell.scroll"]
        let visible = scroll.frame.intersection(app.windows.firstMatch.frame.insetBy(dx: 0, dy: 44))
        func fits() -> Bool {
            [advice.frame, back.frame].allSatisfy { !$0.isEmpty && visible.contains($0) }
        }
        try app.performAccessibilityAudit(for: .textClipped)
        let needsScroll = !fits()
        for _ in 0..<3 {
            if fits() { break }
            if back.frame.maxY > visible.maxY { scroll.swipeUp() } else { scroll.swipeDown() }
        }
        capture("\(snapshot)-advice")
        if needsScroll { try app.performAccessibilityAudit(for: .textClipped) }
        let frames = "Advice \(advice.frame), Back to menu \(back.frame), viewport \(visible)"
        XCTAssertTrue(fits(), frames)
        XCTAssertLessThanOrEqual(advice.frame.maxY, back.frame.minY)
        XCTAssertTrue(back.isEnabled && back.isHittable, frames)
        back.press(forDuration: 0.15)
        wait(app, "shell.menu")
        let progress = app.staticTexts["save.progress"]
        if board == 1 { XCTAssertFalse(progress.exists) }
        else { XCTAssertEqual(progress.label, "Completed levels: 1") }
        let play = app.buttons["shell.start"]
        XCTAssertTrue(play.isEnabled && play.isHittable)
        XCTAssertTrue(visible.contains(play.frame), "Play \(play.frame) outside \(visible) after Back to menu")
        play.press(forDuration: 0.15)
        wait(app, "shell.play")
        XCTAssertEqual(app.staticTexts["shell.play"].label, "Board \(board) of 7")
        let target = app.buttons[screw]
        XCTAssertTrue(target.isEnabled && target.isHittable)
        let rack = app.descendants(matching: .any)["panel.rack"].value as? String
        XCTAssertTrue(rack?.hasPrefix("0 of ") == true)
        XCTAssertFalse(app.buttons["panel.undo"].isEnabled)
        XCTAssertFalse(app.staticTexts["panel.blocked"].exists)
        target.press(forDuration: 0.15)
        XCTAssertTrue(target.waitForNonExistence(timeout: allowance))
        XCTAssertTrue(app.buttons["panel.undo"].isEnabled)
    }

    @MainActor
    func testResultActionsAtLargestTextSize() throws {
        let app = begin(["--shell-large-text"])
        var issues: [String] = []
        func playBoardTwo(after outcome: String, action: String) {
            let headingID = "shell.result.\(outcome)"
            wait(app, headingID)
            let status = app.staticTexts["save.status"]
            XCTAssertTrue(status.wait(for: \.label, toEqual: "Local data saved", timeout: allowance))
            capture("result-\(outcome)-AX5")
            let button = app.buttons["shell.result.retry"]
            XCTAssertEqual(button.label, action)
            XCTAssertTrue(button.isEnabled)
            let window = app.windows.firstMatch.frame.insetBy(dx: 0, dy: 44)
            let visible = app.scrollViews["shell.scroll"].frame.intersection(window)
            let heading = app.staticTexts[headingID]
            if outcome == "failure" {
                let advice = app.staticTexts[failureAdvice].frame
                if advice.isEmpty || !visible.contains(advice) {
                    issues.append("Advice \(advice), viewport \(visible)")
                }
            }
            let framesFit = [heading.frame, button.frame].allSatisfy { !$0.isEmpty && visible.contains($0) }
            let canPressDirectly = framesFit && button.isHittable
            if canPressDirectly {
                XCTAssertLessThanOrEqual(heading.frame.maxY, button.frame.minY)
                button.press(forDuration: 0.15)
            } else {
                // Continue to the other result for evidence, but fail this case.
                issues.append("\(outcome): heading \(heading.frame), \(action) \(button.frame), viewport \(visible)")
                tap(app, "shell.result.retry")
            }
            wait(app, "shell.play")
            XCTAssertEqual(app.staticTexts["shell.play"].label, "Board 2 of 7")
            XCTAssertEqual(app.staticTexts["save.progress"].label, "Completed levels: 1")
            XCTAssertTrue(app.buttons["panel.screw.0.10"].exists)
        }

        tap(app, "panel.screw.0.11")
        tap(app, "panel.screw.0.13")
        playBoardTwo(after: "success", action: "Next board")
        tap(app, "panel.screw.0.10")
        tap(app, "shell.fail")
        let end = app.alerts.buttons["End board"]
        XCTAssertTrue(end.waitForExistence(timeout: allowance))
        end.tap()
        playBoardTwo(after: "failure", action: "Try again")
        tap(app, "panel.screw.0.10")
        tap(app, "shell.fail")
        XCTAssertTrue(end.waitForExistence(timeout: allowance))
        end.tap()
        wait(app, "shell.result.failure")
        try reopenAfterFailure(app, board: 2, screw: "panel.screw.0.10", snapshot: "end-board-result-saved-AX5")
        XCTAssertTrue(issues.isEmpty, issues.joined(separator: "\n"))
    }

    @MainActor
    func testOpeningMoveKeepsScrewAndRackInView() {
        let app = begin(["--shell-large-text", "--shell-reduced-motion"])
        let first = app.buttons["panel.screw.0.11"]
        let remaining = app.buttons["panel.screw.0.13"]
        let rack = app.descendants(matching: .any)["panel.rack"]
        let undo = app.buttons["panel.undo"]
        let viewport = app.scrollViews["shell.scroll"].frame
            .intersection(app.windows.firstMatch.frame.insetBy(dx: 0, dy: 44))
        let opening = remaining.frame

        func check(_ state: String) {
            let target = remaining.frame
            let rackFrame = rack.frame
            print("FIRST MOVE \(state) viewport \(viewport) remaining \(target) rack \(rackFrame)")
            capture("first-move-\(state)-AX5")
            XCTAssertTrue(!target.isEmpty && viewport.contains(target) && remaining.isHittable,
                          "\(state): remaining screw \(target) outside \(viewport)")
            XCTAssertTrue(!rackFrame.isEmpty && viewport.contains(rackFrame),
                          "\(state): rack \(rackFrame) outside \(viewport)")
            XCTAssertEqual(target.midX, opening.midX, accuracy: 1, "\(state): screw moved horizontally")
            XCTAssertEqual(target.midY, opening.midY, accuracy: 1, "\(state): screw moved vertically")
        }

        XCTAssertTrue(viewport.contains(first.frame) && first.isHittable)
        check("before")
        first.press(forDuration: 0.15)
        XCTAssertTrue(first.waitForNonExistence(timeout: allowance))
        XCTAssertEqual(rack.value as? String, "1 of 2 holes filled. Bar")
        check("parked")

        XCTAssertTrue(undo.isEnabled && undo.isHittable)
        undo.press(forDuration: 0.15)
        XCTAssertTrue(first.waitForExistence(timeout: allowance))
        XCTAssertTrue((rack.value as? String)?.hasPrefix("0 of 2 holes filled.") == true)
        check("undone")

        first.press(forDuration: 0.15)
        remaining.press(forDuration: 0.15)
        wait(app, "shell.result.success")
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
        tap(app, "shell.result.retry")
        wait(app, "shell.play")
        tap(app, "panel.screw.0.10")
        tap(app, "panel.screw.1.18")
        wait(app, "panel.blocked")
        assertUndoAvailable(app, beside: "panel.blocked")
        capture("rack-full-AX5")
        app.buttons["panel.undo"].press(forDuration: 0.15)
        XCTAssertFalse(app.staticTexts["panel.blocked"].exists)
        XCTAssertTrue(app.buttons["panel.screw.1.18"].exists)
    }

    @MainActor
    func testCountsOnLayeredBoardsAndLargestTextRelaunch() throws {
        let app = begin()
        // Use the real opening boards and saves. The same cell can later
        // belong to a newly uncovered panel, so name both parts of each move.
        func remove(_ panel: Int, _ cells: Int...) {
            for cell in cells { tap(app, "panel.screw.\(panel).\(cell)") }
        }
        func advance() {
            wait(app, "shell.result.success")
            XCTAssertEqual(app.staticTexts["shell.result.success"].label, "Board cleared")
            XCTAssertEqual(app.buttons["shell.result.retry"].label, "Next board")
            tap(app, "shell.result.retry")
            wait(app, "shell.play")
        }
        func revealTip(for marks: [String]) -> String {
            let tip = app.staticTexts["panel.tip"].label
            if tip != "New screws in view." {
                XCTAssertTrue(tip.hasPrefix("New "), tip)
                for mark in marks { XCTAssertTrue(tip.contains(mark), tip) }
            }
            return tip
        }
        remove(0, 11, 13)
        advance()
        remove(1, 18, 8)
        remove(0, 10, 13)
        advance()
        remove(1, 16, 19)
        remove(0, 5, 8)
        advance()
        remove(2, 2, 22)
        remove(1, 15, 17, 19)
        remove(0, 5, 7, 9)
        advance()

        let bar = app.buttons["panel.screw.0.2"]
        XCTAssertTrue(bar.waitForExistence(timeout: allowance))
        XCTAssertEqual(bar.value as? String, "3 screws left, 1 covered")
        assertPauseVisible(app)
        capture("counts-05")
        // The last screw is centered, so the strip still covers the Bar until release.
        remove(3, 10, 14, 12)
        XCTAssertTrue(app.buttons["panel.screw.0.12"].waitForExistence(timeout: allowance))
        XCTAssertEqual(bar.value as? String, "3 screws left, 0 covered")
        tap(app, "panel.undo")
        XCTAssertEqual(bar.value as? String, "3 screws left, 1 covered")
        remove(3, 12)
        remove(2, 9, 19)
        remove(1, 5, 15)
        remove(0, 2, 12, 22)
        advance()

        assertPauseVisible(app)
        capture("counts-05b")
        remove(3, 4, 24)
        remove(4, 10, 11, 12)
        remove(2, 0, 10, 20)
        remove(0, 0, 2, 4)
        remove(1, 20, 22, 24)
        advance()

        let layout = app.otherElements["panel.layout"]
        let opening = try XCTUnwrap(layout.value as? String)
        XCTAssertTrue(opening.contains("Plus panel, 2 screws left, 2 covered"))
        XCTAssertEqual(bar.value as? String, "3 screws left, 2 covered")
        assertPauseVisible(app)
        capture("counts-06")
        let square = app.buttons["panel.screw.3.10"]
        let farStar = app.buttons["panel.screw.4.24"]
        XCTAssertTrue(!square.exists && farStar.exists)
        remove(5, 10, 12)
        let last = app.buttons["panel.screw.5.14"]
        XCTAssertEqual(last.value as? String, "1 screw left, 0 covered")
        // The top strip swings across the far Star and away from the Square.
        XCTAssertTrue(square.exists && !farStar.exists)
        _ = revealTip(for: ["Square"])
        capture("counts-06-partial")
        let releaseY = layout.frame.midY
        remove(5, 14)
        XCTAssertFalse(last.exists)
        XCTAssertEqual(app.buttons["panel.screw.4.14"].value as? String, "3 screws left, 0 covered")
        XCTAssertTrue(square.exists && farStar.exists)
        _ = revealTip(for: ["Star"])
        XCTAssertEqual(layout.frame.midY, releaseY, accuracy: 1)
        capture("counts-06-uncovered")
        tap(app, "panel.undo")
        XCTAssertTrue(last.waitForExistence(timeout: allowance))
        XCTAssertFalse(app.buttons["panel.screw.4.14"].exists)
        XCTAssertTrue(square.exists && !farStar.exists)

        // Plus is the only mark with no exposed screw in the opening.
        remove(5, 14)
        let rack = app.descendants(matching: .any)["panel.rack"]
        let empty = try XCTUnwrap(rack.value as? String)
        XCTAssertTrue(empty.hasPrefix("0 of 3 holes filled."))
        remove(4, 4, 24)
        let star = app.buttons["panel.screw.4.14"]
        let plus = app.buttons["panel.screw.1.14"]
        let covered = try XCTUnwrap(layout.value as? String)
        let parked = "2 of 3 holes filled. Star, Star"
        XCTAssertEqual(rack.value as? String, parked)
        XCTAssertEqual(star.value as? String, "1 screw left, 0 covered")
        XCTAssertTrue(star.isHittable && !plus.exists)

        // Send both contacts to the same point without looking up the replacement button.
        star.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).doubleTap()
        capture("counts-06-repeat")
        XCTAssertFalse(star.exists)
        // The second contact may still address Star or reach the newly visible Plus.
        let tookPlus = !plus.exists
        let repeatedLayout = try XCTUnwrap(layout.value as? String)
        let repeatedRack = tookPlus ? "1 of 3 holes filled. Plus" : empty
        XCTAssertEqual(rack.value as? String, repeatedRack)
        XCTAssertEqual(app.staticTexts["panel.tip"].label.contains("Undo"), tookPlus)

        XCUIDevice.shared.press(.home)
        app.activate()
        wait(app, "shell.paused")
        XCTAssertFalse(layout.exists || rack.exists || plus.exists || app.buttons["panel.undo"].exists)
        tap(app, "shell.resume")
        wait(app, "shell.play")
        capture("counts-06-repeat-resumed")
        XCTAssertEqual(layout.value as? String, repeatedLayout)
        XCTAssertEqual(rack.value as? String, repeatedRack)
        XCTAssertEqual(plus.exists, !tookPlus)
        XCTAssertEqual(app.staticTexts["panel.tip"].label.contains("Undo"), tookPlus)
        if tookPlus {
            tap(app, "panel.undo")
            XCTAssertTrue(plus.waitForExistence(timeout: allowance))
        }
        let revealed = try XCTUnwrap(layout.value as? String)
        XCTAssertEqual(rack.value as? String, empty)
        XCTAssertTrue(plus.label.contains("Plus panel"))
        XCTAssertEqual(plus.value as? String, "2 screws left, 1 covered")
        let starReveal = revealTip(for: ["Bar", "Plus", "Triangle"])
        tap(app, "panel.undo")
        XCTAssertEqual(layout.value as? String, covered)
        XCTAssertEqual(rack.value as? String, parked)
        XCTAssertTrue(star.exists && !plus.exists)

        remove(4, 14)
        remove(1, 14)
        XCTAssertFalse(plus.exists)
        XCTAssertEqual(rack.value as? String, "1 of 3 holes filled. Plus")
        XCTAssertTrue(app.staticTexts["panel.tip"].label.contains("Undo"))
        tap(app, "panel.undo")
        XCTAssertEqual(rack.value as? String, empty)
        // The rack clears immediately. The layout still counts a settling
        // screw until its button returns at the end of the reverse swing.
        XCTAssertTrue(plus.waitForExistence(timeout: allowance))
        XCTAssertTrue(plus.isEnabled && plus.isHittable)
        XCTAssertEqual(plus.value as? String, "2 screws left, 1 covered")
        XCTAssertEqual(layout.value as? String, revealed)
        XCTAssertEqual(app.staticTexts["panel.tip"].label, starReveal)
        capture("counts-06-plus")

        XCTAssertTrue(app.staticTexts["save.status"].wait(for: \.label, toEqual: "Local data saved", timeout: allowance))
        app.terminate()
        app.launchArguments += ["--shell-large-text", "--shell-reduced-motion"]
        app.launch()
        wait(app, "save.progress")
        XCTAssertEqual(app.staticTexts["save.progress"].label, "Completed levels: 6")
        assertMenuVisible(app, snapshot: "menu-six-AX5")
        app.buttons["shell.start"].press(forDuration: 0.15)
        wait(app, "shell.play")
        XCTAssertEqual(layout.value as? String, opening)
        assertPauseVisible(app)
        XCTAssertFalse(app.buttons["panel.undo"].isEnabled)
        capture("pause-06-AX5-opening")
    }

    @MainActor
    func testBoardSevenRecoveryAndReplayAtLargestText() throws {
        let app = launch(["--ui-test-panel-last-board", "--shell-large-text", "--shell-reduced-motion"])
        wait(app, "save.progress")
        XCTAssertEqual(app.staticTexts["save.progress"].label, "Completed levels: 6")
        XCTAssertTrue(app.buttons["shell.start"].wait(for: \.label, toEqual: "Play board 7", timeout: allowance))
        app.buttons["shell.start"].press(forDuration: 0.15)
        wait(app, "shell.play")
        XCTAssertEqual(app.staticTexts["shell.play"].label, "Board 7 of 7")
        let layout = app.otherElements["panel.layout"]
        let opening = try XCTUnwrap(layout.value as? String)
        XCTAssertTrue(opening.contains("Plus panel, 2 screws left, 2 covered"))

        let screws = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'panel.screw.'"))
        let mistake = "panel.screw.0.2"
        let bottom = "panel.screw.2.22"
        let targets = screws.allElementsBoundByIndex.map(\.identifier)
        XCTAssertEqual(targets.count, 9)
        XCTAssertEqual(Set(targets).count, 9)
        XCTAssertTrue(targets.contains(mistake) && targets.contains(bottom))
        let scroll = app.scrollViews["shell.scroll"]
        let safe = scroll.frame.intersection(app.windows.firstMatch.frame.insetBy(dx: 0, dy: 44))
        // XCTest once called a screw hittable 5 points from the bottom edge.
        // Check every cell before a contact or Resume can move the page.
        let boardY = layout.frame.midY
        for id in targets {
            let frame = app.buttons[id].frame
            XCTAssertTrue(!frame.isEmpty && safe.contains(frame), "\(id) \(frame) outside \(safe)")
        }
        for id in [mistake, bottom] + targets.filter({ $0 != mistake && $0 != bottom }) {
            let screw = app.buttons[id]
            if id == bottom { capture("bottom-target") }
            let frame = screw.frame
            XCTAssertTrue(safe.contains(frame), "\(id) \(frame) outside \(safe)")
            XCTAssertGreaterThanOrEqual(min(frame.width, frame.height), 44, id)
            XCTAssertTrue(screw.isEnabled && screw.isHittable, id)
            screw.press(forDuration: 0.15)
            XCTAssertFalse(screw.exists)
            XCTAssertEqual(layout.frame.midY, boardY, accuracy: 1, "Board moved after \(id)")
            if id == bottom { capture("bottom-removed") }
            let tip = app.staticTexts["panel.tip"].label
            XCTAssertEqual(tip.contains("Undo"), !id.hasPrefix("panel.screw.5."), id)
            if id == mistake {
                capture("counts-06-recovery")
                assertUndoAvailable(app, beside: "panel.tip")
                pauseAndResumeMistake(app, screw: id, snapshot: "paused-06-AX5")
                assertUndoAvailable(app, beside: "panel.tip")
            }
            let undo = app.buttons["panel.undo"]
            XCTAssertTrue(undo.isEnabled && undo.isHittable, id)
            undo.press(forDuration: 0.15)
            XCTAssertTrue(screw.waitForExistence(timeout: allowance), id)
            if id == bottom { capture("bottom-restored") }
            if id == mistake {
                XCTAssertFalse(app.staticTexts["panel.tip"].label.contains("Undo"))
            }
            XCTAssertEqual(layout.value as? String, opening)
        }
        capture("counts-06-AX5")
        try app.performAccessibilityAudit(for: [.hitRegion, .sufficientElementDescription, .textClipped])
        let viewport = app.windows.firstMatch.frame.intersection(scroll.frame)
        scroll.swipeUp()
        capture("counts-06-AX5-scroll")
        try app.performAccessibilityAudit(for: [.hitRegion, .sufficientElementDescription, .textClipped])
        // The legend's final row is just above the save status, beyond
        // the first swipe on iPhone.
        let status = app.staticTexts["save.status"]
        if !viewport.contains(status.frame) {
            scroll.swipeUp()
            capture("counts-06-AX5-bottom")
        }
        XCTAssertTrue(viewport.contains(status.frame))
        let plusLegend = app.descendants(matching: .any)["panel.legend.1"]
        XCTAssertTrue(plusLegend.exists)
        XCTAssertTrue(plusLegend.label.contains("Plus panel") && plusLegend.label.contains("2 left")
                      && plusLegend.label.contains("2 covered"), plusLegend.label)
        XCTAssertEqual(layout.value as? String, opening)

        func remove(_ panel: Int, _ cells: Int...) {
            for cell in cells { tap(app, "panel.screw.\(panel).\(cell)") }
        }

        // Finish the last board, using the newly exposed screw at each shared cell.
        remove(5, 10, 12, 14)
        let largeReveal = app.staticTexts["panel.tip"]
        XCTAssertEqual(largeReveal.label, "New screws in view.")
        // The preceding legend audit deliberately scrolled past the prompt.
        for _ in 0..<2 where !safe.contains(largeReveal.frame) { scroll.swipeDown() }
        XCTAssertTrue(safe.contains(largeReveal.frame))
        capture("counts-06-reveal-AX5")
        remove(4, 4, 14, 24)
        remove(3, 0, 10, 20)
        remove(2, 20, 22, 24)
        remove(1, 10, 14)
        remove(0, 0, 2, 4)
        wait(app, "shell.result.success")
        let progress = app.staticTexts["save.progress"]
        XCTAssertTrue(status.wait(for: \.label, toEqual: "Local data saved", timeout: allowance))
        capture("set-complete")
        let completion = app.staticTexts["shell.result.success"]
        let replay = app.buttons["shell.result.retry"]
        let safeResult = scroll.frame.intersection(app.windows.firstMatch.frame.insetBy(dx: 0, dy: 44))
        XCTAssertEqual(completion.label, "All 7 boards cleared")
        XCTAssertEqual(replay.label, "Replay board 1")
        XCTAssertTrue(safeResult.contains(completion.frame), "\(completion.frame) outside \(safeResult)")
        XCTAssertTrue(safeResult.contains(replay.frame) && replay.isHittable, "\(replay.frame) outside \(safeResult)")
        try app.performAccessibilityAudit(for: [.hitRegion, .sufficientElementDescription, .textClipped])

        func assertFirstBoard(line: UInt = #line) {
            wait(app, "shell.play")
            XCTAssertEqual(app.staticTexts["shell.play"].label, "Board 1 of 7", line: line)
            XCTAssertEqual(screws.count, 2, line: line)
            let visible = scroll.frame.intersection(app.windows.firstMatch.frame)
            for id in ["panel.screw.0.11", "panel.screw.0.13"] {
                let screw = app.buttons[id]
                XCTAssertTrue(screw.isEnabled && screw.isHittable, id, line: line)
                XCTAssertTrue(visible.contains(screw.frame), "\(id) outside \(visible)", line: line)
            }
        }

        replay.press(forDuration: 0.15)
        assertFirstBoard()
        XCTAssertEqual(progress.label, "Completed levels: 7")
        capture("set-replay")
        tap(app, "shell.pause")
        wait(app, "shell.paused")
        tap(app, "shell.menu.back")
        assertMenuVisible(app, snapshot: "menu-paused-return-AX5")
        app.terminate()
        app.launchArguments.removeAll { $0 == "--ui-test-panel-last-board" }
        app.launch()
        wait(app, "save.progress")
        XCTAssertEqual(progress.label, "Completed levels: 7")
        assertMenuVisible(app, snapshot: "menu-seven-AX5")
        app.buttons["shell.start"].press(forDuration: 0.15)
        assertFirstBoard()
        capture("set-relaunch")
    }

    @MainActor
    func testLegacySaveCompletesSetAndReplaysBoardOne() throws {
        let app = launch(["--ui-test-panel-legacy-complete", "--shell-large-text", "--shell-reduced-motion"])
        wait(app, "save.progress")
        let progress = app.staticTexts["save.progress"]
        XCTAssertEqual(progress.label, "Completed levels: 6")
        let start = app.buttons["shell.start"]
        XCTAssertTrue(start.wait(for: \.label, toEqual: "Play board 6", timeout: allowance))
        assertMenuVisible(app, snapshot: "home-legacy-six")
        tap(app, "shell.start")
        wait(app, "shell.play")
        XCTAssertEqual(app.staticTexts["shell.play"].label, "Board 6 of 7")

        // Follow the bridge solution, addressing the new screw when a cell is uncovered.
        let solution = [(3, [4, 24]), (4, [10, 11, 12]), (2, [0, 10, 20]), (0, [0, 2, 4]), (1, [20, 22, 24])]
        for (panel, cells) in solution {
            for cell in cells {
                tap(app, "panel.screw.\(panel).\(cell)")
            }
        }
        wait(app, "shell.result.success")
        XCTAssertTrue(app.staticTexts["save.status"].wait(for: \.label, toEqual: "Local data saved", timeout: allowance))
        capture("legacy-set-complete")
        let completion = app.staticTexts["shell.result.success"]
        let replay = app.buttons["shell.result.retry"]
        let scroll = app.scrollViews["shell.scroll"]
        let viewport = scroll.frame.intersection(app.windows.firstMatch.frame.insetBy(dx: 0, dy: 44))
        XCTAssertEqual(completion.label, "All 7 boards cleared")
        XCTAssertEqual(replay.label, "Replay board 1")
        XCTAssertTrue(!completion.frame.isEmpty && viewport.contains(completion.frame))
        XCTAssertTrue(!replay.frame.isEmpty && viewport.contains(replay.frame) && replay.isHittable)
        try app.performAccessibilityAudit(for: [.hitRegion, .sufficientElementDescription, .textClipped])

        replay.press(forDuration: 0.15)
        wait(app, "shell.play")
        XCTAssertEqual(app.staticTexts["shell.play"].label, "Board 1 of 7")
        for cell in [11, 13] {
            let screw = app.buttons["panel.screw.0.\(cell)"]
            XCTAssertTrue(screw.isEnabled && screw.isHittable)
        }
        XCTAssertEqual(progress.label, "Completed levels: 7")
        capture("legacy-set-replay")
        app.terminate()
        app.launch()
        wait(app, "save.progress")
        XCTAssertEqual(progress.label, "Completed levels: 7")
        XCTAssertTrue(start.wait(for: \.label, toEqual: "Replay board 1", timeout: allowance))
        assertMenuVisible(app, snapshot: "home-replay-one")
        try app.performAccessibilityAudit(for: [.hitRegion, .sufficientElementDescription, .textClipped])
    }

    @MainActor
    private func assertUndoAvailable(_ app: XCUIApplication, beside warning: String? = nil, line: UInt = #line) {
        XCTAssertEqual(app.buttons.matching(identifier: "panel.undo").count, 1, line: line)
        let undo = app.buttons["panel.undo"]
        XCTAssertTrue(undo.isEnabled, line: line)
        guard let warning else { return }
        let viewport = app.windows.firstMatch.frame.intersection(app.scrollViews["shell.scroll"].frame)
        XCTAssertTrue(viewport.contains(app.staticTexts[warning].frame), "\(warning) clipped", line: line)
        let frame = undo.frame
        XCTAssertTrue(viewport.contains(frame), "Undo \(frame) outside \(viewport)", line: line)
        XCTAssertGreaterThanOrEqual(min(frame.width, frame.height), 44, line: line)
        XCTAssertTrue(undo.isHittable, line: line)
    }

    @MainActor
    private func assertMenuVisible(_ app: XCUIApplication, snapshot: String, line: UInt = #line) {
        wait(app, "shell.menu")
        let status = app.staticTexts["save.status"]
        XCTAssertTrue(status.wait(for: \.label, toEqual: "Local data saved", timeout: allowance), line: line)
        capture(snapshot)
        let window = app.windows.firstMatch.frame.insetBy(dx: 0, dy: 44)
        let visible = window.intersection(app.scrollViews["shell.scroll"].frame)
        for id in ["shell.start", "shell.settings"] {
            let button = app.buttons[id]
            XCTAssertTrue(button.exists, id, line: line)
            let frame = button.frame
            XCTAssertTrue(!frame.isEmpty && visible.contains(frame), "\(id) \(frame) outside \(visible)", line: line)
            XCTAssertTrue(button.isEnabled && button.isHittable, id, line: line)
        }
        let instructions = app.staticTexts["shell.menu.instructions"]
        XCTAssertTrue(instructions.exists, line: line)
        if UIDevice.current.userInterfaceIdiom == .phone {
            XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label == %@", "Panel Shift")).count,
                           1, line: line)
            XCTAssertGreaterThanOrEqual(instructions.frame.minY, app.buttons["shell.settings"].frame.maxY, line: line)
        }
    }

    @MainActor
    private func assertPauseVisible(_ app: XCUIApplication, line: UInt = #line) {
        // The tap helper can scroll. Check the opening viewport before using it.
        XCTAssertEqual(app.buttons.matching(identifier: "shell.pause").count, 1, line: line)
        let pause = app.buttons["shell.pause"]
        XCTAssertTrue(pause.isEnabled && pause.isHittable, line: line)
        let frame = pause.frame
        XCTAssertTrue(app.windows.firstMatch.frame.contains(frame), line: line)
        XCTAssertGreaterThanOrEqual(min(frame.width, frame.height), 44, line: line)
        XCTAssertGreaterThanOrEqual(app.buttons["shell.fail"].frame.minY, app.buttons["panel.undo"].frame.maxY, line: line)
    }

    @MainActor
    private func pauseAndResumeMistake(_ app: XCUIApplication, screw: String, snapshot: String) {
        let recovery = app.staticTexts["panel.tip"].label
        XCTAssertTrue(recovery.contains("Undo"))
        assertPauseVisible(app)
        tap(app, "shell.pause")
        wait(app, "shell.paused")
        XCTAssertFalse(app.buttons["shell.pause"].exists)
        XCTAssertFalse(app.buttons["panel.undo"].exists)
        capture(snapshot)
        // Check the scroll viewport before pressing directly. The tap helper
        // could otherwise reveal a clipped action and hide the regression.
        let viewport = app.windows.firstMatch.frame.intersection(app.scrollViews["shell.scroll"].frame)
        let paused = app.staticTexts["shell.paused"].frame
        let resume = app.buttons["shell.resume"]
        let button = resume.frame
        XCTAssertTrue(!paused.isEmpty && viewport.contains(paused), "Paused \(paused) outside \(viewport)")
        XCTAssertTrue(viewport.contains(button), "Resume \(button) outside \(viewport)")
        XCTAssertGreaterThanOrEqual(min(button.width, button.height), 44)
        XCTAssertTrue(resume.isEnabled && resume.isHittable)
        resume.press(forDuration: 0.15)
        wait(app, "shell.play")
        assertPauseVisible(app)
        XCTAssertFalse(app.buttons[screw].exists)
        XCTAssertEqual(app.staticTexts["panel.tip"].label, recovery)
        XCTAssertTrue(app.buttons["panel.undo"].isEnabled)
        capture("\(snapshot)-resumed")
    }

    @MainActor
    private func revealSetting(_ setting: XCUIElement, in form: XCUIElement, app: XCUIApplication,
                               line: UInt = #line) {
        let navigation = app.navigationBars.firstMatch.frame
        let visible = form.frame.intersection(app.windows.firstMatch.frame)
        for _ in 0..<8 {
            if setting.exists, setting.isHittable, visible.contains(setting.frame),
               setting.frame.minY >= navigation.maxY { return }
            let direction: CGFloat = setting.exists && setting.frame.minY < navigation.maxY ? -1 : 1
            let from = form.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55 + direction * 0.15))
            let to = form.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55 - direction * 0.15))
            from.press(forDuration: 0.05, thenDragTo: to)
        }
        XCTFail("Unreachable setting \(setting.identifier) at \(setting.frame) in \(visible)", line: line)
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
        for _ in 0..<10 {
            if button.isHittable { break }
            if button.frame.midY < scroll.frame.midY { scroll.swipeDown() } else { scroll.swipeUp() }
        }
        XCTAssertTrue(button.isHittable, "Unreachable control \(id)")
        button.press(forDuration: 0.15)
    }
}

extension UnscrewTitleUITests {
    @MainActor
    func testAuditPlayAndResultsAtDefaultTextSize() throws {
        try auditPlayAndResults(largeText: false)
    }

    @MainActor
    func testAuditPlayAndResultsAtAccessibilityTextSize() throws {
        try auditPlayAndResults(largeText: true)
    }

    @MainActor
    private func auditPlayAndResults(largeText: Bool) throws {
        let app = begin(largeText ? ["--shell-large-text", "--shell-reduced-motion"] : [])
        XCTAssertFalse(app.buttons["seeded.violation"].exists)
        let undo = app.buttons["panel.undo"]
        XCTAssertTrue(undo.exists && !undo.isEnabled)

        let types = largeText ? XCUIAccessibilityAuditType.all.subtracting(.dynamicType) : .all
        let suffix = largeText ? "AX5" : "default"
        let endBoard = app.buttons["shell.fail"]
        var findings = try audit(app, page: "play-\(suffix)", through: endBoard, types: types)

        tap(app, "panel.screw.0.11")
        tap(app, "shell.pause")
        wait(app, "shell.paused")
        XCTAssertFalse(app.buttons["panel.screw.0.13"].exists)
        findings += try audit(app, page: "pause-\(suffix)", through: app.buttons["shell.menu.back"], types: types)
        tap(app, "shell.resume")
        wait(app, "shell.play")
        XCTAssertFalse(app.buttons["panel.screw.0.11"].exists)
        XCTAssertTrue(undo.isEnabled)
        tap(app, "panel.screw.0.13")

        wait(app, "shell.result.success")
        let status = app.staticTexts["save.status"]
        XCTAssertTrue(status.wait(for: \.label, toEqual: "Local data saved", timeout: allowance))
        let back = app.buttons["shell.result.menu"]
        findings += try audit(app, page: "success-\(suffix)", through: back, types: types)
        tap(app, "shell.result.retry")
        wait(app, "shell.play")
        XCTAssertEqual(app.staticTexts["shell.play"].label, "Board 2 of 7")

        tap(app, "panel.screw.1.18")
        tap(app, "shell.fail")
        let confirm = app.alerts.buttons["End board"]
        XCTAssertTrue(confirm.waitForExistence(timeout: allowance))
        confirm.tap()
        wait(app, "shell.result.failure")
        findings += try audit(app, page: "failure-\(suffix)", through: back, types: types)
        tap(app, "shell.result.retry")
        wait(app, "shell.play")
        XCTAssertEqual(app.staticTexts["shell.play"].label, "Board 2 of 7")
        XCTAssertEqual(app.staticTexts["save.progress"].label, "Completed levels: 1")
        XCTAssertTrue(app.buttons["panel.screw.1.18"].exists)
        XCTAssertTrue(undo.exists && !undo.isEnabled)
        XCTAssertTrue(findings.isEmpty, findings.joined(separator: "\n"))
    }

    private static let materialPickerNames = ["FutureMechanics", "WoodCarpentry", "Twigs&Berries", "SteelMagnolia"]

    private var usesIOS18SettingsAuditTracking: Bool {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        let idiom = UIDevice.current.userInterfaceIdiom
        return (idiom == .pad || idiom == .phone) && version.majorVersion == 18 && version.minorVersion == 0
    }

    @MainActor
    private func visibleMaterialHeights(_ app: XCUIApplication, in form: XCUIElement) -> [CGFloat] {
        let viewport = form.frame.intersection(app.windows.firstMatch.frame)
        let toolbarBottom = app.navigationBars["Materials"].frame.maxY
        let needsScrolling = UIDevice.current.userInterfaceIdiom == .phone
        if needsScrolling {
            let first = form.buttons["settings.material.FutureMechanics"]
            for _ in 0..<8 where !first.exists || first.frame.minY < toolbarBottom {
                form.swipeDown()
            }
        }
        return Self.materialPickerNames.map { name in
            let option = form.buttons["settings.material.\(name)"]
            if needsScrolling { revealSetting(option, in: form, app: app) }
            XCTAssertTrue(option.exists && option.isHittable, name)
            XCTAssertEqual(option.label, name)
            XCTAssertEqual(option.isSelected, name == "FutureMechanics")
            let frame = option.frame
            XCTAssertTrue(viewport.contains(frame) && frame.minY >= toolbarBottom, "\(name) outside \(viewport)")
            XCTAssertGreaterThanOrEqual(frame.height, 44, name)
            return frame.height
        }
    }

    @MainActor
    func testAuditMenuAndSettingsAtDefaultTextSize() throws {
        try auditMenuAndSettings(largeText: false)
    }

    @MainActor
    func testAuditMenuAndSettingsAtAccessibilityTextSize() throws {
        try auditMenuAndSettings(largeText: true)
    }

    @MainActor
    private func auditMenuAndSettings(largeText: Bool) throws {
        let app = launch(largeText ? ["--shell-large-text", "--shell-reduced-motion"] : [])
        wait(app, "shell.menu")
        let status = app.staticTexts["save.status"]
        XCTAssertTrue(status.wait(for: \.label, toEqual: "Local data saved", timeout: allowance))
        XCTAssertFalse(app.buttons["seeded.violation"].exists)

        let types = largeText ? XCUIAccessibilityAuditType.all.subtracting(.dynamicType) : .all
        let suffix = largeText ? "AX5" : "default"
        let settings = app.buttons["shell.settings"]
        let instructions = app.staticTexts["shell.menu.instructions"]
        XCTAssertTrue(instructions.exists && settings.exists)
        let menuEnd = instructions.frame.maxY > settings.frame.maxY ? instructions : settings
        var findings = try audit(app, page: "menu-\(suffix)", through: menuEnd, types: types)

        tap(app, "shell.settings")
        let form = app.collectionViews["settings.form"]
        XCTAssertTrue(form.waitForExistence(timeout: allowance))
        let disclosures = ["settings.storage", "settings.backup", "settings.storage-loss",
                           "settings.export-copy", "settings.export-transfer", "settings.export-retention"]
        let actions = ["settings.materials", "save.export", "save.reset", "save.delete"]
        let required = disclosures.map { (id: $0, element: form.staticTexts[$0]) }
            + actions.map { (id: $0, element: form.buttons[$0]) }
        let title = app.navigationBars["Settings"].staticTexts["Settings"]
        XCTAssertTrue(title.waitForExistence(timeout: allowance))
        XCTAssertTrue(app.navigationBars["Settings"].frame.contains(title.frame))
        let feedback = ["settings.sound", "settings.music", "settings.haptics"].map {
            (id: $0, element: form.switches[$0])
        }
        // The iOS 26 Settings form reproduces S-2 and S-3 even when
        // the AX5 run reads the entire row. Keep these reports in the
        // report and restrict the exceptions to this page and runtime.
        let version = ProcessInfo.processInfo.operatingSystemVersion
        let isPhone = UIDevice.current.userInterfaceIdiom == .phone
        let legacySettings = usesIOS18SettingsAuditTracking
        let checksMaterialScaling = !largeText && isPhone
            && (legacySettings || (version.majorVersion == 26 && version.minorVersion == 5))
        var knownSettingsFindings: [(XCUIAccessibilityAuditType, Set<String>)] =
            version.majorVersion == 26 ? [
                (.contrast, ["Settings", "settings.done", "-"]),
                (.dynamicType, Set(disclosures + ["-", "Local data", "settings.done",
                                                  "Export local data", "Reset progress", "Delete local data"])),
                (.textClipped, ["-", "Export local data", "Reset progress", "Delete local data"]),
            ] : []
        if checksMaterialScaling {
            // Keep this specific native report in the audit log. Check the
            // same one-text button at the largest text size below.
            knownSettingsFindings.append((.dynamicType, ["Materials · Future\u{200B}Mechanics"]))
        }
        if legacySettings {
            let localDataActions: Set<String> = ["Delete local data", "Export local data", "Reset progress"]
            if largeText && isPhone {
                knownSettingsFindings.append((.textClipped, localDataActions))
            } else if !largeText {
                var labels = Set(disclosures + ["settings.done"])
                if !isPhone {
                    labels.remove("settings.storage")
                    labels.formUnion(localDataActions)
                }
                knownSettingsFindings.append((.dynamicType, labels))
            }
        }
        findings += try audit(app, page: "settings-\(suffix)", through: form.buttons["save.delete"], types: types,
                              scrolling: form, from: form.switches["settings.sound"], revealing: feedback + required,
                              tracking: knownSettingsFindings,
                              trackingUnassigned: legacySettings && largeText ? [.contrast] : [])

        let materials = form.buttons["settings.materials"]
        for _ in 0..<8 where !materials.exists { form.swipeDown() }
        revealSetting(materials, in: form, app: app)
        XCTAssertEqual(materials.label, "Materials")
        XCTAssertEqual(materials.value as? String, "FutureMechanics")
        let summaryHeight = materials.frame.height
        capture("materials-summary-\(suffix)")
        materials.press(forDuration: 0.15)
        let materialsForm = app.collectionViews["settings.materials-form"]
        XCTAssertTrue(materialsForm.waitForExistence(timeout: allowance))
        let selected = materialsForm.buttons["settings.material.FutureMechanics"]
        XCTAssertTrue(selected.exists && selected.isSelected)
        let legacyHeights = legacySettings ? visibleMaterialHeights(app, in: materialsForm) : []
        var legacyPickerReports: [XCUIAccessibilityAuditType] = []
        if legacySettings {
            legacyPickerReports = largeText ? [.textClipped] : [.textClipped, .dynamicType]
        }
        findings += try audit(app, page: "materials-\(suffix)",
                              through: materialsForm.buttons["settings.material.SteelMagnolia"], types: types,
                              scrolling: materialsForm, from: selected,
                              trackingUnassigned: legacyPickerReports)

        app.navigationBars["Materials"].buttons.firstMatch.tap()
        let done = app.buttons["settings.done"]
        XCTAssertTrue(done.isHittable)
        done.tap()
        XCTAssertTrue(form.waitForNonExistence(timeout: allowance))
        wait(app, "shell.menu")
        XCTAssertTrue(findings.isEmpty, findings.joined(separator: "\n"))

        if checksMaterialScaling || (legacySettings && !largeText) {
            app.terminate()
            let largerApp = launch(["--shell-large-text", "--shell-reduced-motion"])
            wait(largerApp, "shell.menu")
            tap(largerApp, "shell.settings")
            let largerForm = largerApp.collectionViews["settings.form"]
            XCTAssertTrue(largerForm.waitForExistence(timeout: allowance))
            let largerSummary = largerForm.buttons["settings.materials"]
            revealSetting(largerSummary, in: largerForm, app: largerApp)
            XCTAssertEqual(largerSummary.label, "Materials")
            XCTAssertEqual(largerSummary.value as? String, "FutureMechanics")
            if checksMaterialScaling {
                XCTAssertGreaterThanOrEqual(summaryHeight, 44)
                let largerHeight = largerSummary.frame.height
                XCTAssertGreaterThanOrEqual(largerHeight, summaryHeight * 1.5,
                    "Materials summary should grow at AX5. Default \(summaryHeight)pt, AX5 \(largerHeight)pt")
                print("Materials summary height: default \(summaryHeight)pt, AX5 \(largerHeight)pt")
                capture("materials-summary-AX5-scaling")
            }
            if legacySettings {
                largerSummary.press(forDuration: 0.15)
                let largerPicker = largerApp.collectionViews["settings.materials-form"]
                XCTAssertTrue(largerPicker.waitForExistence(timeout: allowance))
                let largerHeights = visibleMaterialHeights(largerApp, in: largerPicker)
                for (name, heights) in zip(Self.materialPickerNames, zip(legacyHeights, largerHeights)) {
                    XCTAssertGreaterThanOrEqual(heights.1, heights.0 * 1.25,
                        "\(name) should grow at AX5. Default \(heights.0)pt, AX5 \(heights.1)pt")
                }
                capture("materials-picker-ios18-AX5-scaling")
            }
        }
    }

    @MainActor
    func testAuditGateFailsOnASeededViolation() throws {
        let app = launch(["--ui-test-seed-accessibility-violation"])
        wait(app, "shell.menu")
        let seed = app.buttons["seeded.violation"]
        XCTAssertTrue(seed.waitForExistence(timeout: allowance))
        let findings = try audit(app, page: "menu-seeded", through: seed, types: .all)
        XCTAssertTrue(findings.contains { $0.hasPrefix("seeded.violation, audit ") },
                      "The audit did not report the seeded control: \(findings)")
    }

    @MainActor
    func testAuditFullRackAtDefaultTextSize() throws {
        try auditFullRack(largeText: false)
    }

    @MainActor
    func testAuditFullRackAtAccessibilityTextSize() throws {
        try auditFullRack(largeText: true)
    }

    @MainActor
    private func auditFullRack(largeText: Bool) throws {
        let arguments = largeText ? ["--shell-large-text", "--shell-reduced-motion"] : []
        let app = begin(arguments)
        XCTAssertFalse(app.buttons["seeded.violation"].exists)
        tap(app, "panel.screw.0.11")
        tap(app, "panel.screw.0.13")
        wait(app, "shell.result.success")
        tap(app, "shell.result.retry")
        wait(app, "shell.play")
        tap(app, "panel.screw.0.10")
        tap(app, "panel.screw.1.18")
        wait(app, "panel.blocked")
        let rack = app.descendants(matching: .any)["panel.rack"]
        XCTAssertEqual(rack.value as? String, "2 of 2 holes filled. Bar, Plus")
        XCTAssertFalse(app.buttons["panel.screw.1.8"].isEnabled)
        assertUndoAvailable(app)

        // The AX5 override pins the size, so let the default run test
        // Dynamic Type scaling. Check clipping and the other audits in both.
        let types = largeText ? XCUIAccessibilityAuditType.all.subtracting(.dynamicType) : .all
        let page = largeText ? "full-rack-AX5" : "full-rack-default"
        let findings = try audit(app, page: page, through: app.buttons["shell.fail"], types: types)
        for (panel, name, visibility) in [(0, "Bar", "1 covered"), (1, "Plus", "All visible")] {
            let entry = app.descendants(matching: .any)["panel.legend.\(panel)"]
            XCTAssertTrue(entry.exists, "Missing \(name) legend entry")
            XCTAssertTrue(entry.label.contains("\(name) panel") && entry.label.contains("1 left")
                          && entry.label.contains(visibility), entry.label)
        }

        tap(app, "panel.undo")
        XCTAssertFalse(app.staticTexts["panel.blocked"].exists)
        XCTAssertEqual(rack.value as? String, "1 of 2 holes filled. Bar")
        XCTAssertTrue(app.buttons["panel.screw.1.8"].isEnabled)
        XCTAssertTrue(findings.isEmpty, findings.joined(separator: "\n"))
    }

    @MainActor
    private func audit(_ app: XCUIApplication, page: String, through last: XCUIElement,
                       types: XCUIAccessibilityAuditType, scrolling: XCUIElement? = nil,
                       from first: XCUIElement? = nil,
                       revealing required: [(id: String, element: XCUIElement)] = [],
                       tracking known: [(XCUIAccessibilityAuditType, Set<String>)] = [],
                       trackingUnassigned: [XCUIAccessibilityAuditType] = []) throws -> [String] {
        let scroll = scrolling ?? app.scrollViews["shell.scroll"]
        let opening = first ?? app.staticTexts["Panel Shift"].firstMatch
        let navigation = app.navigationBars.firstMatch
        func visibleFrame() -> CGRect {
            let visible = scroll.frame.intersection(app.windows.firstMatch.frame)
            guard scrolling != nil, navigation.exists else { return visible }
            let top = max(visible.minY, navigation.frame.maxY)
            return CGRect(x: visible.minX, y: top, width: visible.width, height: max(0, visible.maxY - top))
        }
        func openingVisible() -> Bool {
            guard opening.exists else { return false }
            let frame = opening.frame
            return opening.isHittable && !frame.isEmpty && visibleFrame().contains(frame)
        }
        for _ in 0..<8 where !openingVisible() {
            scroll.swipeDown()
        }
        XCTAssertTrue(openingVisible(), "\(page): missing first viewport")
        capture("audit-\(page)-opening")

        var log: [String] = []
        var findings: Set<String> = []
        var tracked: Set<String> = []
        var unseen = required
        var revisited: Set<String> = []
        var reachedLast = false
        let passLimit = scrolling == nil ? 12 : 20
        for pass in 0..<passLimit {
            let window = app.windows.firstMatch.frame
            let viewport = visibleFrame()
            let lastFrame = last.exists ? last.frame : .null
            let navigationFrame = scrolling != nil && navigation.exists ? navigation.frame : .null
            let navigationTitle = navigationFrame.isNull ? "" : navigation.identifier
            let lastVisible = !lastFrame.isEmpty && last.isHittable && viewport.contains(lastFrame)
            reachedLast = reachedLast || lastVisible
            log.append("pass \(pass) viewport \(viewport), last control \(lastFrame), reached \(lastVisible)")
            if page == "settings-default", lastVisible, viewport.width >= 800, viewport.height >= 900 {
                // On the full-size iPad sheet Music could end up underneath
                // the toolbar, outside the contrast audit's visible area.
                for target in required where target.id == "settings.music" || target.id == "settings.sound" {
                    let control = target.element
                    XCTAssertTrue(control.exists && control.isHittable && viewport.contains(control.frame),
                                  "\(target.id) \(control.frame) outside \(viewport)")
                    log.append("pass \(pass) \(target.id) \(control.frame), navigation \(navigationFrame)")
                }
                capture("audit-settings-default-music-\(pass)")
            }
            var advance = scroll.frame.height * 0.38
            unseen = unseen.filter { target in
                guard target.element.exists else { return true }
                let frame = target.element.frame
                if !frame.isEmpty && viewport.contains(frame) && target.element.isHittable {
                    log.append("pass \(pass) fully visible \(target.id) \(frame)")
                    return false
                }
                // Center an incoming row if a normal step could cut off
                // its opening lines before it is ever fully visible.
                if viewport.contains(CGPoint(x: frame.midX, y: frame.minY)) && frame.height <= viewport.height
                    && frame.maxY > viewport.maxY {
                    advance = min(advance, max(32, frame.midY - viewport.midY))
                }
                return true
            }

            func inspect(attempt: Int) throws -> Set<String> {
                var results: Set<String> = []
                try app.performAccessibilityAudit(for: types) { issue in
                    let id = issue.element.map { $0.identifier.isEmpty ? $0.label : $0.identifier } ?? "-"
                    let frame = issue.element?.frame ?? .null
                    let description = "\(id), audit \(issue.auditType.rawValue): \(issue.compactDescription)"
                    log.append("pass \(pass).\(attempt) \(description), frame \(frame), viewport \(viewport): "
                               + issue.detailedDescription)
                    if !frame.isEmpty {
                        // Only defer a finding if vertical scrolling can
                        // bring the entire element into the viewport.
                        let inNavigationBar = navigationFrame.contains(frame)
                            && (id == navigationTitle || id == "settings.done" || id == "BackButton")
                        if !inNavigationBar
                            && frame.minX >= viewport.minX && frame.maxX <= viewport.maxX
                            && frame.height <= viewport.height
                            && (frame.minY < viewport.minY || frame.maxY > viewport.maxY) {
                            return true
                        }
                        if scrolling == nil && pass > 0 && issue.auditType == .contrast && frame.maxY < window.minY + 120 {
                            return true
                        }
                    }
                    results.insert(description)
                    if known.contains(where: { $0.0 == issue.auditType && $0.1.contains(id) })
                        || (issue.element == nil && trackingUnassigned.contains(issue.auditType)) {
                        tracked.insert(description)
                    }
                    return true
                }
                return results
            }

            let first = try inspect(attempt: 0)
            if !first.isEmpty {
                Thread.sleep(forTimeInterval: 1)
                let repeated = try inspect(attempt: 1)
                let persistent = first.intersection(repeated)
                if !persistent.isEmpty { capture("audit-\(page)-finding-\(pass)") }
                findings.formUnion(persistent)
            }
            if reachedLast {
                guard let target = unseen.first, revisited.insert(target.id).inserted else { break }
                // A tall row can straddle the edge of successive viewports.
                // Return to the opening before finding it in the lazy form.
                for _ in 0..<8 where !openingVisible() {
                    scroll.swipeDown()
                }
                revealSetting(target.element, in: scroll, app: app)
                log.append("revisiting \(target.id) for an audit in full view")
                continue
            }
            // Keep successive viewports overlapping so that a control cut
            // by one scroll edge is available in full on another pass.
            let lower = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.75))
            let upper = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.75 - advance / scroll.frame.height))
            lower.press(forDuration: 0.05, thenDragTo: upper, withVelocity: .slow, thenHoldForDuration: 0.2)
        }
        let orderedFindings = findings.sorted()
        let markedFindings = orderedFindings.map { tracked.contains($0) ? "Tracked: \($0)" : $0 }
        let attachments = [
            ("audit-log-\(page).txt", log.joined(separator: "\n")),
            ("audit-findings-\(page).txt", markedFindings.isEmpty ? "No findings" : markedFindings.joined(separator: "\n")),
        ]
        for (name, contents) in attachments {
            let report = XCTAttachment(string: contents)
            report.name = name
            report.lifetime = .keepAlways
            add(report)
        }
        for entry in log { print("AUDIT \(page) \(entry)") }
        capture("audit-\(page)")
        XCTAssertTrue(reachedLast, "\(page): audit never reached the last control")
        XCTAssertTrue(unseen.isEmpty, "\(page): these rows never fit in the viewport: \(unseen.map(\.id).sorted())")
        return orderedFindings.filter { !tracked.contains($0) }
    }

    @MainActor
    func testRotateWhileUncoveringBar() throws {
        let app = launch([])
        let scroll = app.scrollViews["shell.scroll"]
        let rack = app.descendants(matching: .any)["panel.rack"]
        let layout = app.otherElements["panel.layout"]
        let bar = app.buttons["panel.screw.0.13"]
        let lastPlus = app.buttons["panel.screw.1.8"]
        func viewport() -> CGRect {
            scroll.frame.intersection(app.windows.firstMatch.frame.insetBy(dx: 0, dy: 44))
        }
        func rotate(landscape: Bool) {
            XCUIDevice.shared.orientation = landscape ? .landscapeLeft : .portrait
            let changed = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
                let frame = app.windows.firstMatch.frame
                return !frame.isEmpty && (landscape ? frame.width > frame.height : frame.height > frame.width)
            }, object: app)
            XCTAssertEqual(XCTWaiter.wait(for: [changed], timeout: allowance), .completed)
        }
        func reveal(_ element: XCUIElement, alongside other: XCUIElement? = nil) {
            XCTAssertTrue(element.waitForExistence(timeout: allowance))
            if let other { XCTAssertTrue(other.waitForExistence(timeout: allowance)) }
            let visible = viewport()
            func combinedFrame() -> CGRect {
                let frame = element.frame
                return other.map { frame.union($0.frame.insetBy(dx: -10, dy: -10)) } ?? frame
            }
            let initial = combinedFrame()
            XCTAssertLessThanOrEqual(initial.height, visible.height,
                                     "Requested content \(initial) is taller than the viewport \(visible)")
            for _ in 0..<10 {
                let frame = combinedFrame()
                if !frame.isEmpty && visible.contains(frame) { return }
                let shift = frame.maxY > visible.maxY ? frame.maxY - visible.maxY : frame.minY - visible.minY
                // A near-edge correction still needs enough travel to scroll.
                let fraction = min(0.4, max(28, abs(shift) + 8) / scroll.frame.height)
                let offset = (shift > 0 ? fraction : -fraction) / 2
                let from = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5 + offset))
                let to = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5 - offset))
                from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.2)
            }
            let final = combinedFrame()
            XCTAssertTrue(!final.isEmpty && visible.contains(final), "\(element.identifier) \(final) outside \(visible)")
        }
        func press(_ id: String) {
            let button = app.buttons[id]
            reveal(button)
            XCTAssertTrue(button.isEnabled && button.isHittable, id)
            button.press(forDuration: 0.15)
        }

        press("shell.start")
        wait(app, "shell.play")
        press("panel.screw.0.11")
        press("panel.screw.0.13")
        wait(app, "shell.result.success")
        press("shell.result.retry")
        wait(app, "shell.play")
        XCTAssertEqual(app.staticTexts["shell.play"].label, "Board 2 of 7")
        press("panel.screw.1.18")
        let parked = try XCTUnwrap(rack.value as? String)
        let covered = try XCTUnwrap(layout.value as? String)
        XCTAssertEqual(parked, "1 of 2 holes filled. Plus")
        XCTAssertTrue(covered.contains("Bar panel, 2 screws left, 1 covered"))
        func checkParked(_ name: String, landscape: Bool = false) {
            reveal(rack, alongside: landscape ? layout : nil)
            XCTAssertEqual(rack.value as? String, parked)
            XCTAssertEqual(layout.value as? String, covered)
            XCTAssertFalse(bar.exists)
            XCTAssertFalse(app.buttons["panel.screw.1.18"].exists)
            XCTAssertTrue(lastPlus.exists)
            XCTAssertEqual(app.buttons.matching(identifier: "panel.undo").count, 1)
            XCTAssertTrue(app.buttons["panel.undo"].isEnabled)
            capture(name)
        }
        checkParked("rotation-portrait-parked")
        rotate(landscape: true)
        checkParked("rotation-landscape-parked", landscape: true)
        let visible = viewport()
        for target in [app.buttons["panel.screw.0.10"], lastPlus] {
            XCTAssertTrue(target.isEnabled && target.isHittable && visible.contains(target.frame))
            XCTAssertGreaterThanOrEqual(min(target.frame.width, target.frame.height), 44)
        }
        lastPlus.press(forDuration: 0.15)
        reveal(rack, alongside: layout)
        XCTAssertTrue(bar.isEnabled && bar.isHittable && viewport().contains(bar.frame))
        XCTAssertGreaterThanOrEqual(min(bar.frame.width, bar.frame.height), 44)
        XCTAssertEqual(bar.value as? String, "2 screws left, 0 covered")
        XCTAssertTrue((rack.value as? String)?.hasPrefix("0 of 2 holes filled") == true)
        capture("rotation-landscape-reveal")
        rotate(landscape: false)
        XCTAssertTrue(bar.exists)
        press("panel.undo")
        checkParked("rotation-portrait-restored")
    }
}
