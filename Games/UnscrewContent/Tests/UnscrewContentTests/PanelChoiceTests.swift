@testable import UnscrewContent
import XCTest

/// A clearing sequence proves that one route works. Explore the alternatives
/// separately so a content change also shows which opening moves require undo.
final class PanelChoiceTests: XCTestCase {
    func testOpeningChoicesAndRecovery() throws {
        for level in try BundledContent.load().levels {
            let start = PanelGame(level: level)
            // Two different orders may leave panels resting at different angles.
            var canClear = [PanelGame.Position: Bool]()
            var full = 0
            var lostBeforeFull = 0

            func visit(_ game: PanelGame, removed: Set<Screw>) -> Bool {
                if let known = canClear[game.position] { return known }
                let counts = game.panelCounts
                XCTAssertEqual(counts.map(\.panel), game.remaining.reversed(), level.id)
                XCTAssertEqual(counts.reduce(0) { $0 + $1.left } + removed.count,
                               level.payload.solution.count, level.id)
                XCTAssertEqual(counts.reduce(0) { $0 + $1.left - $1.covered }, game.exposed.count, level.id)
                XCTAssertTrue(counts.allSatisfy { $0.left > 0 && (0...$0.left).contains($0.covered) }, level.id)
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
                XCTAssertEqual(game.needsUndo, !winning, "\(level.id), removed \(removed)")
                canClear[game.position] = winning
                return winning
            }

            XCTAssertTrue(visit(start, removed: []), level.id)
            let traps = start.exposed.filter { choice in
                var next = start
                return next.remove(choice) && canClear[next.position] == false
            }.map(\.cell)
            print("\(level.id) — \(canClear.count) states, \(full) full racks, "
                  + "\(lostBeforeFull) need undo before full, \(start.exposed.count) openings, trap cells \(traps)")
            if level.id == "level-01" {
                XCTAssertEqual(full + lostBeforeFull, 0, "The first board must teach either opening safely")
            }
            // Compare the same nine visible targets. Count ordered two-move
            // routes, even when the opposite order reaches the same state.
            let lateBoards = ["level-05": (7, 3, 42), "level-05b": (5, 2, 20), "level-06": (3, 1, 6)]
            if let (openings, panels, pairs) = lateBoards[level.id] {
                let safe = start.exposed.filter { !traps.contains($0.cell) }
                XCTAssertEqual(start.exposed.count, 9, level.id)
                XCTAssertEqual(safe.count, openings, level.id)
                XCTAssertEqual(Set(safe.map(\.panel)).count, panels, level.id)
                var safePairs = 0
                var secondChoiceCounts = Set<Int>()
                for first in start.exposed {
                    var second = start
                    XCTAssertTrue(second.remove(first))
                    secondChoiceCounts.insert(second.exposed.count)
                    safePairs += second.exposed.filter { choice in
                        var next = second
                        return next.remove(choice) && canClear[next.position] == true
                    }.count
                }
                XCTAssertEqual(secondChoiceCounts, level.id == "level-05b" ? [8, 9] : [8], level.id)
                XCTAssertEqual(safePairs, pairs, level.id)
            }
        }
    }
}
