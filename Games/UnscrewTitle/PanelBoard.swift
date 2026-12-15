import GamePlatform
import SwiftUI
import UnscrewContent

private enum PanelStyle {
    static let marks = ["minus", "plus", "triangle.fill", "square.fill", "star.fill", "hexagon.fill"]
    static let names = ["Bar", "Plus", "Triangle", "Square", "Star", "Hexagon"]
}

private struct PanelPalette {
    let ink: Color
    let board: [Color]
    let panels: [Color]
    let screw: [Color]

    static let original = PanelPalette(
        ink: Color(red: 0.055, green: 0.10, blue: 0.16),
        board: [Color(red: 0.14, green: 0.22, blue: 0.29), Color(red: 0.055, green: 0.10, blue: 0.16)],
        panels: [
            Color(red: 0.19, green: 0.80, blue: 0.72), Color(red: 1.0, green: 0.54, blue: 0.30),
            Color(red: 0.99, green: 0.80, blue: 0.30), Color(red: 0.65, green: 0.59, blue: 1.0),
            Color(red: 0.38, green: 0.72, blue: 1.0), Color(red: 0.98, green: 0.49, blue: 0.63)
        ],
        screw: [.white, Color(white: 0.80)]
    )
    static let wood = PanelPalette(
        ink: rgb(0x28170D), board: [0x603822, 0x331C12].map(rgb),
        panels: [0xEBA65C, 0xDC8161, 0xFFE0A5, 0xC090A3, 0x91BFAD, 0xE2C966].map(rgb),
        screw: [0xFFF4CB, 0xFFD881, 0xDBA34E, 0xFFE6A6].map(rgb)
    )
    static let twigs = PanelPalette(
        ink: rgb(0x10271C), board: [0x234638, 0x0F271F].map(rgb),
        panels: [0x9CD87B, 0xED879B, 0xF8D669, 0xC3AAF7, 0x72CDCB, 0xF2A960].map(rgb),
        screw: [0xFFFDEF, 0xFFEFDA, 0xF5B3AD].map(rgb)
    )
    static let steel = PanelPalette(
        ink: rgb(0x192337), board: [0x30455C, 0x182032].map(rgb),
        panels: [0xB7D5F7, 0xF5B4CC, 0xEED69E, 0xB8AFE5, 0x89CFCA, 0xE99A89].map(rgb),
        screw: [0xB5C3D6, 0xFFFFFF, 0xDAE3EF, 0xA8B7D0, 0xFFF3FF].map(rgb)
    )

    private static func rgb(_ value: Int) -> Color {
        Color(red: Double(value >> 16) / 255, green: Double((value >> 8) & 255) / 255,
              blue: Double(value & 255) / 255)
    }
}

private extension PanelMaterial {
    var palette: PanelPalette {
        switch self {
        case .futureMechanics: .original
        case .woodCarpentry: .wood
        case .twigsAndBerries: .twigs
        case .steelMagnolia: .steel
        }
    }
}

private extension PanelGame.PanelCount {
    func legendStatus(settling: Int) -> String {
        if settling == 0 { return covered == 0 ? "All visible" : "\(covered) covered" }
        return covered == 0 ? "\(settling) settling" : "\(covered) covered, \(settling) settling"
    }

    func spokenCount(settling: Int) -> String {
        let count = "\(left) \(left == 1 ? "screw" : "screws") left, \(covered) covered"
        return settling > 0 ? "\(count), \(settling) settling" : count
    }
}

struct UnscrewTitleGameplayView: View {
    static let panelFallMilliseconds = 740

    @ObservedObject var session: UnscrewTitleSession
    // Three lines of recovery advice fit in two headline lines at AX4 and AX5.
    @ScaledMetric(relativeTo: .headline) private var recoverySize: CGFloat = 11
    @Environment(\.pauseGameplay) private var pauseGameplay
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    #if DEBUG
    @Environment(\.panelReleaseInterruption) private var releaseInterruption
    @Environment(\.liveMotionReplay) private var liveMotionReplay
    @State private var rapidSwingEvidence: (label: String, interruption: String)?
    @State private var rapidUndoEvidence: String?
    @State private var restoredScrewEvidence: String?
    @State private var sameStripUndoEvidence: (label: String, summary: String)?
    #endif

    // Keep Undo in one place for the entire attempt, including before
    // the first move. A new warning must not insert another control.
    private var undoInHeading: Bool {
        horizontalSizeClass == .compact && dynamicTypeSize.isAccessibilitySize
    }

    private func recoveryMessage(for game: PanelGame, count: Int, compact: Bool) -> String? {
        guard count > 0 else { return nil }
        let remaining = count - session.queuedUndoCount
        guard remaining > 0 else { return "Undo in progress." }
        if session.level?.id == "level-02", game.outcome == .playing {
            return tip(for: game)
        }
        // Board 3 has two pairs. Undo leaves the first mark in the rack.
        if session.level?.id == "level-03", let first = game.parked.first {
            return "Rack full. Undo, then finish \(PanelStyle.names[first.panel])."
        }
        let reason = game.outcome == .blocked ? "Rack full." : "Dead end."
        // Pause and Restart take two taps. Only suggest them when Undo
        // would also erase every move, including any released panels.
        if remaining > 2, count == game.undoCount, pauseGameplay != nil {
            return "\(reason) Undo \(remaining) moves or restart from Pause."
        }
        switch remaining {
        case 1: return compact ? "\(reason) Use Undo." : "\(reason) Undo once."
        case 2: return "\(reason) Undo twice."
        default: return "\(reason) Undo \(remaining) moves."
        }
    }

    private func tip(for game: PanelGame) -> String {
        switch session.level?.id {
        case "level-01":
            return startsBoardOne(game) ? "Tap either screw to put it in the rack." : "Take the other screw to release the panel."
        case "level-02":
            if game.remaining.count == 2 && game.parked.first?.panel == 0 {
                return "Undo the bar screw. The plus panel needs both rack holes."
            }
            if !game.remaining.contains(1) {
                return "The Bar panel is free to unscrew."
            }
            return game.parked.contains { $0.panel == 1 }
                ? "Take the last Plus screw."
                : "Tap the top Plus screw."
        case "level-03":
            if let first = game.parked.first {
                return "Take the last \(PanelStyle.names[first.panel]) screw."
            }
            if game.remaining.count == 1, let panel = game.remaining.first {
                return "Remove both \(PanelStyle.names[panel]) screws."
            }
            return "Finish one panel at a time."
        case "level-04":
            if !game.remaining.contains(2), let first = game.parked.first {
                return "Finish the \(PanelStyle.names[first.panel]) panel."
            }
            return "Some panels have three screws. Leave room for all three."
        case "level-05":
            return "The count for each mark includes covered screws."
        case "level-05b":
            return "A screw can hide another at the same spot."
        case "level-06":
            return "Look for a panel with all its screws visible."
        default:
            return "Match the marks on the screws to finish each panel."
        }
    }

