import UnscrewContent
import XCTest

/// A clearing sequence proves that one route works. Explore the alternatives
/// separately so a content change also shows which opening moves require undo.
final class PanelChoiceTests: XCTestCase {
    func testOpeningChoicesAndRecovery() throws {
        for level in try BundledContent.load().levels {
            let start = PanelGame(level: level)
            // Parking order changes how the rack looks, never the legal moves.
            var canClear = [Set<Screw>: Bool]()
            var full = 0
            var lostBeforeFull = 0

            func visit(_ game: PanelGame, removed: Set<Screw>) -> Bool {
                if let known = canClear[removed] { return known }
                var winning = false
                switch game.outcome {
                case .cleared:
                    winning = true
                case .blocked:
                    XCTAssertTrue(game.canUndo, level.id)
                    full += 1
                case .playing:
                    let choices = game.exposed
                    XCTAssertFalse(choices.isEmpty, level.id)
                    XCTAssertEqual(Set(choices.map(\.cell)).count, choices.count, level.id)
                    for choice in choices {
                        var next = game
                        guard next.remove(choice) else {
                            XCTFail("\(level.id) exposed an illegal move")
                            continue
                        }
                        if visit(next, removed: removed.union([choice])) { winning = true }
                        if next.outcome != .cleared {
                            XCTAssertTrue(next.undo(), level.id)
                            XCTAssertEqual(next, game, level.id)
                        }
                    }
                    if !winning { lostBeforeFull += 1 }
                }
                canClear[removed] = winning
                return winning
            }

            XCTAssertTrue(visit(start, removed: []), level.id)
            let traps = start.exposed.filter { canClear[[$0]] == false }.map(\.cell)
            print("\(level.id) — \(canClear.count) states, \(full) full racks, "
                  + "\(lostBeforeFull) need undo before full, \(start.exposed.count) openings, trap cells \(traps)")
            if level.id == "level-01" {
                XCTAssertEqual(full + lostBeforeFull, 0, "The first board must teach either opening safely")
            }
        }
    }
}
