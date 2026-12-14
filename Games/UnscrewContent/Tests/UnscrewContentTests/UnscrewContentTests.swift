@testable import UnscrewContent
import Foundation
import GameCore
import XCTest

final class UnscrewContentTests: XCTestCase {
    private func load(changing path: String, _ change: (inout [String: Any]) -> Void) throws -> UnscrewContentCatalog {
        let root = try BundledContent.resourceDirectory()
        return try BundledContent.load { name in
            let data = try Data(contentsOf: root.appendingPathComponent(name))
            guard name == path else { return data }
            var json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
            change(&json)
            return try JSONSerialization.data(withJSONObject: json)
        }
    }

    func testAllSolutionsAndUndoRestoreExactStates() throws {
        let catalog = try BundledContent.load()
        XCTAssertEqual(catalog.envelope.titleID, "unscrew")
        XCTAssertEqual(catalog.levels.map(\.id),
                       ["level-01", "level-02", "level-03", "level-04", "level-05", "level-05b", "level-06"])
        var progress = SaveProgress()
        for level in catalog.levels {
            XCTAssertEqual(catalog.nextLevel(after: progress).id, level.id)
            var game = PanelGame(level: level)
            for cell in level.payload.solution {
                let before = game
                let screw = try XCTUnwrap(game.exposed.first { $0.cell == cell })
                XCTAssertTrue(game.remove(screw))
                XCTAssertFalse(game.remove(screw), "duplicate input")
                if game.outcome != .cleared {
                    XCTAssertTrue(game.undo())
                    XCTAssertEqual(game, before)
                    XCTAssertTrue(game.remove(screw))
                }
            }
            XCTAssertEqual(game.outcome, .cleared)
            XCTAssertTrue(game.parked.isEmpty)
            XCTAssertFalse(game.undo())
            _ = progress.recordCompletion(levelID: level.id, unlocks: level.payload.nextLevelIDs)
            if level.id == "level-05" {
                XCTAssertTrue(progress.unlockedLevels.contains("level-05b"))
                XCTAssertFalse(progress.unlockedLevels.contains("level-06"))
            }
        }
        XCTAssertEqual(catalog.nextLevel(after: progress, following: "level-06").id, "level-01")
        XCTAssertEqual(catalog.nextLevel(after: progress, following: "level-01").id, "level-02")
    }

    func testOriginalSavesKeepFinalBoardProgressAndFindTheBridge() throws {
        let catalog = try BundledContent.load()
        // The original fifth board unlocked the final board directly.
        let original = ["level-01", "level-02", "level-03", "level-04", "level-05", "level-06"]
        for count in [5, 6] {
            let completed = Array(original.prefix(count))
            let unlocked = Array(original.dropFirst())
            var saved = SaveProgress(completedLevels: completed, unlockedLevels: unlocked)
            let bridge = catalog.nextLevel(after: saved)
            XCTAssertEqual(bridge.id, "level-05b")
            XCTAssertTrue(saved.recordCompletion(levelID: bridge.id, unlocks: bridge.payload.nextLevelIDs))
            XCTAssertEqual(saved.completedLevels, (completed + ["level-05b"]).sorted())
            XCTAssertEqual(saved.unlockedLevels, unlocked)
            let last = catalog.nextLevel(after: saved, following: bridge.id)
            XCTAssertEqual(last.id, "level-06")
            XCTAssertEqual(saved.recordCompletion(levelID: last.id, unlocks: last.payload.nextLevelIDs), count == 5)
            XCTAssertEqual(catalog.nextLevel(after: saved, following: last.id).id, "level-01")
        }
    }