    private func startsBoardOne(_ game: PanelGame) -> Bool {
        game.parked.isEmpty && game.outcome != .cleared
    }

    private func revealMessage(for screws: [Screw]) -> String? {
        guard !screws.isEmpty else { return nil }
        let names = Set(screws.map(\.panel)).sorted().map { PanelStyle.names[$0] }
        let marks = names.formatted(.list(type: .and))
        return screws.count == 1 ? "New \(marks) screw." : "New \(marks) screws."
    }

    static func returningMessage(for revealed: [Screw], settling: Set<Screw>) -> String? {
        let returning = revealed.filter { settling.contains($0) }
        guard let first = returning.first else { return nil }
        return returning.count == 1 ? "\(PanelStyle.names[first.panel]) screw returning." : "Screws returning."
    }

    var body: some View {
        if let game = session.game {
            let displayingBoard = session.playing || game.outcome == .cleared
            let counts = game.panelCounts
            let exposedScrews = game.exposed
            let settlingCounts = Dictionary(grouping: exposedScrews.filter { session.settlingScrews.contains($0) },
                                            by: \.panel).mapValues(\.count)
            let screwsLeft = counts.reduce(0) { $0 + $1.left }
            let revealed = game.screwsRevealedByLastMove
            let reveal = revealMessage(for: revealed)
            let teachingSwing = session.level?.id == "level-02" && game.hinge(for: 1) != nil
            // Keep the bottom row on screen at the largest phone text size.
            let compactCounts = undoInHeading && session.level?.id == "level-05"
            let compactSearch = undoInHeading && session.level?.id == "level-06"
            let compactPrompt = compactCounts || compactSearch
            let recoveryCount = game.recoveryUndoCount
            let recovery = recoveryMessage(for: game, count: recoveryCount, compact: compactSearch)
            let longWarning = compactCounts && dynamicTypeSize >= .accessibility4
                && recoveryCount - session.queuedUndoCount > 2
            let hint = tip(for: game)
            let prompt = compactCounts ? "Hidden screws count too."
                : compactSearch ? "Find a panel in full view." : hint
            VStack(alignment: .leading, spacing: compactPrompt ? 6 : 12) {
                if displayingBoard {
                    boardHeading(game)
                    #if DEBUG
                    if let releaseInterruption, let screw = interruptionScrew {
                        Button("Arm panel release") { armRelease(screw, fixture: releaseInterruption) }
                            .accessibilityIdentifier("ui-test.panel-release.arm")
                    }
                    if session.level?.id == "level-03",
                       ProcessInfo.processInfo.arguments.contains("--ui-test-panel-rapid-swing") {
                        Button("Replay quick taps") { replayRapidSwing() }
                            .accessibilityIdentifier("ui-test.panel-rapid-swing")
                        if ProcessInfo.processInfo.arguments.contains("--ui-test-panel-rapid-undo") {
                            Button("Replay quick Undos") { replayRapidUndo() }
                                .disabled(game.outcome != .blocked)
                                .accessibilityIdentifier("ui-test.panel-rapid-swing.double-undo")
                        }
                        if ProcessInfo.processInfo.arguments.contains("--ui-test-panel-restore-screw") {
                            Button("Replay screw restoration") { replayRestoredScrew() }
                                .disabled(game.outcome != .blocked)
                                .accessibilityIdentifier("ui-test.panel-restore-screw.undo")
                        }
                        if ProcessInfo.processInfo.arguments.contains("--ui-test-panel-rapid-swing-interruptions") {
                            HStack {
                                if let pauseGameplay {
                                    Button("Replay and pause") {
                                        replayRapidSwing(interruption: "Pause", then: pauseGameplay)
                                    }
                                    .accessibilityIdentifier("ui-test.panel-rapid-swing.pause")
                                }
                                Button("Replay and undo") {
                                    replayRapidSwing(interruption: "Undo", then: session.undo)
                                }
                                .accessibilityIdentifier("ui-test.panel-rapid-swing.undo")
                            }
                        }
                    }
                    if isSameStripUndoReplay {
                        Button("Replay two Bar undos") { replaySameStripUndo() }
                            .disabled(sameStripParkedScrews == nil)
                            .accessibilityIdentifier("ui-test.panel-same-strip-undo.replay")
                    }
                    #endif
                    if let recovery {
                        let blocked = game.outcome == .blocked
                        Group {
                            // At accessibility sizes the icon can push “Undo twice”
                            // onto a third line and move every screw during recovery.
                            if longWarning {
                                // Reserve two headline lines without limiting the visible text.
                                ZStack(alignment: .leading) {
                                    Text(" ").lineLimit(2, reservesSpace: true).hidden().accessibilityHidden(true)
                                    Text(recovery).font(.system(size: recoverySize, weight: .semibold))
                                }
                            } else if undoInHeading {
                                Text(recovery)
                            } else {
                                ZStack(alignment: .topLeading) {
                                    if session.level?.id == "level-06" && dynamicTypeSize.isAccessibilitySize {
                                        // On iPad the opening tip can be taller than the Undo warning.
                                        Text(prompt).font(.body).hidden().accessibilityHidden(true)
                                    }
                                    Label(recovery, systemImage: blocked ? "exclamationmark.triangle.fill" : "arrow.uturn.backward")
                                }
                            }
                        }
                        .font(.headline)
                        .accessibilityIdentifier(blocked ? "panel.blocked" : "panel.tip")
                    } else {
                        ZStack(alignment: .topLeading) {
                            if session.level?.id == "level-02" {
                                // Keep the hinge anchored as the lesson advances.
                                Text("Finish the Plus panel first.").hidden().accessibilityHidden(true)
                            }
                            if undoInHeading && session.level?.id == "level-01" {
                                // Reserve both prompts so the remaining screw stays in place.
                                let first = "Tap either screw."
                                let last = "Tap the last screw."
                                Text(startsBoardOne(game) ? last : first).hidden().accessibilityHidden(true)
                                Text(startsBoardOne(game) ? first : last)
                                    .accessibilityHint(hint)
                                    .accessibilityIdentifier("panel.tip")
                            } else if let reveal {
                                // Keep the playfield in place as a hidden screw takes over a cell.
                                Text(prompt).hidden().accessibilityHidden(true)
                                let shortReveal = teachingSwing ? "Finish the Plus panel first."
                                    : revealed.count == 1 ? "New screw in view." : "New screws in view."
                                let compactReveal = dynamicTypeSize.isAccessibilitySize || teachingSwing
                                let message = compactReveal ? shortReveal : reveal
                                let returning = Self.returningMessage(for: revealed, settling: session.settlingScrews)
                                if returning != nil {
                                    // Undo can restore the reveal before the screw lands.
                                    Text(message).hidden().accessibilityHidden(true)
                                }
                                Text(returning ?? message)
                                    .accessibilityHint(returning == nil && compactReveal ? reveal : "")
                                    .accessibilityIdentifier("panel.tip")
                            } else {
                                Text(prompt)
                                    .accessibilityLabel(compactCounts ? hint : prompt)
                                    .accessibilityHint(compactSearch ? hint : "")
                                    .accessibilityIdentifier("panel.tip")
                            }
                        }
                    }
                }
                #if DEBUG
                if isSameStripUndoReplay {
                    Text(sameStripUndoEvidence?.label ?? " ")
                        .lineLimit(1)
                        .accessibilityValue(sameStripUndoEvidence?.summary ?? "")
                        .accessibilityIdentifier("ui-test.panel-same-strip-undo.evidence")
                        .accessibilityHidden(sameStripUndoEvidence == nil)
                } else if session.level?.id == "level-03", let restoredScrewEvidence {
                    Text(restoredScrewEvidence)
                        .lineLimit(1)
                        .accessibilityValue(session.reducedMotion ? "Reduce Motion on" : "Reduce Motion off")
                        .accessibilityIdentifier("ui-test.panel-restore-screw.evidence")
                } else if session.level?.id == "level-03", let rapidUndoEvidence {
                    Text(rapidUndoEvidence)
                        .lineLimit(1)
                        .accessibilityIdentifier("ui-test.panel-rapid-swing.undo-evidence")
                } else if session.level?.id == "level-03", let rapidSwingEvidence {
                    Text(rapidSwingEvidence.label)
                        .accessibilityValue(rapidSwingEvidence.interruption)
                        .accessibilityIdentifier("ui-test.panel-rapid-swing.evidence")
                }
                #endif
                PanelBoard(game: game, counts: counts, exposedScrews: exposedScrews,
                           settlingCounts: settlingCounts, displayingBoard: displayingBoard,
                           playing: session.playing, queuedScrew: session.queuedScrew,
                           undoIsWaiting: session.queuedUndoCount > 0,
                           settlingScrews: session.settlingScrews,
                           reducedMotion: session.reducedMotion, remove: session.remove)
                    #if DEBUG
                    .environment(\.panelReleaseInterruption, session.level?.id == "level-02" ? releaseInterruption : nil)
                    #endif
                    .accessibilityHidden(true, isEnabled: !session.playing)
                if displayingBoard {
                    if undoInHeading {
                        rack(game)
                    } else {
                        rackWithUndo(game)
                    }
                    if game.panels.count > 1 {
                        PanelCountsView(counts: counts, settlingCounts: settlingCounts)
                    }
                }
            }
            .environment(\.panelMaterial, session.material)
            .onChange(of: recovery) { _, message in
                if let message, session.playing {
                    UIAccessibility.post(notification: .announcement, argument: message)
                }
            }
            .onChange(of: screwsLeft) { previous, remaining in
                guard remaining < previous, game.outcome == .playing,
                      session.playing, recovery == nil, let reveal else { return }
                UIAccessibility.post(notification: .announcement, argument: reveal)
            }
        }
    }

