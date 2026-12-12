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
        XCTAssertEqual(catalog.levels.count, 6)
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
        }
        XCTAssertEqual(catalog.nextLevel(after: progress, following: "level-06").id, "level-01")
        XCTAssertEqual(catalog.nextLevel(after: progress, following: "level-01").id, "level-02")
    }

    func testSolidPanelCoversScrewUntilLastFastenerLeaves() throws {
        var game = PanelGame(level: try BundledContent.load().levels[1])
        let hidden = Screw(panel: 0, cell: 13)
        XCTAssertFalse(game.remove(hidden))
        XCTAssertTrue(game.remove(Screw(panel: 1, cell: 8)))
        XCTAssertFalse(game.remove(hidden))
        XCTAssertTrue(game.remove(Screw(panel: 1, cell: 18)))
        XCTAssertTrue(game.parked.isEmpty)
        XCTAssertTrue(game.remove(hidden))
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

    func testStaleInputAfterUncoverCannotTakeNewScrewInSameCell() throws {
        var game = PanelGame(level: try BundledContent.load().levels[4])
        let stale = Screw(panel: 3, cell: 12)
        for cell in [10, 14, 12] { XCTAssertTrue(game.remove(Screw(panel: 3, cell: cell))) }
        XCTAssertFalse(game.remove(stale))
        XCTAssertTrue(game.remove(Screw(panel: 0, cell: 12)))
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
