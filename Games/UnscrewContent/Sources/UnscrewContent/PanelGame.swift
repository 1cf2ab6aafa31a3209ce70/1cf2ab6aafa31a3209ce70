/// A panel is a straight strip with a screw at each end. Cells are row-major.
public struct Panel: Codable, Equatable, Sendable {
    public let layer: Int
    public let screws: [Int]

    public var cells: [Int] {
        guard let start = screws.first, let end = screws.last else { return [] }
        let step = start / PanelGame.side == end / PanelGame.side ? 1 : PanelGame.side
        return Array(stride(from: start, through: end, by: step))
    }

    fileprivate func hinge(around pivot: Int) -> PanelHinge? {
        guard let first = screws.first, let last = screws.last else { return nil }
        let side = PanelGame.side
        let horizontal = first % side + last % side - 2 * (pivot % side)
        let vertical = first / side + last / side - 2 * (pivot / side)
        if horizontal != 0 {
            return PanelHinge(pivot: pivot, quarterTurns: horizontal > 0 ? 1 : -1)
        }
        // A centered strip has no torque. One already hanging from its top
        // anchor is stable. From the bottom anchor either turn is equivalent.
        return vertical < 0 ? PanelHinge(pivot: pivot, quarterTurns: 2) : nil
    }
}

/// A screw's identity includes its panel. A stale action cannot unscrew
/// another panel uncovered at the same cell.
public struct Screw: Equatable, Hashable, Sendable {
    public let panel: Int
    public let cell: Int
}

/// A strip hangs from this authored screw cell. Positive turns are clockwise
/// in board coordinates, where rows increase downward.
public struct PanelHinge: Equatable, Sendable {
    public let pivot: Int
    public let quarterTurns: Int

    fileprivate func project(_ cell: Int) -> Int? {
        let side = PanelGame.side
        let pivotX = pivot % side
        let pivotY = pivot / side
        let x = cell % side - pivotX
        let y = cell / side - pivotY
        let turned: (x: Int, y: Int)
        switch quarterTurns {
        case 1: turned = (-y, x)
        case -1: turned = (y, -x)
        default: turned = (-x, -y)
        }
        let column = pivotX + turned.x
        let row = pivotY + turned.y
        guard (0..<side).contains(column), (0..<side).contains(row) else { return nil }
        return row * side + column
    }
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
        panels.indices.filter { !anchors(for: $0).isEmpty }
    }

    public var parked: [Screw] {
        let active = remaining
        return moves.filter { active.contains($0.panel) }
    }

    /// The pose follows the remaining anchors, independently of move order.
    /// Each strip has its own depth plane, so other strips do not stop a swing.
    public func hinge(for panel: Int) -> PanelHinge? {
        guard panels.indices.contains(panel) else { return nil }
        let installed = anchors(for: panel)
        guard installed.count == 1, let pivot = installed.first else { return nil }
        return panels[panel].hinge(around: pivot)
    }

    /// Stable drawing bounds for the authored strips and every in-board pose.
    public var possibleOccupiedRows: ClosedRange<Int> {
        let cells = panels.flatMap { panel in
            panel.cells + panel.screws.flatMap { pivot -> [Int] in
                guard let hinge = panel.hinge(around: pivot) else { return [] }
                return panel.cells.compactMap(hinge.project)
            }
        }
        guard let first = cells.min(), let last = cells.max() else { return 0...(Self.side - 1) }
        return (first / Self.side)...(last / Self.side)
    }

    private func anchors(for panel: Int) -> [Int] {
        panels[panel].screws.filter { !moves.contains(Screw(panel: panel, cell: $0)) }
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
            let left = anchors(for: index).count
            let covered = left - visible.filter { $0.panel == index }.count
            return PanelCount(panel: index, left: left, covered: covered)
        }
    }

    public var outcome: Outcome {
        if remaining.isEmpty { return .cleared }
        return parked.count == capacity ? .blocked : .playing
    }

    /// A hanging strip can reveal a route or cover a screw needed later.
    /// Search legal moves and reuse the result for equivalent removed sets.
    public var needsUndo: Bool {
        var visited = Set<Set<Screw>>()
        return !canClear(visiting: &visited)
    }

    private func canClear(visiting visited: inout Set<Set<Screw>>) -> Bool {
        switch outcome {
        case .cleared: return true
        case .blocked: return false
        case .playing: break
        }
        guard visited.insert(Set(moves)).inserted else { return false }
        for screw in exposed {
            var next = self
            next.moves.append(screw)
            if next.canClear(visiting: &visited) { return true }
        }
        return false
    }

    /// A strip covers lower screws across its current footprint, including
    /// the part that has swung away from the holes of its removed screws.
    public var exposed: [Screw] {
        var covered = Set<Int>()
        var result: [Screw] = []
        for index in remaining.reversed() {
            let panel = panels[index]
            for cell in anchors(for: index) where !covered.contains(cell) {
                result.append(Screw(panel: index, cell: cell))
            }
            if let hinge = hinge(for: index) {
                covered.formUnion(panel.cells.compactMap(hinge.project))
            } else {
                covered.formUnion(panel.cells)
            }
        }
        return result.sorted { $0.cell < $1.cell }
    }

    /// Newly exposed screws in board order after a swing or full release.
    public var screwsRevealedByLastMove: [Screw] {
        guard !moves.isEmpty else { return [] }
        var previous = self
        previous.moves.removeLast()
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