    func testCoveredCountsSurvivePartialRemovalReleaseAndUndo() throws {
        let level = try XCTUnwrap(BundledContent.load().levels.first { $0.id == "level-06" })
        var game = PanelGame(level: level)
        let initial = game.panelCounts
        XCTAssertEqual(initial.map(\.panel), [5, 4, 3, 2, 1, 0])
        XCTAssertEqual(initial.map(\.left), [3, 3, 3, 3, 2, 3])
        XCTAssertEqual(initial.map(\.covered), [0, 1, 1, 2, 2, 2])
        XCTAssertTrue(game.remove(Screw(panel: 5, cell: 10)))
        XCTAssertEqual(game.panelCounts[0], .init(panel: 5, left: 2, covered: 0))
        XCTAssertEqual(game.panelCounts.dropFirst(), initial.dropFirst())
        XCTAssertTrue(game.remove(Screw(panel: 5, cell: 12)))
        let lastScrew = game.panelCounts
        XCTAssertEqual(lastScrew.map(\.covered), [0, 2, 0, 2, 2, 2])
        XCTAssertEqual(game.screwsRevealedByLastMove, [Screw(panel: 3, cell: 10)])
        XCTAssertTrue(game.remove(Screw(panel: 5, cell: 14)))
        XCTAssertEqual(game.panelCounts.map(\.panel), [4, 3, 2, 1, 0])
        XCTAssertEqual(game.panelCounts.map(\.covered), [0, 0, 2, 2, 2])
        XCTAssertEqual(game.screwsRevealedByLastMove, [Screw(panel: 4, cell: 14), Screw(panel: 4, cell: 24)])
        XCTAssertTrue(game.undo())
        XCTAssertEqual(game.panelCounts, lastScrew)
        XCTAssertTrue(game.undo())
        XCTAssertTrue(game.undo())
        XCTAssertEqual(game.panelCounts, initial)
    }

    func testTopAnchorHoldsCoverUntilItIsRemoved() throws {
        var game = PanelGame(level: try BundledContent.load().levels[1])
        let hidden = Screw(panel: 0, cell: 13)
        XCTAssertFalse(game.remove(hidden))
        XCTAssertTrue(game.remove(Screw(panel: 1, cell: 18)))
        XCTAssertNil(game.hinge(for: 1))
        XCTAssertFalse(game.remove(hidden))
        XCTAssertTrue(game.remove(Screw(panel: 1, cell: 8)))
        XCTAssertTrue(game.parked.isEmpty)
        XCTAssertTrue(game.remove(hidden))
    }

    func testBottomAnchorSwingsAndRevealsBeforeThePanelFalls() throws {
        var game = PanelGame(level: try BundledContent.load().levels[1])
        let initial = game
        let top = Screw(panel: 1, cell: 8)
        let pivot = Screw(panel: 1, cell: 18)
        let revealed = Screw(panel: 0, cell: 13)

        XCTAssertTrue(game.remove(top))
        XCTAssertEqual(game.hinge(for: 1)?.pivot, pivot.cell)
        XCTAssertEqual(game.hinge(for: 1)?.angleDegrees, 180)
        XCTAssertEqual(game.remaining, [0, 1])
        XCTAssertEqual(game.parked, [top])
        XCTAssertEqual(game.screwsRevealedByLastMove, [revealed])
        XCTAssertTrue(game.exposed.contains(pivot))

        let hanging = game
        XCTAssertTrue(game.remove(revealed))
        XCTAssertEqual(game.outcome, .blocked)
        XCTAssertTrue(game.undo())
        XCTAssertEqual(game, hanging)
        XCTAssertTrue(game.undo())
        XCTAssertEqual(game, initial)

        XCTAssertTrue(game.remove(top))
        XCTAssertTrue(game.remove(pivot))
        XCTAssertEqual(game.remaining, [0])
        XCTAssertNil(game.hinge(for: 1))
        XCTAssertTrue(game.parked.isEmpty)
    }

    func testFirstBoardHingesInEitherDirectionWithinStableRows() throws {
        let level = try BundledContent.load().levels[0]
        for (removed, pivot, angle) in [(11, 13, -90.0), (13, 11, 90.0)] {
            var game = PanelGame(level: level)
            XCTAssertEqual(game.possibleOccupiedRows, 2...4)
            XCTAssertTrue(game.remove(Screw(panel: 0, cell: removed)))
            XCTAssertEqual(game.hinge(for: 0)?.pivot, pivot)
            XCTAssertEqual(game.hinge(for: 0)?.angleDegrees, angle)
            XCTAssertEqual(game.exposed, [Screw(panel: 0, cell: pivot)])
            XCTAssertEqual(game.possibleOccupiedRows, 2...4)
        }
    }

