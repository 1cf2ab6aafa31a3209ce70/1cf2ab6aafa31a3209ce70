import GamePlatform
import SwiftUI
import UnscrewContent

private enum PanelStyle {
    static let colors: [Color] = [
        Color(red: 0.19, green: 0.80, blue: 0.72), Color(red: 1.0, green: 0.54, blue: 0.30),
        Color(red: 0.99, green: 0.80, blue: 0.30), Color(red: 0.65, green: 0.59, blue: 1.0),
        Color(red: 0.38, green: 0.72, blue: 1.0), Color(red: 0.98, green: 0.49, blue: 0.63)
    ]
    static let marks = ["minus", "plus", "triangle.fill", "square.fill", "star.fill", "hexagon.fill"]
    static let names = ["Bar", "Plus", "Triangle", "Square", "Star", "Hexagon"]
    static let ink = Color(red: 0.055, green: 0.10, blue: 0.16)
}

private extension PanelGame.PanelCount {
    var spokenCount: String {
        "\(left) \(left == 1 ? "screw" : "screws") left, \(covered) covered"
    }
}

struct UnscrewTitleGameplayView: View {
    @ObservedObject var session: UnscrewTitleSession
    @Environment(\.pauseGameplay) private var pauseGameplay
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    // Keep Undo in one place for the entire attempt, including before
    // the first move. A new warning must not insert another control.
    private var undoInHeading: Bool {
        horizontalSizeClass == .compact && dynamicTypeSize.isAccessibilitySize
    }

    private static let blocked = "Rack full. Undo a move or end the board."
    private static let recovery = "You can’t finish from here. Undo a move."