    #if DEBUG
    private var interruptionScrew: Screw? {
        guard session.level?.id == "level-02", let game = session.game,
              game.parked.count == 1, game.parked[0].panel == 1, game.parked[0].cell == 18 else { return nil }
        return game.exposed.first { $0.panel == 1 && $0.cell == 8 }
    }

    private func armRelease(_ screw: Screw, fixture: PanelReleaseInterruption) {
        guard fixture.arm() else { return }
        let request = session.request
        // Schedule the real move so XCTest can go Home without waiting for an
        // accessibility query against the animating board.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            guard session.playing, session.request == request, interruptionScrew == screw else { return }
            fixture.startRelease()
            session.remove(screw)
        }
    }

    private func replayRapidSwing(interruption: String = "", then: (@MainActor () -> Void)? = nil) {
        guard let request = session.request, let game = session.game, game.parked.isEmpty,
              let bar = game.exposed.first(where: { $0.panel == 0 && $0.cell == 8 }),
              let plus = game.exposed.first(where: { $0.panel == 1 && $0.cell == 16 }) else { return }
        rapidSwingEvidence = nil
        rapidUndoEvidence = nil
        session.remove(bar)
        // XCUI normally waits for animations between separate taps. Deliver
        // the second input to the same handler while the real board is moving.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
            guard session.playing, session.request == request, session.game?.parked == [bar] else { return }
            session.remove(plus)
            let label = session.queuedScrew == plus ? "Queued during swing" : "Tap did not wait"
            rapidSwingEvidence = (label, interruption)
            then?()
        }
    }

    private func replayRapidUndo() {
        guard let request = session.request, let game = session.game, game.outcome == .blocked,
              let bar = game.parked.first, bar.panel == 0, bar.cell == 8 else { return }
        rapidUndoEvidence = nil
        session.undo()
        // XCTest waits for animation between independent button presses.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
            guard session.playing, session.request == request else { return }
            guard session.game?.parked == [bar] else {
                rapidUndoEvidence = "First Undo did not start the reverse"
                return
            }
            session.undo()
            rapidUndoEvidence = session.queuedUndoCount == 1 && session.game?.parked == [bar]
                ? "Undo waiting during reverse" : "Second Undo played before the reverse ended"
        }
    }

    private func replayRestoredScrew() {
        guard let request = session.request, let parked = session.game?.parked, parked.count == 2,
              let bar = parked.first, bar.panel == 0, bar.cell == 8,
              let plus = parked.last, plus.panel == 1, plus.cell == 16 else { return }
        restoredScrewEvidence = nil
        session.undo()
        if session.reducedMotion {
            let ready = session.game?.exposed.contains(plus) == true && !session.settlingScrews.contains(plus)
            restoredScrewEvidence = ready ? "Restored screw ready with Reduce Motion" : "Restored screw still waiting"
            return
        }
        // Probe before XCTest can see the settled board. Attempt the same
        // action a stale tap at the fixed target would deliver.
        let delay = liveMotionReplay == nil ? 0.06 : 0.25
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            guard session.playing, session.request == request else { return }
            let held = session.settlingScrews.contains(plus)
            if let liveMotionReplay {
                guard held, let lastBar = session.game?.exposed.first(where: { $0.panel == bar.panel }) else {
                    restoredScrewEvidence = "Missed the reverse"
                    return
                }
                session.remove(lastBar)
                guard session.queuedScrew == lastBar, session.game?.parked == [bar] else {
                    restoredScrewEvidence = "Bar did not wait"
                    return
                }
                restoredScrewEvidence = "Bar queued during reverse"
                liveMotionReplay.wrappedValue = true
                return
            }
            session.remove(plus)
            let rejected = session.game?.parked == [bar] && session.queuedScrew == nil
            restoredScrewEvidence = held && rejected
                ? "Restored screw held during reverse" : "Restored screw was not held during reverse"
        }
    }

    private var isSameStripUndoReplay: Bool {
        session.level?.id == "level-04"
            && ProcessInfo.processInfo.arguments.contains("--ui-test-panel-same-strip-undo")
    }

    private var sameStripParkedScrews: [Screw]? {
        guard let game = session.game, game.remaining == [0], game.parked.map(\.cell) == [5, 7] else { return nil }
        return game.parked
    }

    private func replaySameStripUndo() {
        guard let request = session.request, let parked = sameStripParkedScrews else { return }
        sameStripUndoEvidence = nil
        session.undo()
        // Deliver the second Undo before XCTest would press it on an idle app.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
            guard session.playing, session.request == request else { return }
            let firstHeld = session.game?.parked == [parked[0]] && session.settlingScrews == [parked[1]]
            session.undo()
            guard let game = session.game else { return }
            let bothHeld = firstHeld && game.parked.isEmpty && session.settlingScrews == Set(parked)
            let settling = game.exposed.filter { session.settlingScrews.contains($0) }.count
            let summary = game.panelCounts.first?.spokenCount(settling: settling) ?? ""
            sameStripUndoEvidence = (bothHeld ? "Both Bar screws held during reverse" : "Bar screws did not wait together",
                                     summary)
        }
    }
    #endif

    @ViewBuilder
    private func boardHeading(_ game: PanelGame) -> some View {
        let heading = ShellHeading("Board \(session.number) of \(session.total)", id: "shell.play")
        if undoInHeading {
            heading
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) { headingActions(game) }
                VStack(spacing: 12) { headingActions(game) }
            }
        } else if let pauseGameplay {
            let pause = BoardPauseButton(action: pauseGameplay)
            ViewThatFits(in: .horizontal) {
                HStack {
                    heading.fixedSize()
                    Spacer(minLength: 12)
                    pause.fixedSize(horizontal: true, vertical: false)
                }
                VStack(alignment: .leading, spacing: 12) {
                    heading
                    pause
                }
            }
        } else {
            heading
        }
    }

    @ViewBuilder
    private func headingActions(_ game: PanelGame) -> some View {
        if let pauseGameplay {
            headingAction("Pause", color: .teal, action: pauseGameplay)
                .accessibilityIdentifier("shell.pause")
                .accessibilityHint("Resume from the same position.")
        }
        headingAction("Undo", color: .accentColor, action: session.undo)
            .modifier(UndoAvailability(queued: session.queuedUndoCount, available: game.undoCount))
            .accessibilityIdentifier("panel.undo")
    }

    // Reserve the row for the two full-size words. The system bordered
    // buttons add enough padding to push the middle screws off the phone.
    private func headingAction(_ title: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 44)
                .padding(.horizontal, 8)
                .padding(.vertical, 10)
        }
        .buttonStyle(BoardActionStyle(fill: color.opacity(0.18)))
    }

    private func rackWithUndo(_ game: PanelGame) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 16) {
                rack(game).fixedSize()
                Spacer()
                undo(game).fixedSize(horizontal: true, vertical: false)
            }
            VStack(alignment: .leading, spacing: 12) {
                rack(game)
                undo(game)
            }
        }
    }

    private func rack(_ game: PanelGame) -> some View {
        let parked = game.parked
        let names = parked.map { PanelStyle.names[$0.panel] }.joined(separator: ", ")
        return HStack(spacing: 8) {
            Text("Rack").font(.headline)
            ForEach(0..<game.capacity, id: \.self) { slot in
                ZStack {
                    Circle().fill(session.material.palette.ink)
                        .overlay(Circle().strokeBorder(.secondary, lineWidth: 1.5))
                    if slot < parked.count {
                        ScrewHead(panel: parked[slot].panel, size: 31)
                    }
                }
                .frame(width: 34, height: 34)
            }
        }
        .frame(minHeight: 44)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Rack")
        .accessibilityValue("\(parked.count) of \(game.capacity) holes filled. \(names)")
        .accessibilityIdentifier("panel.rack")
    }

    private func undo(_ game: PanelGame) -> some View {
        Button(action: session.undo) {
            Label("Undo", systemImage: "arrow.uturn.backward")
                .font(.headline)
                .frame(minHeight: 44)
                .padding(.horizontal, 12)
        }
        .buttonStyle(BoardActionStyle(fill: Color(.secondarySystemGroupedBackground)))
        .modifier(UndoAvailability(queued: session.queuedUndoCount, available: game.undoCount))
        .accessibilityIdentifier("panel.undo")
    }
}

