import Foundation

/// A panel is a straight strip with a screw at each end. Cells are row-major.
public struct Panel: Codable, Equatable, Sendable {
    public let layer: Int
    public let screws: [Int]

    public var cells: [Int] {
        guard let start = screws.first, let end = screws.last else { return [] }
        let step = start / PanelGame.side == end / PanelGame.side ? 1 : PanelGame.side
        return Array(stride(from: start, through: end, by: step))
    }

    fileprivate func gravityAngle(around pivot: Int) -> Int {
        guard let first = screws.first, let last = screws.last else { return 0 }
        let side = PanelGame.side
        let horizontal = first % side + last % side - 2 * (pivot % side)
        let vertical = first / side + last / side - 2 * (pivot / side)
        if horizontal != 0 {
            return horizontal > 0 ? 90 : -90
        }
        // A centered strip has no torque. One already hanging from its top
        // anchor is stable. From the bottom anchor either turn is equivalent.
        return vertical < 0 ? 180 : 0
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
    public let angleDegrees: Double
    public let isRestingOnPanel: Bool
    public let overshootDegrees: Double
}

/// First contact of a released strip going straight down in its original layer.
public struct PanelFallContact: Equatable, Sendable {
    public let distance: Double
    public let deflectsRight: Bool
}

/// Angles sampled on the same clock as the other strips in a coupled swing.
public struct PanelSwing: Equatable, Sendable {
    let angles: [Int]

    public func angle(for transitionAngle: Double) -> Double {
        guard let first = angles.first, let last = angles.last, first != last else { return transitionAngle }
        let progress = min(1, max(0, (transitionAngle - Double(first)) / Double(last - first)))
        let sample = progress * Double(angles.count - 1)
        let index = Int(sample)
        let fraction = sample - Double(index)
        return Double(angles[index]) + Double(angles[min(index + 1, angles.count - 1)] - angles[index]) * fraction
    }
}

public struct PanelGame: Equatable, Sendable {
    public static let side = 5
    /// Strip width in cell units. The renderer uses the same dimensions.
    public static let stripWidth = 0.90
    public enum Outcome: Sendable { case playing, blocked, cleared }

    struct Position: Hashable, Sendable {
        var removed: Set<Screw> = []
        var angles: [Int]
    }

    private struct Move: Equatable, Sendable {
        let screw: Screw
        let before: Position
        let swings: [Int: PanelSwing]
    }

    public let panels: [Panel]
    public let capacity: Int
    private(set) var position: Position
    private var moves: [Move] = []
    // Presentation of the latest transition, including Undo. The attempt
    // and its history are identical after undoing a move even if this differs.
    private var currentSwings: [Int: PanelSwing] = [:]

    public init(level: UnscrewContentLevel) {
        panels = level.payload.panels
        capacity = level.payload.holes
        position = Position(angles: panels.map { _ in 0 })
    }

    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.panels == rhs.panels && lhs.capacity == rhs.capacity
            && lhs.position == rhs.position && lhs.moves == rhs.moves
    }

    public var remaining: [Int] {
        panels.indices.filter { !anchors(for: $0).isEmpty }
    }

    public var parked: [Screw] {
        let active = remaining
        return moves.map(\.screw).filter { active.contains($0.panel) }
    }

    /// A strip can rest partway through a swing against a same-layer panel.
    public func hinge(for panel: Int) -> PanelHinge? {
        guard panels.indices.contains(panel), let pivot = pivot(for: panel) else { return nil }
        let target = panels[panel].gravityAngle(around: pivot)
        guard target != 0 else { return nil }
        let angle = position.angles[panel]
        let resting = angle != target
        return PanelHinge(pivot: pivot, angleDegrees: Double(angle), isRestingOnPanel: resting,
                          overshootDegrees: resting ? 0 : overshoot(for: panel, pivot: pivot, angle: angle))
    }

    public func coupledSwing(for panel: Int) -> PanelSwing? { currentSwings[panel] }

    /// A released strip can hit another panel before tipping forward and
    /// dropping clear. The collision affects its exit, not its rack space.
    public func fallContact(for panel: Int) -> PanelFallContact? {
        guard panels.indices.contains(panel), !anchors(for: panel).isEmpty else { return nil }
        let released = body(for: panel)
        return remaining.lazy.filter { $0 != panel && panels[$0].layer == panels[panel].layer }
            .compactMap { released.fallingContact(with: body(for: $0)) }
            .min { $0.distance < $1.distance }
    }