    private func tip(for game: PanelGame) -> String {
        switch session.level?.id {
        case "level-01":
            return game.parked.isEmpty ? "Tap either screw to put it in the rack." : "Take the other screw to release the panel."
        case "level-02":
            if game.remaining.count == 2 && game.parked.first?.panel == 0 {
                return "Undo the bar screw. The plus panel needs both rack holes."
            }
            return game.remaining.count == 2 ? "Remove the plus panel to uncover the hidden screw." : "The bar panel is free to unscrew."
        case "level-03":
            return "Finish one panel at a time to keep the rack from filling up."
        case "level-04":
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

    private func revealMessage(for screws: [Screw]) -> String? {
        guard !screws.isEmpty else { return nil }
        let names = Set(screws.map(\.panel)).sorted().map { PanelStyle.names[$0] }
        let marks = names.formatted(.list(type: .and))
        return screws.count == 1 ? "New \(marks) screw." : "New \(marks) screws."
    }

    var body: some View {
        if let game = session.game {
            let counts = game.panelCounts
            let needsUndo = game.canUndo && game.outcome == .playing && game.needsUndo
            let hint = needsUndo && session.level?.id != "level-02" ? Self.recovery : tip(for: game)
            let revealed = game.screwsRevealedByLastMove
            let reveal = revealMessage(for: revealed)
            // Keep the bottom row on screen at the largest phone text size.
            // Both prompts leave the same space for the board after a move.
            let compactPrompt = undoInHeading && session.level?.id == "level-06"
            let prompt = compactPrompt ? "Find a panel in full view." : hint
            VStack(alignment: .leading, spacing: compactPrompt ? 6 : 12) {
                if session.playing {
                    boardHeading(game)
                    if game.outcome == .blocked {
                        Label(Self.blocked, systemImage: "exclamationmark.triangle.fill")
                            .font(.headline)
                            .accessibilityIdentifier("panel.blocked")
                    } else if needsUndo {
                        Label(compactPrompt ? "Dead end. Use Undo." : hint, systemImage: "arrow.uturn.backward")
                            .font(.headline)
                            .accessibilityIdentifier("panel.tip")
                    } else {
                        ZStack(alignment: .topLeading) {
                            if let reveal {
                                // Keep the playfield in place as a hidden screw takes over a cell.
                                Text(prompt).hidden().accessibilityHidden(true)
                                let shortReveal = revealed.count == 1 ? "New screw in view." : "New screws in view."
                                Text(dynamicTypeSize.isAccessibilitySize ? shortReveal : reveal)
                                    .accessibilityHint(dynamicTypeSize.isAccessibilitySize ? reveal : "")
                                    .accessibilityIdentifier("panel.tip")
                            } else {
                                Text(prompt)
                                    .accessibilityHint(compactPrompt ? hint : "")
                                    .accessibilityIdentifier("panel.tip")
                            }
                        }
                    }
                }
                PanelBoard(game: game, counts: counts, reducedMotion: session.reducedMotion, remove: session.remove)
                    .disabled(!session.playing || game.outcome != .playing)
                    .accessibilityHidden(!session.playing)
                if session.playing {
                    if undoInHeading {
                        rack(game)
                    } else {
                        rackWithUndo(game)
                    }
                    if game.panels.count > 1 {
                        PanelCountsView(counts: counts)
                    }
                }
            }
            .onChange(of: game.outcome) { _, state in
                if state == .blocked {
                    UIAccessibility.post(notification: .announcement, argument: Self.blocked)
                }
            }
            .onChange(of: needsUndo) { _, needed in
                if needed && session.playing {
                    UIAccessibility.post(notification: .announcement, argument: hint)
                }
            }
            .onChange(of: game.remaining) { previous, remaining in
                guard remaining.count < previous.count, game.outcome == .playing,
                      session.playing, !needsUndo, let reveal else { return }
                UIAccessibility.post(notification: .announcement, argument: reveal)
            }
        }
    }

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
            .accessibilityIdentifier("panel.undo")
            .disabled(!game.canUndo)
    }

    // Reserve the row for the two full-size words. The system bordered
    // buttons add enough padding to push the middle screws off the phone.
    private func headingAction(_ title: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .foregroundStyle(Color.primary)
                .frame(maxWidth: .infinity, minHeight: 44)
                .padding(.horizontal, 8)
                .padding(.vertical, 10)
                .background(color.opacity(0.18), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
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
                    Circle().fill(PanelStyle.ink)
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
                .foregroundStyle(.primary)
                .frame(minHeight: 44)
                .padding(.horizontal, 12)
                .background(Color(.secondarySystemGroupedBackground), in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!game.canUndo)
        .accessibilityIdentifier("panel.undo")
    }
}

struct PanelLegendMark: View {
    let panel: Int
    @ScaledMetric(relativeTo: .subheadline) private var scaledSide: CGFloat = 28

    var body: some View {
        // Leave room for the covered count even in a narrow, single-column legend.
        let side = min(64, max(28, scaledSide))
        Image(systemName: PanelStyle.marks[panel])
            .font(.system(size: side / 2, weight: .black))
            .foregroundStyle(PanelStyle.ink)
            .frame(width: side, height: side)
            .background(PanelStyle.colors[panel], in: RoundedRectangle(cornerRadius: side / 4))
    }
}

/// Keep the legend below the rack so changing counts never resize the playfield.
/// The layout summary and each screw already speak this information.
private struct PanelCountsView: View {
    let counts: [PanelGame.PanelCount]
    @ScaledMetric(relativeTo: .subheadline) private var columnWidth: CGFloat = 104
    @ScaledMetric(relativeTo: .subheadline) private var markSpacing: CGFloat = 6

    var body: some View {
        // Once only one column fits, let it shrink on smaller phones.
        let column = GridItem(.adaptive(minimum: min(columnWidth, 260)), spacing: 8, alignment: .leading)
        LazyVGrid(columns: [column], alignment: .leading, spacing: 10) {
            ForEach(counts, id: \.panel) { count in
                HStack(spacing: min(markSpacing, 12)) {
                    PanelLegendMark(panel: count.panel)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(count.left) left").font(.subheadline.bold())
                        Text(count.covered == 0 ? "All visible" : "\(count.covered) covered")
                            .font(.caption)
                    }
                    .monospacedDigit()
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: 440)
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)
    }
}

private struct ScrewHead: View {
    let panel: Int
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle().fill(PanelStyle.ink)
            Circle()
                .fill(LinearGradient(colors: [.white, Color(white: 0.80)], startPoint: .top, endPoint: .bottom))
                .padding(size * 0.07)
            Image(systemName: PanelStyle.marks[panel])
                .font(.system(size: size * 0.42, weight: .black))
                .foregroundStyle(PanelStyle.ink)
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.35), radius: 1, y: 1.5)
    }
}

/// Native buttons cover whole grid cells. Only exposed screws accept input.
private struct PanelBoard: View {
    let game: PanelGame
    let counts: [PanelGame.PanelCount]
    let reducedMotion: Bool
    let remove: (Screw) -> Void
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    private let side = PanelGame.side