private struct UndoAvailability: ViewModifier {
    let queued: Int
    let available: Int

    private var spokenStatus: String {
        switch queued {
        case 0: return ""
        case 1: return "Waiting to undo one move"
        default: return "Waiting to undo \(queued) moves"
        }
    }

    func body(content: Content) -> some View {
        content
            .disabled(queued >= available)
            .accessibilityValue(spokenStatus)
            .overlay(alignment: .topTrailing) {
                if queued > 0 { SwingWaitBadge() }
            }
    }
}

private struct SwingWaitBadge: View {
    var body: some View {
        Image(systemName: "hourglass")
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(.black)
            .frame(width: 18, height: 18)
            .background(.white, in: Circle())
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// The plain button style dims the entire disabled label below readable contrast.
private struct BoardActionStyle: ButtonStyle {
    let fill: Color
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(Color.primary.opacity(isEnabled ? 1 : 0.7))
            .background(isEnabled ? fill : Color.primary.opacity(0.05), in: Capsule())
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

struct PanelLegendMark: View {
    @Environment(\.panelMaterial) private var material
    let panel: Int
    @ScaledMetric(relativeTo: .subheadline) private var scaledSide: CGFloat = 28

    var body: some View {
        // Leave room for the covered count even in a narrow, single-column legend.
        let side = min(64, max(28, scaledSide))
        Image(systemName: PanelStyle.marks[panel])
            .font(.system(size: side / 2, weight: .black))
            .foregroundStyle(material.palette.ink)
            .frame(width: side, height: side)
            .background(material.palette.panels[panel], in: RoundedRectangle(cornerRadius: side / 4))
    }
}

/// Keep the legend below the rack so changing counts never resize the playfield.
private struct PanelCountsView: View {
    let counts: [PanelGame.PanelCount]
    let settlingCounts: [Int: Int]
    @ScaledMetric(relativeTo: .subheadline) private var columnWidth: CGFloat = 104
    @ScaledMetric(relativeTo: .subheadline) private var markSpacing: CGFloat = 6

    var body: some View {
        PanelLegendLayout(minimumColumnWidth: min(columnWidth, 260)) {
            ForEach(counts, id: \.panel) { count in
                HStack(spacing: min(markSpacing, 12)) {
                    PanelLegendMark(panel: count.panel)
                        .accessibilityLabel("\(PanelStyle.names[count.panel]) panel")
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(count.left) left").font(.subheadline.bold())
                        Text(count.legendStatus(settling: settlingCounts[count.panel, default: 0]))
                            .font(.caption)
                    }
                    .monospacedDigit()
                    .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("panel.legend.\(count.panel)")
            }
        }
        .frame(maxWidth: 440)
        .frame(maxWidth: .infinity)
    }
}

/// At most six entries. Keep them mounted when text scaling moves the legend below the fold.
private struct PanelLegendLayout: Layout {
    let minimumColumnWidth: CGFloat
    private let columnSpacing: CGFloat = 8
    private let rowSpacing: CGFloat = 10

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard !subviews.isEmpty else { return .zero }
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? minimumColumnWidth
        let layout = measure(width: width, subviews: subviews)
        let height = layout.rowHeights.reduce(0, +) + CGFloat(layout.rowHeights.count - 1) * rowSpacing
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let layout = measure(width: bounds.width, subviews: subviews)
        let cellProposal = ProposedViewSize(width: layout.columnWidth, height: nil)
        var y = bounds.minY
        for (index, view) in subviews.enumerated() {
            let column = index % layout.columns
            let x = bounds.minX + CGFloat(column) * (layout.columnWidth + columnSpacing)
            view.place(at: CGPoint(x: x, y: y), anchor: .topLeading, proposal: cellProposal)
            if column == layout.columns - 1 {
                y += layout.rowHeights[index / layout.columns] + rowSpacing
            }
        }
    }

    private func measure(width: CGFloat, subviews: Subviews) -> (columns: Int, columnWidth: CGFloat, rowHeights: [CGFloat]) {
        let columns = max(1, Int((width + columnSpacing) / (minimumColumnWidth + columnSpacing)))
        let columnWidth = (width - CGFloat(columns - 1) * columnSpacing) / CGFloat(columns)
        let proposal = ProposedViewSize(width: columnWidth, height: nil)
        var rowHeights = [CGFloat](repeating: 0, count: (subviews.count + columns - 1) / columns)
        for (index, view) in subviews.enumerated() {
            let row = index / columns
            rowHeights[row] = max(rowHeights[row], view.sizeThatFits(proposal).height)
        }
        return (columns, columnWidth, rowHeights)
    }
}

private struct ScrewHead: View {
    @Environment(\.panelMaterial) private var material
    let panel: Int
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle().fill(material.palette.ink)
            Circle()
                .fill(LinearGradient(colors: material.palette.screw,
                                     startPoint: material == .futureMechanics ? .top : .topLeading,
                                     endPoint: material == .futureMechanics ? .bottom : .bottomTrailing))
                .padding(size * 0.07)
            Image(systemName: PanelStyle.marks[panel])
                .font(.system(size: size * 0.42, weight: .black))
                .foregroundStyle(material.palette.ink)
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.35), radius: 1, y: 1.5)
    }
}

