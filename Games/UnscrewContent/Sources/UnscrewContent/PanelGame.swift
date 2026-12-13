/// A panel is a straight strip with a screw at each end. Cells are row-major.
public struct Panel: Codable, Equatable, Sendable {
    public let layer: Int
    public let screws: [Int]

    public var cells: [Int] {
        guard let start = screws.first, let end = screws.last else { return [] }
        let step = start / PanelGame.side == end / PanelGame.side ? 1 : PanelGame.side
        return Array(stride(from: start, through: end, by: step))
    }
}

/// A screw's identity includes its panel. A stale action cannot unscrew
/// another panel uncovered at the same cell.
public struct Screw: Equatable, Hashable, Sendable {
    public let panel: Int
    public let cell: Int
}

public struct PanelGame: Equatable, Sendable {
    public static let side = 5
    public enum Outcome: Sendable { case playing, blocked, cleared }

    public let panels: [Panel]
    public let capacity: Int
    private var moves: [Screw] = []

    public init(level: UnscrewContentLevel) {
        panels = level.payload.panels
        capacity = level.payload.holes
    }

    public var remaining: [Int] {
        panels.indices.filter { index in
            panels[index].screws.contains { !moves.contains(Screw(panel: index, cell: $0)) }
        }
    }

    public var parked: [Screw] {
        let active = remaining
        return moves.filter { active.contains($0.panel) }
    }

    public struct PanelCount: Equatable, Sendable {
        public let panel: Int
        public let left: Int
        public let covered: Int
    }

    /// Front to back, including panels with no visible screws. A parked
    /// screw is already out, so it contributes to neither count.
    public var panelCounts: [PanelCount] {
        let visible = exposed
        return remaining.reversed().map { index in
            let left = panels[index].screws.count - moves.filter { $0.panel == index }.count
            let covered = left - visible.filter { $0.panel == index }.count
            return PanelCount(panel: index, left: left, covered: covered)
        }
    }

    public var outcome: Outcome {
        if remaining.isEmpty { return .cleared }
        return parked.count == capacity ? .blocked : .playing
    }

    /// Until a panel comes off, no screw becomes exposed and no hole frees up.
    /// The first panel to come off must therefore fit now, with all its screws
    /// visible. Finishing any such panel first can only expose more screws and
    /// free more holes, so one pass per removed panel suffices without branching.
    public var needsUndo: Bool {
        var probe = self
        while !probe.remaining.isEmpty {
            let free = capacity - probe.parked.count
            guard let next = probe.panelCounts.first(where: { $0.covered == 0 && $0.left <= free }) else {
                return true
            }
            let screws = probe.exposed.filter { $0.panel == next.panel }
            probe.moves.append(contentsOf: screws)
        }
        return false
    }

    /// Keep a partially unscrewed panel opaque across its entire footprint.
    public var exposed: [Screw] {
        var covered = Set<Int>()
        var result: [Screw] = []
        for index in remaining.reversed() {
            let panel = panels[index]
            for cell in panel.screws where !covered.contains(cell) {
                let screw = Screw(panel: index, cell: cell)
                if !moves.contains(screw) { result.append(screw) }
            }
            covered.formUnion(panel.cells)
        }
        return result.sorted { $0.cell < $1.cell }
    }

    /// Newly exposed screws in board order. A release can reveal a different
    /// screw at the very cell where the last screw was removed.
    public var screwsRevealedByLastMove: [Screw] {
        guard let last = moves.last, !remaining.contains(last.panel) else { return [] }
        var previous = self
        guard previous.undo() else { return [] }
        let visibleBefore = Set(previous.exposed)
        return exposed.filter { !visibleBefore.contains($0) }
    }

    @discardableResult
    public mutating func remove(_ screw: Screw) -> Bool {
        guard outcome == .playing, exposed.contains(screw) else { return false }
        moves.append(screw)
        return true
    }

    public var canUndo: Bool { !moves.isEmpty && outcome != .cleared }

    @discardableResult
    public mutating func undo() -> Bool {
        guard canUndo else { return false }
        moves.removeLast()
        return true
    }
}