    /// Stable drawing bounds for the authored strips and their hanging endpoints.
    public var possibleOccupiedRows: ClosedRange<Int> {
        guard !panels.isEmpty else { return 0...(Self.side - 1) }
        var rows = Set(panels.flatMap(\.cells).map { $0 / Self.side })
        for panel in panels {
            for pivot in panel.screws {
                let angle = panel.gravityAngle(around: pivot)
                let body = StripBody(panel, pivot: pivot, degrees: angle)
                for row in 0..<Self.side where body.occupies(row: row) {
                    rows.insert(row)
                }
            }
        }
        return (rows.min() ?? 0)...(rows.max() ?? Self.side - 1)
    }

    private func anchors(for panel: Int) -> [Int] {
        panels[panel].screws.filter { !position.removed.contains(Screw(panel: panel, cell: $0)) }
    }

    private func pivot(for panel: Int) -> Int? {
        let installed = anchors(for: panel)
        return installed.count == 1 ? installed.first : nil
    }

    private func body(for panel: Int) -> StripBody {
        StripBody(panels[panel], pivot: pivot(for: panel), degrees: position.angles[panel])
    }

    private func overshoot(for panel: Int, pivot: Int, angle: Int) -> Double {
        let otherBodies = remaining.filter { $0 != panel && panels[$0].layer == panels[panel].layer }.map(body)
        let direction = angle > 0 ? 1 : -1
        for extra in 1...12 {
            let body = StripBody(panels[panel], pivot: pivot, degrees: angle + direction * extra)
            if otherBodies.contains(where: body.overlaps) { return Double(extra - 1) }
        }
        return 12
    }

    private mutating func settle(recordSwings: Bool) -> [Int: PanelSwing] {
        let active = remaining
        var bodies = active.map(body)
        let targets = active.enumerated().compactMap { index, panel -> (index: Int, panel: Int, pivot: Int, target: Int)? in
            guard let pivot = pivot(for: panel) else { return nil }
            let target = panels[panel].gravityAngle(around: pivot)
            guard position.angles[panel] != target else { return nil }
            return (index, panel, pivot, target)
        }
        let targetsByLayer = Dictionary(grouping: targets.map(\.panel), by: { panels[$0].layer })
        let maySwingTogether = recordSwings && targetsByLayer.values.contains { $0.count > 1 }
        var samples = maySwingTogether ? [position.angles] : []
        // Sweep a degree at a time. Retry resting hinges when another strip
        // moves away. All successful steps advance toward gravity, so this ends.
        var advanced: Bool
        repeat {
            advanced = false
            for (index, panel, pivot, target) in targets {
                let angle = position.angles[panel]
                guard angle != target else { continue }
                let next = angle + (angle < target ? 1 : -1)
                let candidate = StripBody(panels[panel], pivot: pivot, degrees: next)
                let blocked = active.indices.contains { other in
                    other != index && panels[active[other]].layer == panels[panel].layer
                        && candidate.overlaps(bodies[other])
                }
                guard !blocked else { continue }
                position.angles[panel] = next
                bodies[index] = candidate
                if maySwingTogether { samples.append(position.angles) }
                advanced = true
            }
        } while advanced
        guard let start = samples.first else { return [:] }
        var swings: [Int: PanelSwing] = [:]
        for layer in targetsByLayer.values {
            let moved = layer.filter { start[$0] != position.angles[$0] }
            guard moved.count > 1 else { continue }
            for panel in moved {
                swings[panel] = PanelSwing(angles: samples.map { $0[panel] })
            }
        }
        return swings
    }

    private mutating func apply(_ screw: Screw, recordSwings: Bool) {
        let before = position
        position.removed.insert(screw)
        if anchors(for: screw.panel).isEmpty { position.angles[screw.panel] = 0 }
        currentSwings = settle(recordSwings: recordSwings)
        moves.append(Move(screw: screw, before: before, swings: currentSwings))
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
        var visited = Set<Position>()
        return !canClear(visiting: &visited)
    }

    /// Minimum moves to rewind to a solvable position on a validated board.
    /// Identical rack contents can have different winning prefixes.
    public var recoveryUndoCount: Int {
        var candidate = self
        var visited = Set<Position>()
        // Only failed searches reach the next iteration, so every visited
        // position is already known to be a dead end. The opening is solvable.
        while candidate.canUndo && !candidate.canClear(visiting: &visited) {
            candidate.undo()
        }
        return moves.count - candidate.moves.count
    }

    private func canClear(visiting visited: inout Set<Position>) -> Bool {
        switch outcome {
        case .cleared: return true
        case .blocked: return false
        case .playing: break
        }
        guard visited.insert(position).inserted else { return false }
        for screw in exposed {
            var next = self
            next.apply(screw, recordSwings: false)
            if next.canClear(visiting: &visited) { return true }
        }
        return false
    }