private struct HingedPanel: AnimatableModifier {
    private var angle: Double
    private var pivotX: Double
    private var pivotY: Double
    private let settledAngle: Double
    private let overshootDegrees: Double
    private let swing: PanelSwing?

    init(angle: Double, anchor: UnitPoint, overshootDegrees: Double, swing: PanelSwing?) {
        self.angle = angle
        pivotX = Double(anchor.x) * angle
        pivotY = Double(anchor.y) * angle
        settledAngle = angle
        self.overshootDegrees = overshootDegrees
        self.swing = swing
    }

    var animatableData: AnimatablePair<Double, AnimatablePair<Double, Double>> {
        get { AnimatablePair(angle, AnimatablePair(pivotX, pivotY)) }
        set {
            angle = newValue.first
            pivotX = newValue.second.first
            pivotY = newValue.second.second
        }
    }

    func body(content: Content) -> some View {
        // At rest a flat strip has no pivot. Weight by the rotation so the
        // screw stays pinned during both the swing and the reverse into Undo.
        let anchor = abs(angle) > 0.001
            ? UnitPoint(x: CGFloat(pivotX / angle), y: CGFloat(pivotY / angle))
            : .center
        return content.rotationEffect(.degrees(renderedAngle), anchor: anchor)
    }

    private var renderedAngle: Double {
        if let swing { return swing.angle(for: angle) }
        guard settledAngle != 0 else { return angle }
        let direction = settledAngle > 0 ? 1.0 : -1.0
        let excess = direction * (angle - settledAngle)
        guard excess > 0 else { return angle }
        guard overshootDegrees > 0 else { return settledAngle }
        // Ease into the clearance limit instead of flattening the spring's
        // rebound at a hard cap. The weighted pivot still uses the raw angle.
        return settledAngle + direction * overshootDegrees * tanh(excess / overshootDegrees)
    }
}

private struct FallingPanel: AnimatableModifier {
    var progress: Double
    let drop: CGFloat
    let drift: CGFloat
    let turn: Double
    let contactDrop: CGFloat?
    let unit: CGFloat
    let center: UnitPoint
    let sample: ((Double) -> Void)?

    var animatableData: Double {
        get { progress }
        set {
            progress = newValue
            sample?(newValue)
        }
    }