    func testSameLayerContactStopsTheHingeAndDeflectsTheRelease() throws {
        let level = try XCTUnwrap(BundledContent.load().levels.first { $0.id == "level-03" })
        var game = PanelGame(level: level)
        let opening = game
        let bar = Screw(panel: 0, cell: 5)
        let pivot = Screw(panel: 0, cell: 8)
        XCTAssertTrue(game.remove(bar))
        let hinge = try XCTUnwrap(game.hinge(for: 0))
        XCTAssertEqual(hinge.pivot, pivot.cell)
        XCTAssertTrue(hinge.isRestingOnPanel)
        XCTAssertTrue((-30 ... -15).contains(hinge.angleDegrees))
        XCTAssertEqual(hinge.overshootDegrees, 0)
        let impact = try XCTUnwrap(game.fallContact(for: 0))
        XCTAssertLessThan(impact.distance, 0.15, "The released Bar immediately hits the Plus")
        XCTAssertTrue(game.exposed.contains(pivot))

        let resting = game
        XCTAssertTrue(game.remove(pivot))
        XCTAssertTrue(game.parked.isEmpty)
        XCTAssertNil(game.hinge(for: 0))
        XCTAssertTrue(game.undo())
        XCTAssertEqual(game, resting)
        XCTAssertEqual(game.hinge(for: 0), hinge)
        XCTAssertTrue(game.undo())
        XCTAssertEqual(game, opening)
    }

    func testADeeperPanelDoesNotStopASwingAcrossAnAuthoredOverlap() throws {
        var game = PanelGame(level: try BundledContent.load().levels[1])
        XCTAssertTrue(game.remove(Screw(panel: 1, cell: 8)))
        let hinge = try XCTUnwrap(game.hinge(for: 1))
        XCTAssertFalse(hinge.isRestingOnPanel)
        XCTAssertEqual(hinge.angleDegrees, 180)
        XCTAssertGreaterThan(hinge.overshootDegrees, 0)
        XCTAssertNil(game.fallContact(for: 1))
    }

    func testMovingASupportLetsARestingPanelSwingFarther() throws {
        let level = try XCTUnwrap(BundledContent.load().levels.last)
        var game = PanelGame(level: level)
        for (panel, cells) in [(5, [10, 12, 14]), (3, [0, 10, 20]), (0, [0, 2])] {
            for cell in cells { XCTAssertTrue(game.remove(Screw(panel: panel, cell: cell))) }
        }
        let checkpoint = game
        let stopped = try XCTUnwrap(game.hinge(for: 0))
        XCTAssertTrue(stopped.isRestingOnPanel)
        XCTAssertNil(game.hinge(for: 1))

        XCTAssertTrue(game.remove(Screw(panel: 1, cell: 10)))
        let advanced = try XCTUnwrap(game.hinge(for: 0))
        XCTAssertLessThan(advanced.angleDegrees, stopped.angleDegrees)
        XCTAssertTrue(advanced.isRestingOnPanel)
        XCTAssertTrue(game.undo())
        XCTAssertEqual(game, checkpoint)
    }

    func testCoupledSwingsShareOneTimelineAndReverseOnUndo() throws {
        var game = PanelGame(level: try BundledContent.load().levels[2])
        XCTAssertTrue(game.remove(Screw(panel: 0, cell: 8)))
        let checkpoint = game
        let barStart = try XCTUnwrap(game.hinge(for: 0)?.angleDegrees)
        XCTAssertTrue(game.remove(Screw(panel: 1, cell: 16)))
        let bar = try XCTUnwrap(game.coupledSwing(for: 0))
        let plus = try XCTUnwrap(game.coupledSwing(for: 1))
        XCTAssertEqual(bar.angles.count, plus.angles.count)
        XCTAssertLessThan(bar.angle(for: (barStart + 90) / 2), (barStart + 90) / 2)
        XCTAssertEqual(plus.angle(for: -90), -90)
        XCTAssertTrue(game.undo())
        XCTAssertEqual(game, checkpoint)
        XCTAssertEqual(game.coupledSwing(for: 0)?.angles, Array(bar.angles.reversed()))
    }

    func testFillingRackWithUnrelatedScrewsCanBeUndone() throws {
        var game = PanelGame(level: try BundledContent.load().levels[2])
        XCTAssertFalse(game.undo())
        XCTAssertTrue(game.remove(Screw(panel: 0, cell: 5)))
        let checkpoint = game
        XCTAssertTrue(game.remove(Screw(panel: 1, cell: 16)))
        XCTAssertEqual(game.outcome, .blocked)
        XCTAssertFalse(game.remove(Screw(panel: 0, cell: 8)))
        XCTAssertTrue(game.undo())
        XCTAssertEqual(game, checkpoint)
        XCTAssertTrue(game.remove(Screw(panel: 0, cell: 8)))
        XCTAssertEqual(game.remaining, [1])
    }

