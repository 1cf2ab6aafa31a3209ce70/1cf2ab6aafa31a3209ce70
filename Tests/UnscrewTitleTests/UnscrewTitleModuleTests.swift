import GameCore
import GamePlatform
import SwiftUI
import UnscrewContent
import XCTest
@testable import UnscrewTitle

@MainActor
final class UnscrewTitleModuleTests: XCTestCase {
    private var root: URL!
    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent("unscrew-\(UUID())")
    }
    override func tearDownWithError() throws { try? FileManager.default.removeItem(at: root) }

    private func waitUntil(_ condition: () -> Bool, file: StaticString = #filePath, line: UInt = #line) async {
        let deadline = Date().addingTimeInterval(5)
        while !condition() && Date() < deadline { await Task.yield() }
        XCTAssertTrue(condition(), "Condition not reached", file: file, line: line)
    }

    private func launch() async throws -> ModuleHost<UnscrewTitleModule> {
        let host = ModuleHost(module: UnscrewTitleModule(), feedback: nil,
                              store: try LocalSaveStore(titleID: "unscrew", root: root))
        host.controller.finishSplash()
        await waitUntil { host.controller.persistenceReady }
        host.controller.start()
        await waitUntil { host.controller.flow.inputIsActive }
        return host
    }

    func testLegendMarksGrowWithAccessibilityText() throws {
        for panel in 0..<6 {
            let mark = PanelLegendMark(panel: panel)
            let standard = try XCTUnwrap(ImageRenderer(content: mark.dynamicTypeSize(.large)).cgImage)
            let largest = try XCTUnwrap(ImageRenderer(content: mark.dynamicTypeSize(.accessibility5)).cgImage)
            XCTAssertEqual(standard.width, standard.height, "Panel \(panel)")
            XCTAssertEqual(largest.width, largest.height, "Panel \(panel)")
            XCTAssertGreaterThanOrEqual(largest.width, 2 * standard.width, "Panel \(panel)")
        }
    }

    func testPauseInterruptDuplicateAndRelaunch() async throws {
        let host = try await launch()
        let session = host.module.session
        XCTAssertEqual(session.level?.id, "level-01")
        let screw = try XCTUnwrap(session.game?.exposed.first)
        session.remove(screw)
        session.remove(screw)
        XCTAssertEqual(session.game?.parked, [screw])
        let last = try XCTUnwrap(session.game?.exposed.first)
        host.controller.setApplicationActive(false)
        session.remove(last)
        session.undo()
        session.fail()
        XCTAssertEqual(session.game?.parked, [screw])
        host.controller.setApplicationActive(true)
        await waitUntil { !session.playing }
        host.controller.resume()
        await waitUntil { session.playing }
        session.remove(last)
        session.fail()
        session.undo()
        guard case .result(_, .success) = host.controller.flow.state else { return XCTFail("No successful clear") }
        await host.controller.flushPersistence()
        let relaunched = try await launch()
        XCTAssertEqual(relaunched.controller.progress.completedLevels, ["level-01"])
        XCTAssertEqual(relaunched.controller.progress.unlockedLevels, ["level-02"])
        XCTAssertEqual(relaunched.module.session.level?.id, "level-02")
    }

    func testRevealedPlusReturnsBeforeItCanBeTappedAgain() async throws {
        let session = UnscrewTitleSession()
        let request = LoadRequest(titleID: UnscrewContentCatalog.titleID)
        session.progressDidChange(SaveProgress(completedLevels: [
            "level-01", "level-02", "level-03", "level-04", "level-05", "level-05b"
        ]))
        try await session.prepare(for: request)
        session.begin(for: request)
        session.playing = true
        session.reducedMotion = true
        for cell in [10, 12, 14, 4, 24, 14] {
            session.remove(try XCTUnwrap(session.game?.exposed.first { $0.cell == cell }))
        }
        let plus = try XCTUnwrap(session.game?.exposed.first { $0.panel == 1 && $0.cell == 14 })
        session.remove(plus)
        session.reducedMotion = false
        session.undo()

        // Inspect the reverse swing before the main actor can finish it.
        let revealed = try XCTUnwrap(session.game?.screwsRevealedByLastMove)
        XCTAssertEqual(session.settlingScrews, [plus])
        XCTAssertEqual(UnscrewTitleGameplayView.returningMessage(for: revealed, settling: session.settlingScrews),
                       "Plus screw returning.")
        session.remove(plus)
        XCTAssertNil(session.queuedScrew)
        XCTAssertEqual(session.game?.parked, [])

        session.reducedMotion = true
        XCTAssertEqual(session.game?.parked, [])
        XCTAssertNil(UnscrewTitleGameplayView.returningMessage(for: revealed, settling: session.settlingScrews))
        session.remove(plus)
        XCTAssertEqual(session.game?.parked, [plus])
    }

    func testQueuedUndosCapAtAvailableMovesAndDrainWithReduceMotion() async throws {
        let session = UnscrewTitleSession()
        let request = LoadRequest(titleID: UnscrewContentCatalog.titleID)
        session.progressDidChange(SaveProgress(completedLevels: ["level-01", "level-02"]))
        try await session.prepare(for: request)
        session.begin(for: request)
        session.playing = true
        let opening = try XCTUnwrap(session.game)

        let bar = try XCTUnwrap(opening.exposed.first { $0.panel == 0 && $0.cell == 8 })
        session.reducedMotion = true
        session.remove(bar)
        let plus = try XCTUnwrap(session.game?.exposed.first { $0.panel == 1 && $0.cell == 16 })

        session.reducedMotion = false
        session.remove(plus)
        let fullRack = [bar, plus]
        XCTAssertEqual(session.game?.parked, fullRack)

        for waiting in [1, 2, 2] {
            session.undo()
            XCTAssertEqual(session.queuedUndoCount, waiting)
            XCTAssertEqual(session.game?.parked, fullRack)
        }

        session.reducedMotion = true
        XCTAssertEqual(session.queuedUndoCount, 0)
        XCTAssertEqual(session.game, opening)
    }

    func testEndingNextBoardKeepsUnsavedWinAvailableForRetry() async throws {
        let host = try await launch()
        let session = host.module.session
        let controller = host.controller
        let reader = try LocalSaveStore(titleID: "unscrew", root: root)
        // Block the staging write in this test's temporary store. Reads still work.
        let pending = reader.directory.appendingPathComponent("save.pending")
        try FileManager.default.createDirectory(at: pending, withIntermediateDirectories: false)
        XCTAssertEqual(session.material, .futureMechanics)
        XCTAssertTrue(controller.updateSettings(materialID: PanelMaterial.woodCarpentry.option.id))
        XCTAssertTrue(controller.updateSettings(sound: false))
        XCTAssertEqual(session.material, .woodCarpentry)
        for cell in try XCTUnwrap(session.level).payload.solution {
            session.remove(try XCTUnwrap(session.game?.exposed.first { $0.cell == cell }))
        }
        await controller.flushPersistence()
        let warning = try XCTUnwrap(controller.persistenceMessage)
        let win = controller.progress
        XCTAssertEqual(warning, "Retry before closing the game.")
        XCTAssertEqual(win.completedLevels, ["level-01"])

        controller.retryPersistence()
        await controller.flushPersistence()
        XCTAssertEqual(controller.persistenceMessage, warning)
        XCTAssertEqual(controller.progress, win)

        controller.restart()
        await waitUntil { session.playing }
        XCTAssertEqual(session.level?.id, "level-02")
        session.fail()
        guard case .result(_, .failure) = controller.flow.state else { return XCTFail("No failure result") }
        await controller.flushPersistence()
        XCTAssertEqual(controller.persistenceMessage, warning)
        XCTAssertEqual(controller.progress, win)
        let saved = try await reader.load()
        XCTAssertTrue(saved.snapshot.progress.completedLevels.isEmpty)

        try FileManager.default.removeItem(at: pending)
        controller.retryPersistence()
        await controller.flushPersistence()
        XCTAssertNil(controller.persistenceMessage)
        let relaunched = try await launch()
        XCTAssertEqual(relaunched.controller.progress, win)
        XCTAssertEqual(relaunched.module.session.level?.id, "level-02")
        XCTAssertEqual(relaunched.module.session.material, .woodCarpentry)
        XCTAssertFalse(relaunched.module.session.settings.soundEnabled)
    }

    func testRestartAndEndRestoreTheSameBoardWithoutCreditingAWin() async throws {
        let host = try await launch()
        let session = host.module.session
        let initial = try XCTUnwrap(session.game)
        session.remove(try XCTUnwrap(initial.exposed.first))
        host.controller.pause()
        host.controller.restart()
        await waitUntil { session.playing }
        XCTAssertEqual(session.game, initial)
        session.fail()
        guard case .result(_, .failure) = host.controller.flow.state else { return XCTFail("No failure result") }
        XCTAssertTrue(host.controller.progress.completedLevels.isEmpty)
        host.controller.restart()
        await waitUntil { session.playing }
        XCTAssertEqual(session.game, initial)
        host.controller.setReducedMotion(true)
        XCTAssertTrue(session.reducedMotion)
    }

    func testResetProgressDiscardsPausedSecondBoard() async throws {
        try await assertFreshStart(keeping: .steelMagnolia) { $0.resetProgress() }
    }

    func testDeleteLocalDataDiscardsPausedSecondBoard() async throws {
        try await assertFreshStart(keeping: .futureMechanics) { $0.deleteLocalData() }
    }

    func testUnknownMaterialUsesDefaultAndSurvivesOtherSettingsEdits() async throws {
        let host = try await launch()
        let unknown = "v2:FutureMaterial"
        XCTAssertTrue(host.controller.updateSettings(materialID: unknown))
        XCTAssertTrue(host.controller.updateSettings(music: false))
        await host.controller.flushPersistence()

        let relaunched = try await launch()
        XCTAssertEqual(relaunched.module.session.material, .futureMechanics)
        XCTAssertEqual(relaunched.module.session.settings.materialID, unknown)
        XCTAssertFalse(relaunched.module.session.settings.musicEnabled)
    }

    private func assertFreshStart(keeping expectedMaterial: PanelMaterial,
                                  _ clearProgress: (ShellController) -> Void) async throws {
        let host = try await launch()
        let session = host.module.session
        let controller = host.controller
        func winBoard() throws {
            for cell in try XCTUnwrap(session.level).payload.solution {
                session.remove(try XCTUnwrap(session.game?.exposed.first { $0.cell == cell }))
            }
        }
        XCTAssertTrue(controller.updateSettings(materialID: PanelMaterial.steelMagnolia.option.id))
        try winBoard()
        await controller.flushPersistence()
        XCTAssertEqual(controller.progress.completedLevels, ["level-01"])
        controller.restart()
        await waitUntil { session.playing }
        XCTAssertEqual(session.level?.id, "level-02")
        controller.pause()
        controller.restart()
        await waitUntil { session.playing }
        XCTAssertEqual(session.level?.id, "level-02")

        controller.pause()
        clearProgress(controller)
        await controller.flushPersistence()
        XCTAssertEqual(controller.flow.state, .menu)
        XCTAssertEqual(controller.progress, SaveProgress())
        XCTAssertEqual(session.material, expectedMaterial)
        XCTAssertEqual(session.homeActionLabel, "Play board 1")
        controller.start()
        await waitUntil { session.playing }
        XCTAssertEqual(session.level?.id, "level-01")
        try winBoard()
        await controller.flushPersistence()
        XCTAssertEqual(controller.progress.completedLevels, ["level-01"])
        XCTAssertEqual(controller.progress.unlockedLevels, ["level-02"])
    }

    func testFailedHomePreviewLeavesPlayAvailableForRetry() async throws {
        var attempts = 0
        let session = UnscrewTitleSession {
            attempts += 1
            if attempts == 1 { throw CancellationError() }
            return try BundledContent.load()
        }
        session.progressDidChange(SaveProgress(completedLevels: ["level-01"]))
        await session.loadHomePreview()
        XCTAssertEqual(session.homeActionLabel, "Play")
        XCTAssertNil(session.game)
        let request = LoadRequest(titleID: UnscrewContentCatalog.titleID)
        try await session.prepare(for: request)
        session.begin(for: request)
        XCTAssertEqual(session.homeActionLabel, "Play board 2")
        XCTAssertEqual(session.number, 2)
    }

    func testClearEveryBoardAndWrapThroughRealHost() async throws {
        let host = try await launch()
        let session = host.module.session
        let catalog = try BundledContent.load()
        for level in catalog.levels {
            XCTAssertEqual(session.level?.id, level.id)
            for cell in level.payload.solution {
                session.remove(try XCTUnwrap(session.game?.exposed.first { $0.cell == cell }))
            }
            guard case .result(_, .success) = host.controller.flow.state else { return XCTFail(level.id) }
            let expected = level.id == catalog.levels.last?.id
                ? CompletedSetPresentation(heading: "All \(catalog.levels.count) boards cleared",
                                           replayLabel: "Replay board 1") : nil
            XCTAssertEqual(session.completedSetPresentation, expected)
            host.controller.restart()
            await waitUntil { session.playing }
            XCTAssertNil(session.completedSetPresentation)
        }
        await host.controller.flushPersistence()
        XCTAssertEqual(host.controller.progress.completedLevels.count, catalog.levels.count)
        XCTAssertEqual(session.level?.id, "level-01")
        XCTAssertEqual(session.homeActionLabel, "Replay board 1")

        for cell in try XCTUnwrap(session.level).payload.solution {
            session.remove(try XCTUnwrap(session.game?.exposed.first { $0.cell == cell }))
        }
        XCTAssertNil(session.completedSetPresentation)
        XCTAssertEqual(session.homeActionLabel, "Replay board 2")
        host.controller.restart()
        await waitUntil { session.playing }
        XCTAssertEqual(session.level?.id, "level-02")
        host.controller.pause()
        XCTAssertEqual(session.homeActionLabel, "Replay board 2")
        host.controller.restart()
        await waitUntil { session.playing }
        XCTAssertEqual(session.level?.id, "level-02")
    }

    func testClearingLegacyBridgeCompletesSetAndReplaysBoardOne() async throws {
        let host = try await clearBridge(afterOriginalWins: 6)
        let session = host.module.session
        let controller = host.controller
        guard case .result(_, .success) = controller.flow.state else {
            return XCTFail("Clearing the bridge should show a success result")
        }
        XCTAssertEqual(session.completedSetPresentation,
                       CompletedSetPresentation(heading: "All 7 boards cleared", replayLabel: "Replay board 1"))

        controller.restart()
        await waitUntil { session.playing }
        XCTAssertEqual(session.level?.id, "level-01")

        await controller.flushPersistence()
        let reader = try LocalSaveStore(titleID: "unscrew", root: root)
        let saved = try await reader.load()
        let allBoards = try BundledContent.load().levels.map(\.id).sorted()
        XCTAssertEqual(saved.snapshot.progress.completedLevels, allBoards)
    }

    func testClearingLegacyBridgeWithOriginalFinalUnfinishedShowsOrdinaryResult() async throws {
        let host = try await clearBridge(afterOriginalWins: 5)
        let session = host.module.session
        let controller = host.controller
        guard case .result(_, .success) = controller.flow.state else {
            return XCTFail("Clearing the bridge should show a success result")
        }
        XCTAssertNil(session.completedSetPresentation)
        XCTAssertFalse(controller.progress.completedLevels.contains("level-06"))

        controller.restart()
        await waitUntil { session.playing }
        XCTAssertEqual(session.level?.id, "level-06")
        XCTAssertEqual(session.number, 7)
    }

    private func clearBridge(afterOriginalWins count: Int) async throws -> ModuleHost<UnscrewTitleModule> {
        let originalBoards = ["level-01", "level-02", "level-03", "level-04", "level-05", "level-06"]
        let store = try LocalSaveStore(titleID: "unscrew", root: root)
        let initial = try await store.load()
        let progress = SaveProgress(completedLevels: Array(originalBoards.prefix(count)),
                                    unlockedLevels: Array(originalBoards.dropFirst()))
        _ = try await store.save(settings: initial.snapshot.settings, progress: progress, generation: initial.generation)

        let host = try await launch()
        let session = host.module.session
        let bridge = try XCTUnwrap(session.level)
        XCTAssertEqual(bridge.id, "level-05b")
        for cell in bridge.payload.solution {
            session.remove(try XCTUnwrap(session.game?.exposed.first { $0.cell == cell }))
        }
        return host
    }
}