    func body(content: Content) -> some View {
        let time = min(max(progress, 0), 1)
        let freeDrop = drop * CGFloat(time * time)
        let motion: (down: CGFloat, sideways: CGFloat, turn: Double, tilt: Double)
        if let contactDrop {
            let hitTime = sqrt(Double(contactDrop / drop))
            let afterHit = max(0, (time - hitTime) / (1 - hitTime))
            let tipShare = 0.26
            let tipProgress = min(afterHit / tipShare, 1)
            let tip = sin(tipProgress * .pi / 2)
            let descent = max(0, (afterHit - tipShare) / (1 - tipShare))
            // Recoil and tip over the support before travelling down again.
            let recoil = unit * 0.10 * CGFloat(sin(.pi * tipProgress))
            let down = time <= hitTime ? freeDrop
                : contactDrop + (drop - contactDrop) * CGFloat(descent * descent) - recoil
            motion = (down, drift * CGFloat(tip), turn * tip, 52 * tip)
        } else {
            motion = (freeDrop, drift * CGFloat(time), turn * time, 0)
        }
        let visible = 1 - max(0, (time - 0.84) / 0.16)
        return content
            .rotationEffect(.degrees(motion.turn), anchor: center)
            .rotation3DEffect(.degrees(motion.tilt), axis: (x: 1, y: 0, z: 0),
                              anchor: center, perspective: 0.4)
            .offset(x: motion.sideways, y: motion.down)
            .opacity(visible)
    }
}

/// Native buttons cover whole grid cells. Only exposed screws accept input.
private struct PanelBoard: View {
    @Environment(\.panelMaterial) private var material
    #if DEBUG
    @Environment(\.panelReleaseInterruption) private var releaseInterruption
    #endif
    let game: PanelGame
    let counts: [PanelGame.PanelCount]
    let exposedScrews: [Screw]
    let settlingCounts: [Int: Int]
    let displayingBoard: Bool
    let playing: Bool
    let queuedScrew: Screw?
    let undoIsWaiting: Bool
    let settlingScrews: Set<Screw>
    let reducedMotion: Bool
    let remove: (Screw) -> Void
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    private let side = PanelGame.side
    private let artworkPadding: CGFloat = 10

    private var releaseAnimation: Animation? {
        guard displayingBoard, !reducedMotion else { return nil }
        #if DEBUG
        if releaseInterruption?.started == true, !game.remaining.contains(1) {
            return .linear(duration: PanelReleaseInterruption.duration)
        }
        #endif
        return .linear(duration: Double(UnscrewTitleGameplayView.panelFallMilliseconds) / 1_000)
    }

    private func hingeAnimation(for hinge: PanelHinge?, swing: PanelSwing?) -> Animation? {
        guard displayingBoard, !reducedMotion else { return nil }
        if swing != nil { return .easeInOut(duration: 0.82) }
        guard let hinge, hinge.angleDegrees != 0 else { return .easeOut(duration: 0.28) }
        if hinge.isRestingOnPanel {
            // Pick up speed away from the anchor, then stop on contact.
            // A spring could carry the strip beyond the model's contact pose.
            let duration = min(0.72, max(0.20, 0.72 * sqrt(abs(hinge.angleDegrees) / 90)))
            return .timingCurve(0.48, 0.02, 0.80, 0.55, duration: duration)
        }
        return .spring(response: 0.88, dampingFraction: 0.50)
    }

    private func releaseTransition(for panel: Int, hinge: PanelHinge?, fallingContact: PanelFallContact?,
                                   size: CGSize, unit: CGFloat, inset: Int) -> AnyTransition {
        guard !reducedMotion, size.width > 0, size.height > 0 else { return .identity }
        let cells = game.panels[panel].cells
        let first = center(cells[0], unit, inset)
        let last = center(cells[cells.count - 1], unit, inset)
        let hingeAngle = CGFloat(hinge?.angleDegrees ?? 0) * .pi / 180
        var midpoint = CGPoint(x: (first.x + last.x) / 2, y: (first.y + last.y) / 2)
        if let hinge {
            let pivot = center(hinge.pivot, unit, inset)
            let dx = midpoint.x - pivot.x
            let dy = midpoint.y - pivot.y
            midpoint = CGPoint(x: pivot.x + dx * cos(hingeAngle) - dy * sin(hingeAngle),
                               y: pivot.y + dx * sin(hingeAngle) + dy * cos(hingeAngle))
        }
        let anchor = unitPoint(midpoint, in: size)
        let angle = atan2(last.y - first.y, last.x - first.x) + hingeAngle
        let halfWidth = unit * PanelGame.stripWidth / 2
        let halfLength = hypot(last.x - first.x, last.y - first.y) / 2 + halfWidth
        let radius = hypot(halfLength, halfWidth)
        let topEdge = abs(sin(angle)) * halfLength + abs(cos(angle)) * halfWidth
        let tumble = 22.0
        let tumbleReach = 2 * radius * sin(tumble * .pi / 360)
        // Travel only far enough to clear the bottom edge, including the tumble.
        let drop = max(unit, size.height + artworkPadding - midpoint.y + min(radius, topEdge + tumbleReach))
        let contact = fallingContact.flatMap { $0.distance * unit < drop ? $0 : nil }
        let deflectsRight = contact?.deflectsRight ?? (anchor.x >= 0.5)
        let direction = deflectsRight ? 1.0 : -1.0
        #if DEBUG
        let sample = panel == 1 ? releaseInterruption?.sample : nil
        #else
        let sample: ((Double) -> Void)? = nil
        #endif
        let held = FallingPanel(progress: 0, drop: drop,
                                drift: CGFloat(direction) * unit * (contact == nil ? 0.20 : 0.48),
                                turn: direction * tumble, contactDrop: contact.map { $0.distance * unit }, unit: unit,
                                center: anchor, sample: sample)
        var fallen = held
        fallen.progress = 1
        return .asymmetric(insertion: .identity, removal: .modifier(active: fallen, identity: held))
    }

    private var layoutSummary: String {
        counts.map { count in
            let name = PanelStyle.names[count.panel]
            let contact = game.hinge(for: count.panel)?.isRestingOnPanel == true
                ? " \(name) panel is resting against another panel." : ""
            return "\(name) panel, \(count.spokenCount(settling: settlingCounts[count.panel, default: 0])).\(contact)"
        }.joined(separator: " ")
    }

