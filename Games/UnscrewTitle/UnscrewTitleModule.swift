import UnscrewContent
import Combine
import GameCore
import GamePlatform
import SwiftUI

enum PanelMaterial: String, CaseIterable, Sendable {
    case futureMechanics = "FutureMechanics"
    case woodCarpentry = "WoodCarpentry"
    case twigsAndBerries = "Twigs&Berries"
    case steelMagnolia = "SteelMagnolia"

    private static let storagePrefix = "v1:"

    var option: ShellMaterialOption {
        // Zero-width spaces let the full name wrap at a word boundary.
        let displayLabel: String
        switch self {
        case .futureMechanics: displayLabel = "Future\u{200B}Mechanics"
        case .woodCarpentry: displayLabel = "Wood\u{200B}Carpentry"
        case .twigsAndBerries: displayLabel = "Twigs&\u{200B}Berries"
        case .steelMagnolia: displayLabel = "Steel\u{200B}Magnolia"
        }
        return ShellMaterialOption(id: Self.storagePrefix + rawValue, label: rawValue, displayLabel: displayLabel)
    }

    init?(storageID: String) {
        guard storageID.hasPrefix(Self.storagePrefix) else { return nil }
        self.init(rawValue: String(storageID.dropFirst(Self.storagePrefix.count)))
    }
}

extension EnvironmentValues {
    @Entry var panelMaterial: PanelMaterial = .futureMechanics
}

/// Panel Shift uses the shared shell for lifecycle, settings and local saves.
@MainActor
final class UnscrewTitleModule: GameModule {
    let title = TitleRegistration(id: "unscrew", displayName: "Panel Shift")
    let session: UnscrewTitleSession
    #if DEBUG
    var releaseInterruption: PanelReleaseInterruption?
    #endif

    init(session: UnscrewTitleSession? = nil) {
        self.session = session ?? UnscrewTitleSession()
    }

    var presentation: ShellPresentation {
        ShellPresentation(
            openingMessage: "Opening Panel Shift", menuHeading: "Panel Shift",
            menuMessage: "Unscrew the panels and let them swing. Drop a panel to make room in the rack.",
            startLabel: "Play", loadingMessage: "Setting up the board",
            pauseMessage: "Resume keeps your moves. Restart below the puzzle.",
            audioPauseMessage: "Paused for an audio interruption. Resume when you’re ready.",
            restartLabel: "Restart board", successHeading: "Board cleared",
            successMessage: "Every panel is off the board.", failureHeading: "Board ended",
            failureMessage: "Finish one panel first.", retryLabel: "Try again",
            successRetryLabel: "Next board",
            languageName: "English", languageMessage: "Panel Shift currently supports English.",
            materialOptions: PanelMaterial.allCases.map(\.option))
    }

    func makeGameplay() -> some View { UnscrewTitleGameplayView(session: session) }

    func makeControls(_ context: ModulePlayContext) -> some View {
        EndBoardButton(action: session.fail)
    }

    func setReducedMotion(_ enabled: Bool) { session.reducedMotion = enabled }
}

/// Title-owned session: preparation decodes the next level from saved
/// progress, and beginning creates fresh rule state for that request.
@MainActor
final class UnscrewTitleSession: ObservableObject, ModuleSession {
    private enum PendingInput {
        case screw(Screw)
        case undo(Int)
    }

    @Published var playing = false {
        didSet { if !playing { discardPendingInput() } }
    }
    @Published var settings = ShellSettings()
    var material: PanelMaterial {
        settings.materialID.flatMap(PanelMaterial.init(storageID:)) ?? .futureMechanics
    }
    @Published var reducedMotion = false {
        didSet {
            if reducedMotion {
                clearSwingAnimations()
                playPendingInput()
            }
        }
    }
    @Published private(set) var game: PanelGame?
    @Published private(set) var settlingScrews: Set<Screw> = []
    @Published private var pendingInput: PendingInput?
    var queuedScrew: Screw? {
        if case let .screw(screw)? = pendingInput { return screw }
        return nil
    }
    var queuedUndoCount: Int {
        if case let .undo(count)? = pendingInput { return count }
        return 0
    }
    private(set) var level: UnscrewContentLevel?
    private(set) var number = 0
    private(set) var total = 0
    var outcomeHandler: ((ShellOutcome, LoadRequest) -> Void)?
    private(set) var request: LoadRequest?
    @Published private var progress = SaveProgress()
    @Published private var previewCatalog: UnscrewContentCatalog?
    private var preparationEpoch = UUID()
    private var staged: (request: LoadRequest, level: UnscrewContentLevel, number: Int, levelIDs: Set<String>)?
    private var levelIDs: Set<String> = []
    private var showsSetCompletion = false
    private var finished = false
    private var activeSwings: [Int: UUID] = [:]
    private let loader: () async throws -> UnscrewContentCatalog

    var completedSetPresentation: CompletedSetPresentation? {
        guard game?.outcome == .cleared, showsSetCompletion else { return nil }
        return CompletedSetPresentation(heading: "All \(total) boards cleared", replayLabel: "Replay board 1")
    }

    init(loader: @escaping () async throws -> UnscrewContentCatalog = { try BundledContent.load() }) {
        self.loader = loader
    }

    func progressDidChange(_ progress: SaveProgress) { self.progress = progress }

    var homeActionLabel: String {
        guard let previewCatalog else { return "Play" }
        let board = destination(in: previewCatalog)
        let replay = progress.completedLevels.contains(board.level.id)
        return replay ? "Replay board \(board.number)" : "Play board \(board.number)"
    }