    /// A strip covers lower screws across its current footprint, including
    /// the part that has swung away from the holes of its removed screws.
    public var exposed: [Screw] {
        var higherBodies: [StripBody] = []
        var result: [Screw] = []
        for index in remaining.reversed() {
            for cell in anchors(for: index) where !higherBodies.contains(where: { $0.covers(cell: cell) }) {
                result.append(Screw(panel: index, cell: cell))
            }
            higherBodies.append(body(for: index))
        }
        return result.sorted { $0.cell < $1.cell }
    }

    /// Newly exposed screws in board order after a swing or full release.
    public var screwsRevealedByLastMove: [Screw] {
        guard let lastMove = moves.last else { return [] }
        var previous = self
        previous.position = lastMove.before
        let visibleBefore = Set(previous.exposed)
        return exposed.filter { !visibleBefore.contains($0) }
    }

    @discardableResult
    public mutating func remove(_ screw: Screw) -> Bool {
        guard outcome == .playing, exposed.contains(screw) else { return false }
        apply(screw, recordSwings: true)
        return true
    }

    public var undoCount: Int { outcome == .cleared ? 0 : moves.count }
    public var canUndo: Bool { undoCount > 0 }
    public var nextUndoScrew: Screw? { canUndo ? moves.last?.screw : nil }

    @discardableResult
    public mutating func undo() -> Bool {
        guard canUndo, let lastMove = moves.popLast() else { return false }
        position = lastMove.before
        currentSwings = lastMove.swings.mapValues { PanelSwing(angles: Array($0.angles.reversed())) }
        return true
    }
}

/// Oriented strip in cell coordinates. The model uses the flat silhouette
/// of the SwiftUI strip to decide both solid contact and screw coverage.
private struct StripBody {
    private typealias Point = SIMD2<Double>
    private let center: Point
    private let axis: Point
    private let across: Point
    private let halfLength: Double
    private let halfWidth = PanelGame.stripWidth / 2

    init(_ panel: Panel, pivot: Int?, degrees: Int) {
        let first = Self.point(panel.screws.first ?? 0)
        let last = Self.point(panel.screws.last ?? 0)
        let middle = (first + last) / 2
        let anchor = pivot.map(Self.point) ?? middle
        let radians = Double(degrees) * .pi / 180
        let rotation = Point(cos(radians), sin(radians))
        let arm = middle - anchor
        center = anchor + Point(arm.x * rotation.x - arm.y * rotation.y,
                                arm.x * rotation.y + arm.y * rotation.x)
        axis = last.y == first.y ? rotation : Point(-rotation.y, rotation.x)
        across = Point(-axis.y, axis.x)
        halfLength = (abs(last.x - first.x) + abs(last.y - first.y)) / 2 + halfWidth
    }

    func covers(cell: Int) -> Bool {
        let delta = Self.point(cell) - center
        return abs(dot(delta, axis)) <= halfLength && abs(dot(delta, across)) <= halfWidth
    }

    func occupies(row: Int) -> Bool {
        abs(Double(row) - center.y) <= halfLength * abs(axis.y) + halfWidth * abs(across.y)
    }

    func overlaps(_ other: Self) -> Bool {
        let delta = other.center - center
        // A separating axis on either rectangle means the strips are clear.
        // Allow touching edges without treating them as penetration.
        return ![axis, across, other.axis, other.across].contains { direction in
            abs(dot(delta, direction)) >= extent(on: direction) + other.extent(on: direction) - 1e-8
        }
    }

    func fallingContact(with other: Self) -> PanelFallContact? {
        let delta = other.center - center
        var entry = -Double.infinity
        var exit = Double.infinity
        for direction in [axis, across, other.axis, other.across] {
            let separation = dot(delta, direction)
            let reach = extent(on: direction) + other.extent(on: direction)
            let speed = direction.y
            if abs(speed) < 1e-8 {
                guard abs(separation) < reach else { return nil }
                continue
            }
            // Below zero is a contact that would require moving upward.
            let a = (separation - reach) / speed
            let b = (separation + reach) / speed
            entry = max(entry, min(a, b))
            exit = min(exit, max(a, b))
        }
        guard exit > max(0, entry) else { return nil }
        return PanelFallContact(distance: max(0, entry), deflectsRight: delta.x <= 0)
    }

    private func extent(on direction: Point) -> Double {
        halfLength * abs(dot(axis, direction)) + halfWidth * abs(dot(across, direction))
    }

    private func dot(_ a: Point, _ b: Point) -> Double { a.x * b.x + a.y * b.y }

    private static func point(_ cell: Int) -> Point {
        Point(Double(cell % PanelGame.side), Double(cell / PanelGame.side))
    }
}
