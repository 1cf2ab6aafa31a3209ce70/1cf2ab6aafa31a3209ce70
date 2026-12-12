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

    public var outcome: Outcome {
        if remaining.isEmpty { return .cleared }
        return parked.count == capacity ? .blocked : .playing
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