    private var layoutSummary: String {
        counts.map { count in
            "\(PanelStyle.names[count.panel]) panel, \(count.spokenCount)."
        }.joined(separator: " ")
    }

    var body: some View {
        // Keep the frame stable throughout a play, including undo.
        let inset = game.panels.flatMap(\.cells).allSatisfy { (side..<(side * (side - 1))).contains($0) } ? 1 : 0
        let rows = side - 2 * inset
        GeometryReader { proxy in
            let unit = proxy.size.width / CGFloat(side)
            ZStack(alignment: .topLeading) {
                ZStack(alignment: .topLeading) {
                    // Draw the pegboard in one pass so individual decorative
                    // dots cannot become five-point accessibility targets.
                    Canvas { context, _ in
                        for cell in (inset * side)..<((side - inset) * side) {
                            let point = center(cell, unit, inset)
                            let dot = CGRect(x: point.x - 2.5, y: point.y - 2.5, width: 5, height: 5)
                            context.fill(Path(ellipseIn: dot), with: .color(.white.opacity(0.17)))
                        }
                    }
                    ForEach(game.remaining, id: \.self) { index in
                        strip(index, unit, inset)
                            .zIndex(Double(index))
                            .transition(.opacity.combined(with: .offset(y: reducedMotion ? 0 : 10)))
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
                .animation(reducedMotion ? nil : .easeOut(duration: 0.16), value: game.remaining)
                .allowsHitTesting(false)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Panel layout")
                .accessibilityValue(layoutSummary)
                .accessibilityHint("Select a screw by its panel mark, row and column")
                .accessibilityIdentifier("panel.layout")
                ForEach(game.exposed, id: \.self) { screw in
                    Button { remove(screw) } label: {
                        ScrewHead(panel: screw.panel, size: unit * 0.66)
                            .frame(width: unit, height: unit)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(PanelStyle.names[screw.panel]) panel, screw at row \(screw.cell / side + 1), column \(screw.cell % side + 1)")
                    .accessibilityValue(counts.first { $0.panel == screw.panel }?.spokenCount ?? "")
                    .accessibilityHint("Moves the screw to the rack")
                    .accessibilityIdentifier("panel.screw.\(screw.panel).\(screw.cell)")
                    .position(center(screw.cell, unit, inset))
                }
            }
        }
        .aspectRatio(CGFloat(side) / CGFloat(rows), contentMode: .fit)
        .padding(10)
        .background(
            LinearGradient(colors: [Color(red: 0.14, green: 0.22, blue: 0.29), PanelStyle.ink],
                           startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 22)
        )
        // Leave room to see the rack with the board on short screens.
        .frame(maxWidth: verticalSizeClass == .compact ? 300 : 440)
        .frame(maxWidth: .infinity)
    }

    private func center(_ cell: Int, _ unit: CGFloat, _ inset: Int) -> CGPoint {
        CGPoint(x: (CGFloat(cell % side) + 0.5) * unit, y: (CGFloat(cell / side - inset) + 0.5) * unit)
    }

    private func strip(_ index: Int, _ unit: CGFloat, _ inset: Int) -> some View {
        let panel = game.panels[index]
        let first = center(panel.cells[0], unit, inset)
        let last = center(panel.cells[panel.cells.count - 1], unit, inset)
        let color = PanelStyle.colors[index]
        let shape = RoundedRectangle(cornerRadius: unit * 0.25, style: .continuous)
        return ZStack(alignment: .topLeading) {
            shape.fill(color.gradient)
                .overlay(shape.strokeBorder(.white.opacity(0.48), lineWidth: 1.5))
                .background(shape.fill(color).brightness(-0.2).offset(y: 3))
                .shadow(color: .black.opacity(0.38), radius: 2, y: 4)
                .frame(width: last.x - first.x + unit * 0.90, height: last.y - first.y + unit * 0.90)
                .position(x: (first.x + last.x) / 2, y: (first.y + last.y) / 2)
            ForEach(panel.screws, id: \.self) { cell in
                Circle().fill(PanelStyle.ink)
                    .overlay(Circle().strokeBorder(.black.opacity(0.3), lineWidth: 3))
                    .frame(width: unit * 0.30, height: unit * 0.30)
                    .position(center(cell, unit, inset))
            }
        }
    }
}