    func testRecoveryUndoCountDependsOnMoveOrder() throws {
        let level = try XCTUnwrap(BundledContent.load().levels.first { $0.id == "level-04" })
        var afterTriangle = PanelGame(level: level)
        for cell in [2, 22] { XCTAssertTrue(afterTriangle.remove(Screw(panel: 2, cell: cell))) }

        let bar5 = Screw(panel: 0, cell: 5)
        let bar7 = Screw(panel: 0, cell: 7)
        let plus15 = Screw(panel: 1, cell: 15)
        var mixed = afterTriangle
        for screw in [bar5, plus15, bar7] { XCTAssertTrue(mixed.remove(screw)) }
        let filledRack = Set(mixed.parked)
        XCTAssertEqual(mixed.recoveryUndoCount, 2)
        for expected in [1, 0] {
            XCTAssertTrue(mixed.undo())
            XCTAssertEqual(mixed.recoveryUndoCount, expected)
        }

        var barFirst = afterTriangle
        for screw in [bar5, bar7, plus15] { XCTAssertTrue(barFirst.remove(screw)) }
        XCTAssertEqual(Set(barFirst.parked), filledRack)
        XCTAssertEqual(barFirst.recoveryUndoCount, 1)
    }

    func testStaleInputAfterUncoverCannotTakeNewScrewInSameCell() throws {
        var game = PanelGame(level: try BundledContent.load().levels[4])
        let stale = Screw(panel: 3, cell: 12)
        let revealed = Screw(panel: 0, cell: 12)
        for cell in [10, 14] { XCTAssertTrue(game.remove(Screw(panel: 3, cell: cell))) }
        XCTAssertNil(game.hinge(for: 3))
        XCTAssertTrue(game.screwsRevealedByLastMove.isEmpty)
        XCTAssertTrue(game.remove(stale))
        XCTAssertEqual(game.screwsRevealedByLastMove, [revealed])
        XCTAssertFalse(game.remove(stale))
        XCTAssertEqual(game.screwsRevealedByLastMove, [revealed])
        XCTAssertTrue(game.remove(revealed))
        XCTAssertTrue(game.screwsRevealedByLastMove.isEmpty)
        XCTAssertTrue(game.undo())
        XCTAssertEqual(game.screwsRevealedByLastMove, [revealed])
        XCTAssertTrue(game.undo())
        XCTAssertTrue(game.screwsRevealedByLastMove.isEmpty)
    }

    func testRejectsForeignCatalogDuplicateIDAndMissingAsset() throws {
        XCTAssertThrowsError(try load(changing: "catalog.json") { $0["titleID"] = "elsewhere" })
        XCTAssertThrowsError(try load(changing: "catalog.json") { $0["assets"] = ["missing.png"] })
        XCTAssertThrowsError(try load(changing: "catalog.json") { catalog in
            var levels = catalog["levels"] as! [[String: String]]
            levels[1]["id"] = "level-01"
            catalog["levels"] = levels
        }) { XCTAssertTrue($0.localizedDescription.contains("duplicate level ID")) }
    }

    func testRejectsMalformedGeometryUnlocksAndInvalidClears() {
        func reject(_ key: String, _ value: Any, _ message: String, line: UInt = #line) {
            XCTAssertThrowsError(try load(changing: "Levels/level-02.json") { level in
                var payload = level["payload"] as! [String: Any]
                payload[key] = value
                level["payload"] = payload
            }, line: line) { XCTAssertTrue($0.localizedDescription.contains(message), "\($0)", line: line) }
        }
        reject("holes", 1, "holes")
        reject("nextLevelIDs", ["level-01"], "unlock")
        for cells in [[10, 13, 13], [0, 6], [-1, 0], [1, 25], [0, 1, 10], [0, Int.max]] {
            reject("panels", [["layer": 0, "screws": cells]], "distinct screws")
        }
        reject("panels", [["layer": 0, "screws": [10, 13]], ["layer": 0, "screws": [8, 18]]], "overlap")
        reject("panels", [["layer": 0, "screws": [10, 13]], ["layer": 1, "screws": [0, 4]]], "support")
        reject("solution", [13, 10, 8, 18], "illegal solution")
        reject("solution", [10, 8, 18, 13], "illegal solution")
        reject("solution", [8, 18], "leaves panels")
        reject("solution", [8, 18, 10, 13, 13], "illegal solution")
    }
}
