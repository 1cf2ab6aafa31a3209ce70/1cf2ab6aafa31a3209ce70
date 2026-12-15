import GamePlatform
import SwiftUI
#if DEBUG
import GameCore
import os
#endif

@main
struct UnscrewTitleApp: App {
    @StateObject private var host = UnscrewTitleApp.makeHost()
    #if DEBUG
    @State private var replayReducesMotion = false
    #endif

    // Leave one final display frame for the strip to clear before replacing the board.
    private static let finalFallHold = Duration.milliseconds(UnscrewTitleGameplayView.panelFallMilliseconds + 20)

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            let arguments = ProcessInfo.processInfo.arguments
            let reduced = replayReducesMotion || arguments.contains("--shell-reduced-motion")
            let shell = ModuleShellView(host: host, forceReducedMotion: reduced,
                                        successArtworkDuration: Self.finalFallHold) { actions in
                PanelShiftHome(session: host.module.session, actions: actions)
            }
                .modifier(SeededAccessibilityViolation(arguments: arguments))
                .modifier(PanelReleaseEvidence(fixture: host.module.releaseInterruption))
                .modifier(PanelProgressFixture(titleID: host.module.title.id, arguments: arguments))
                .environment(\.liveMotionReplay, arguments.contains("--ui-test-panel-live-motion") ? $replayReducesMotion : nil)
            if arguments.contains("--shell-large-text") {
                shell.dynamicTypeSize(.accessibility5)
            } else {
                shell
            }
            #else
            ModuleShellView(host: host, successArtworkDuration: Self.finalFallHold) { actions in
                PanelShiftHome(session: host.module.session, actions: actions)
            }
            #endif
        }
    }

    /// The whole composition root: shared storage, shared feedback, this module.
    @MainActor
    private static func makeHost() -> ModuleHost<UnscrewTitleModule> {
        let module = UnscrewTitleModule()
        let storage = TitleStorage.open(titleID: module.title.id)
        #if DEBUG
        if storage.fixture != nil, ProcessInfo.processInfo.arguments.contains("--ui-test-panel-release-interruption") {
            module.releaseInterruption = PanelReleaseInterruption()
        }
        #endif
        return ModuleHost(module: module, feedback: ShellFeedbackController(),
                          store: storage.store, storageError: storage.errorMessage)
    }
}

#if DEBUG
/// Wait for a disposable fixture to be seeded before the shell reads its save.
private struct PanelProgressFixture: ViewModifier {
    let titleID: String
    let arguments: [String]
    @State private var ready = false
    @State private var failure: String?

    private var completedLevels: [String]? {
        let opening = (1...5).map { "level-0\($0)" }
        if arguments.contains("--ui-test-panel-rapid-swing") { return Array(opening.prefix(2)) }
        if arguments.contains("--ui-test-panel-same-strip-undo") || arguments.contains("--ui-test-panel-board-four") {
            return Array(opening.prefix(3))
        }
        if arguments.contains("--ui-test-panel-board-five") { return Array(opening.prefix(4)) }
        if arguments.contains("--ui-test-panel-legacy-complete") { return opening + ["level-06"] }
        if arguments.contains("--ui-test-panel-last-board") { return opening + ["level-05b"] }
        return nil
    }

    func body(content: Content) -> some View {
        if let completedLevels, !ready {
            if let failure {
                Text(failure)
            } else {
                ProgressView("Preparing test save")
                    .task {
                        do {
                            try await seed(completedLevels: completedLevels)
                            ready = true
                        } catch {
                            failure = "Test save could not be prepared. \(error.localizedDescription)"
                        }
                    }
            }
        } else {
            content
        }
    }

    private func seed(completedLevels: [String]) async throws {
        let storage = TitleStorage.open(titleID: titleID, arguments: arguments)
        guard storage.fixture != nil, let store = storage.store else { throw LocalSaveError.invalidSnapshot }
        let existing = try await store.load()
        // An explicit relaunch of the same fixture must read the saved win.
        guard !existing.recovered, existing.snapshot.revision == 0,
              existing.snapshot.progress == SaveProgress() else { return }
        let progress = SaveProgress(completedLevels: completedLevels, unlockedLevels: Array(completedLevels.dropFirst()))
        _ = try await store.save(settings: existing.snapshot.settings, progress: progress,
                                 generation: existing.generation)
    }
}