    var body: some View {
        // Reserve the rows occupied by any authored pose. Contacts and the rack
        // stay in place while a panel pivots, falls, or returns through Undo.
        let occupied = game.possibleOccupiedRows
        let inset = occupied.lowerBound
        let rows = occupied.count
        GeometryReader { proxy in
            let unit = proxy.size.width / CGFloat(side)
            ZStack(alignment: .topLeading) {
                if playing {
                    // Describe the fixed board bounds. Moving artwork can
                    // extend beyond them even when its visible pixels clip.
                    Color.clear
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .allowsHitTesting(false)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Panel layout")
                        .accessibilityValue(layoutSummary)
                        .accessibilityHint(settlingScrews.isEmpty ? "Select a screw by its panel mark, row and column"
                                           : "Restored screws become available when their panels settle")
                        .accessibilityIdentifier("panel.layout")
                }
                ZStack(alignment: .topLeading) {
                    // Draw the pegboard in one pass so individual decorative
                    // dots cannot become five-point accessibility targets.
                    Canvas { context, _ in
                        for cell in (inset * side)..<((occupied.upperBound + 1) * side) {
                            let point = center(cell, unit, inset)
                            let dot = CGRect(x: point.x - 2.5, y: point.y - 2.5, width: 5, height: 5)
                            context.fill(Path(ellipseIn: dot), with: .color(.white.opacity(0.17)))
                        }
                    }
                    ForEach(game.remaining, id: \.self) { index in
                        let hinge = game.hinge(for: index)
                        let swing = game.coupledSwing(for: index)
                        let contact = game.fallContact(for: index)
                        let pivot = hinge.map { center($0.pivot, unit, inset) }
                        let anchor = pivot.map { unitPoint($0, in: proxy.size) } ?? .center
                        strip(index, unit, inset)
                            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
                            .modifier(HingedPanel(angle: hinge?.angleDegrees ?? 0, anchor: anchor,
                                                  overshootDegrees: hinge?.overshootDegrees ?? 0, swing: swing))
                            .animation(hingeAnimation(for: hinge, swing: swing), value: hinge)
                            // A strip that can tip on release draws in front of
                            // its support while remaining within its own layer.
                            .zIndex(Double(game.panels[index].layer) + (contact == nil ? 0 : 0.5))
                            .transition(releaseTransition(for: index, hinge: hinge, fallingContact: contact,
                                                          size: proxy.size, unit: unit, inset: inset))
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
                .animation(releaseAnimation, value: game.remaining)
                // Rebuild the artwork at its endpoint when motion stops.
                .id(displayingBoard)
                .id(reducedMotion)
                .padding(artworkPadding)
                .clipped()
                .padding(-artworkPadding)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                ForEach(exposedScrews.filter { !settlingScrews.contains($0) }, id: \.self) { screw in
                    let point = center(screw.cell, unit, inset)
                    let head = ScrewHead(panel: screw.panel, size: unit * 0.66)
                    let isQueued = screw == queuedScrew
                    let panelCount = counts.first { $0.panel == screw.panel }
                    let spokenCount = panelCount?.spokenCount(settling: settlingCounts[screw.panel, default: 0]) ?? ""
                    Group {
                        if playing {
                            Button { remove(screw) } label: {
                                head.frame(width: unit, height: unit)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .disabled(game.outcome != .playing || queuedScrew != nil || undoIsWaiting)
                            .accessibilityLabel("\(PanelStyle.names[screw.panel]) panel, screw at row \(screw.cell / side + 1), column \(screw.cell % side + 1)")
                            .accessibilityValue(isQueued ? "Waiting for the swing to finish" : spokenCount)
                            .accessibilityHint("Moves the screw to the rack")
                            .accessibilityIdentifier("panel.screw.\(screw.panel).\(screw.cell)")
                        } else {
                            head.frame(width: unit, height: unit).accessibilityHidden(true)
                        }
                    }
                    .overlay(alignment: .bottomTrailing) {
                        if isQueued { SwingWaitBadge() }
                    }
                    // Keep the accessibility frame at the size of this cell.
                    .offset(x: point.x - unit / 2, y: point.y - unit / 2)
                }
            }
        }
        .aspectRatio(CGFloat(side) / CGFloat(rows), contentMode: .fit)
        .padding(10)
        .background {
            PanelTexture(material: material, board: true)
                .clipShape(RoundedRectangle(cornerRadius: 22))
        }
        .background(
            LinearGradient(colors: material.palette.board, startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 22)
        )
        // Leave room to see the rack with the board on short screens.
        .frame(maxWidth: maximumWidth(rows: rows))
        .frame(maxWidth: .infinity)
    }

    private func center(_ cell: Int, _ unit: CGFloat, _ inset: Int) -> CGPoint {
        CGPoint(x: (CGFloat(cell % side) + 0.5) * unit, y: (CGFloat(cell / side - inset) + 0.5) * unit)
    }

    private func unitPoint(_ point: CGPoint, in size: CGSize) -> UnitPoint {
        guard size.width > 0, size.height > 0 else { return .center }
        return UnitPoint(x: point.x / size.width, y: point.y / size.height)
    }

    private func maximumWidth(rows: Int) -> CGFloat {
        if verticalSizeClass == .compact {
            // Leave room for the rack when a gravity pose adds rows.
            // The board has 20 points of padding and a 44-point minimum cell.
            let cellWidth = max(44, 208 / CGFloat(rows))
            return min(300, 20 + cellWidth * CGFloat(side))
        }
        if rows > 3, horizontalSizeClass == .compact, !displayingBoard || dynamicTypeSize.isAccessibilitySize {
            // Leave room for Restart below the paused preview, or the rack
            // during large-text play. Each playable cell is still 48 points.
            return 260
        }
        return 440
    }

    private func strip(_ index: Int, _ unit: CGFloat, _ inset: Int) -> some View {
        let panel = game.panels[index]
        let first = center(panel.cells[0], unit, inset)
        let last = center(panel.cells[panel.cells.count - 1], unit, inset)
        let color = material.palette.panels[index]
        let shape = RoundedRectangle(cornerRadius: unit * 0.25, style: .continuous)
        return ZStack(alignment: .topLeading) {
            shape.fill(color.gradient)
                .overlay { PanelTexture(material: material).clipShape(shape) }
                .overlay(shape.strokeBorder(.white.opacity(0.48), lineWidth: 1.5))
                .background(shape.fill(color).brightness(-0.2).offset(y: 3))
                .shadow(color: .black.opacity(0.38), radius: 2, y: 4)
                .frame(width: last.x - first.x + unit * PanelGame.stripWidth,
                       height: last.y - first.y + unit * PanelGame.stripWidth)
                .position(x: (first.x + last.x) / 2, y: (first.y + last.y) / 2)
            ForEach(panel.screws, id: \.self) { cell in
                ZStack {
                    Circle().fill(material.palette.ink)
                        .overlay(Circle().strokeBorder(.black.opacity(0.3), lineWidth: 3))
                        .frame(width: unit * 0.30, height: unit * 0.30)
                    if settlingScrews.contains(where: { $0.panel == index && $0.cell == cell }) {
                        ScrewHead(panel: index, size: unit * 0.66)
                            .transition(.identity)
                    }
                }
                .position(center(cell, unit, inset))
            }
        }
    }
}

// Decoration stays below every hole and screw, including after a panel is removed.
private struct PanelTexture: View {
    let material: PanelMaterial
    var board = false

    var body: some View {
        if material != .futureMechanics {
            Canvas { context, size in
                // Run the grain and stems along the long edge of each strip.
                var width = size.width, height = size.height
                if height > width {
                    context.translateBy(x: width, y: 0)
                    context.rotate(by: .degrees(90))
                    swap(&width, &height)
                }
                guard width > 0, height > 0 else { return }
                if material == .steelMagnolia {
                    steel(context, width, height)
                    return
                }
                let rows = board ? max(1, Int(height / 64)) : 1
                let band = height / CGFloat(rows)
                for row in 0..<rows {
                    let offset = row.isMultiple(of: 2) ? width * 0.36 : width * 0.68
                    if material == .woodCarpentry {
                        wood(context, width, band, knot: offset)
                    } else {
                        sprig(context, width, band, start: row.isMultiple(of: 2) ? 0 : -band / 2)
                    }
                    context.translateBy(x: 0, y: band)
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    private func wood(_ context: GraphicsContext, _ w: CGFloat, _ h: CGFloat, knot: CGFloat) {
        if board {
            context.fill(Path(CGRect(x: 0, y: 0, width: w, height: 1.5)), with: .color(.black.opacity(0.32)))
        }
        var grain = Path()
        for line in 1...10 {
            let y = h * CGFloat(line) / 11
            let bend = (line < 6 ? -1 : 1) * h * 0.14
            grain.move(to: CGPoint(x: 0, y: y))
            grain.addCurve(to: CGPoint(x: knot, y: y + bend),
                           control1: CGPoint(x: knot * 0.6, y: y - bend),
                           control2: CGPoint(x: knot - h * 0.5, y: y + bend))
            grain.addCurve(to: CGPoint(x: w, y: y),
                           control1: CGPoint(x: knot + h * 0.55, y: y + bend),
                           control2: CGPoint(x: w * 0.8, y: y - bend * 0.6))
        }
        for r in [h * 0.06, h * 0.13] {
            grain.addEllipse(in: CGRect(x: knot - r * 2.4, y: h / 2 - r, width: r * 4.8, height: r * 2))
        }
        let stain = board ? Color.white.opacity(0.09) : material.palette.ink.opacity(0.17)
        context.stroke(grain, with: .color(stain), lineWidth: 1)
    }

    private func sprig(_ context: GraphicsContext, _ w: CGFloat, _ h: CGFloat, start: CGFloat) {
        let foliage = board ? material.palette.panels[0].opacity(0.14) : material.palette.ink.opacity(0.27)
        let fruit = Color(red: 0.82, green: 0.12, blue: 0.29).opacity(board ? 0.5 : 0.72)
        var stem = Path(), leaves = Path(), berries = Path()
        stem.move(to: CGPoint(x: start, y: h / 2))
        for x in stride(from: start, to: w, by: h) {
            let root = CGPoint(x: x + h * 0.5, y: h * 0.5)
            stem.addCurve(to: CGPoint(x: x + h, y: h / 2),
                          control1: CGPoint(x: x + h * 0.3, y: h * 0.8),
                          control2: CGPoint(x: x + h * 0.7, y: h * 0.2))
            for sign: CGFloat in [-1, 1] {
                let tip = CGPoint(x: root.x + h * 0.32, y: root.y + h * 0.3 * sign)
                leaves.move(to: root)
                leaves.addQuadCurve(to: tip, control: CGPoint(x: root.x, y: tip.y))
                leaves.addQuadCurve(to: root, control: CGPoint(x: tip.x, y: root.y))
            }
            berries.addEllipse(in: CGRect(x: x + h * 0.32, y: h * 0.38, width: h * 0.13, height: h * 0.13))
            berries.addEllipse(in: CGRect(x: x + h * 0.23, y: h * 0.31, width: h * 0.10, height: h * 0.10))
        }
        context.stroke(stem, with: .color(foliage), lineWidth: 1.5)
        context.fill(leaves, with: .color(foliage))
        context.fill(berries, with: .color(fruit))
    }

    private func steel(_ context: GraphicsContext, _ w: CGFloat, _ h: CGFloat) {
        var lines = Path()
        for y in stride(from: CGFloat(1), to: h, by: 2.5) {
            lines.move(to: CGPoint(x: 0, y: y))
            lines.addLine(to: CGPoint(x: w, y: y))
        }
        context.stroke(lines, with: .color(.white.opacity(0.15)), lineWidth: 0.55)
        let glint = board ? 0.13 : 0.34
        let shine = Gradient(colors: [.clear, .white.opacity(glint), .clear, .white.opacity(glint / 2), .clear])
        context.fill(Path(CGRect(x: 0, y: 0, width: w, height: h)),
                     with: .linearGradient(shine, startPoint: .zero, endPoint: CGPoint(x: w * 0.8, y: h * 0.5)))
        guard board else { return }
        // Etch a pair of magnolias into opposite corners of the backplate.
        let radius = h * 0.22
        for edge: CGFloat in [0.12, 0.88] {
            var blossom = context
            blossom.translateBy(x: w * edge, y: h * edge)
            var petal = Path()
            petal.move(to: .zero)
            petal.addCurve(to: CGPoint(x: 0, y: -radius),
                           control1: CGPoint(x: -radius * 0.34, y: -radius * 0.4),
                           control2: CGPoint(x: -radius * 0.4, y: -radius * 0.94))
            petal.addCurve(to: .zero,
                           control1: CGPoint(x: radius * 0.4, y: -radius * 0.76),
                           control2: CGPoint(x: radius * 0.25, y: -radius * 0.28))
            for _ in 0..<7 {
                blossom.rotate(by: .degrees(360.0 / 7))
                blossom.fill(petal, with: .color(material.palette.panels[1].opacity(0.15)))
                blossom.stroke(petal, with: .color(.white.opacity(0.23)), lineWidth: 1)
            }
        }
    }
}