    func loadHomePreview() async {
        // A failed preview must leave Play available for the normal load
        // and its error handling. Never stage a game from the menu.
        guard previewCatalog == nil, let catalog = try? await loader(),
              !Task.isCancelled, previewCatalog == nil else { return }
        previewCatalog = catalog
    }

    func prepare(for request: LoadRequest) async throws {
        // A cancelled load must not erase a newer one's staged level.
        try Task.checkCancellation()
        let epoch = UUID()
        preparationEpoch = epoch
        staged = nil
        let catalog = try await loader()
        try Task.checkCancellation()
        guard preparationEpoch == epoch, request.titleID == catalog.envelope.titleID else {
            throw ContentValidationError(message: "Superseded preparation or another title's catalog")
        }
        previewCatalog = catalog
        let board = destination(in: catalog)
        staged = (request, board.level, board.number, Set(catalog.levels.map(\.id)))
    }

    private func destination(in catalog: UnscrewContentCatalog) -> (level: UnscrewContentLevel, number: Int) {
        // A fresh or reset save starts at its first unfinished board.
        // Once the set is complete, restart an uncleared replay in place.
        // A set result promises Replay board 1, even if the last missing
        // board was inserted before another board the player already won.
        var next = catalog.nextLevel(after: progress, following: showsSetCompletion ? nil : level?.id)
        if progress.completedLevels.contains(next.id),
           game?.outcome != .cleared, let current = catalog.levels.first(where: { $0.id == level?.id }) {
            next = current
        }
        let index = catalog.levels.firstIndex { $0.id == next.id } ?? 0
        return (next, index + 1)
    }

    func begin(for request: LoadRequest) {
        guard let staged, staged.request == request else { return }
        self.staged = nil
        self.request = request
        level = staged.level
        number = staged.number
        levelIDs = staged.levelIDs
        total = levelIDs.count
        showsSetCompletion = false
        discardPendingInput()
        game = PanelGame(level: staged.level)
        finished = false
    }

    func remove(_ screw: Screw) {
        guard playing, !finished, pendingInput == nil, !settlingScrews.contains(screw),
              let request, let previous = game else { return }
        var next = previous
        guard next.remove(screw) else { return }
        if settlingScrews.contains(where: { $0.panel == screw.panel }) || waitsForCoupledSwing(from: previous, to: next) {
            pendingInput = .screw(screw)
            return
        }
        present(next, after: previous)
        if next.outcome == .cleared { finish(.success, request) }
    }

    func undo() {
        guard playing, !finished, let game, queuedUndoCount < game.undoCount else { return }
        pendingInput = .undo(queuedUndoCount + 1)
        playPendingInput()
    }

    private func waitsForCoupledSwing(from previous: PanelGame, to next: PanelGame) -> Bool {
        // Shared paths start at settled endpoints. Keep the path in use
        // until its live hinges reach that endpoint, even during Undo.
        activeSwings.keys.contains {
            previous.coupledSwing(for: $0) != nil || next.coupledSwing(for: $0) != nil
        }
    }

    private func present(_ next: PanelGame, after previous: PanelGame, restoring screw: Screw? = nil) {
        let moving = next.remaining.filter {
            (next.hinge(for: $0)?.angleDegrees ?? 0) != (previous.hinge(for: $0)?.angleDegrees ?? 0)
        }
        func updateBoard() {
            // A newly inserted strip already appears at its endpoint. A strip
            // still reversing must carry each restored head along with it.
            if let screw, activeSwings[screw.panel] != nil, previous.remaining.contains(screw.panel) {
                settlingScrews.insert(screw)
            }
            game = next
        }
        guard !reducedMotion, !moving.isEmpty else {
            updateBoard()
            return
        }
        let animation = UUID()
        for panel in moving { activeSwings[panel] = animation }
        var transaction = Transaction()
        transaction.addAnimationCompletion(criteria: .removed) { [weak self] in
            Task { @MainActor in
                guard let self, self.activeSwings.values.contains(animation) else { return }
                self.activeSwings = self.activeSwings.filter { $0.value != animation }
                let stillSettling = self.settlingScrews.filter { self.activeSwings[$0.panel] != nil }
                if stillSettling != self.settlingScrews { self.settlingScrews = stillSettling }
                self.playPendingInput()
            }
        }
        withTransaction(transaction) { updateBoard() }
    }

    private func playPendingInput() {
        guard playing, !finished else { return }
        if let screw = queuedScrew {
            pendingInput = nil
            remove(screw)
        }
        while case let .undo(count)? = pendingInput, let previous = game {
            var next = previous
            guard next.undo() else {
                pendingInput = nil
                return
            }
            guard !waitsForCoupledSwing(from: previous, to: next) else { return }
            pendingInput = count > 1 ? .undo(count - 1) : nil
            present(next, after: previous, restoring: previous.nextUndoScrew)
        }
    }

    private func discardPendingInput() {
        if pendingInput != nil { pendingInput = nil }
        clearSwingAnimations()
    }

    private func clearSwingAnimations() {
        activeSwings.removeAll()
        if !settlingScrews.isEmpty { settlingScrews.removeAll() }
    }

    func fail() {
        guard playing, !finished, let request else { return }
        finish(.failure, request)
    }

    func recordSuccess(in progress: inout SaveProgress) {
        guard let level, game?.outcome == .cleared else { return }
        let firstClear = !progress.completedLevels.contains(level.id)
        _ = progress.recordCompletion(levelID: level.id, unlocks: level.payload.nextLevelIDs)
        showsSetCompletion = (firstClear || number == total) && levelIDs.isSubset(of: progress.completedLevels)
    }

    private func finish(_ outcome: ShellOutcome, _ request: LoadRequest) {
        finished = true
        discardPendingInput()
        outcomeHandler?(outcome, request)
    }
}