/// Holds frame and scene observations without publishing changes during drawing.
final class PanelReleaseInterruption {
    // Leave room for Home, foregrounding and the first screenshot.
    static let duration: Double = 16

    private struct Evidence: Sendable {
        var armed = false
        var startedAt: ContinuousClock.Instant?
        var lastInteriorAt: ContinuousClock.Instant?
        var finished = false
        var deactivation: (scene: ObjectIdentifier, time: ContinuousClock.Instant)?
    }

    private let evidence = OSAllocatedUnfairLock(initialState: Evidence())

    func arm() -> Bool {
        evidence.withLock {
            guard !$0.armed else { return false }
            $0.armed = true
            return true
        }
    }

    func startRelease() {
        evidence.withLock { $0.startedAt = .now }
    }

    var started: Bool { evidence.withLock { $0.startedAt != nil } }

    func sample(_ progress: Double) {
        evidence.withLock {
            guard $0.startedAt != nil else { return }
            if progress >= 1, $0.lastInteriorAt != nil {
                $0.finished = true
            } else if (0.01...0.98).contains(progress), !$0.finished {
                $0.lastInteriorAt = .now
            }
        }
    }

    func willDeactivate(_ scene: UIScene) {
        evidence.withLock {
            $0.deactivation = nil
            let now = ContinuousClock.Instant.now
            guard let lastFrame = $0.lastInteriorAt, let start = $0.startedAt, !$0.finished,
                  lastFrame.duration(to: now) <= .milliseconds(500),
                  start.duration(to: now) < .seconds(Self.duration) else { return }
            $0.deactivation = (ObjectIdentifier(scene), now)
        }
    }

    func didEnterBackground(_ scene: UIScene) -> Bool {
        evidence.withLock {
            guard let deactivation = $0.deactivation, deactivation.scene == ObjectIdentifier(scene) else { return false }
            $0.deactivation = nil
            return deactivation.time.duration(to: .now) <= .seconds(2)
        }
    }
}

extension EnvironmentValues {
    @Entry var panelReleaseInterruption: PanelReleaseInterruption? = nil
    @Entry var liveMotionReplay: Binding<Bool>? = nil
}

private struct PanelReleaseEvidence: ViewModifier {
    let fixture: PanelReleaseInterruption?
    @State private var backgroundResult: String?

    func body(content: Content) -> some View {
        if let fixture {
            content
                .environment(\.panelReleaseInterruption, fixture)
                .onReceive(NotificationCenter.default.publisher(for: UIScene.willDeactivateNotification)) { event in
                    if let scene = event.object as? UIScene { fixture.willDeactivate(scene) }
                }
                .onReceive(NotificationCenter.default.publisher(for: UIScene.didEnterBackgroundNotification)) { event in
                    if let scene = event.object as? UIScene {
                        backgroundResult = fixture.didEnterBackground(scene) ? "overlap" : "no overlap"
                    }
                }
                .overlay(alignment: .bottom) {
                    if let backgroundResult {
                        Text(backgroundResult)
                            .accessibilityIdentifier("ui-test.panel-release.evidence")
                            .allowsHitTesting(false)
                    }
                }
        } else {
            content
        }
    }
}

/// The audit must detect this unlabeled, undersized button in a disposable UI test fixture.
private struct SeededAccessibilityViolation: ViewModifier {
    let arguments: [String]

    func body(content: Content) -> some View {
        if arguments.contains("--ui-test-fixture"), arguments.contains("--ui-test-seed-accessibility-violation") {
            content.overlay {
                Button {} label: { Rectangle().fill(Color(white: 0.9)).frame(width: 20, height: 20) }
                    .accessibilityIdentifier("seeded.violation")
            }
        } else {
            content
        }
    }
}
#endif
