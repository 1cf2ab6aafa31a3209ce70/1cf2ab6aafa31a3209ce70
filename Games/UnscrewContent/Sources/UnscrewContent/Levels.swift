import Foundation
import GameCore

public struct UnscrewContentPayload: Codable, Equatable, Sendable {
    public let panels: [Panel]
    public let holes: Int
    public let solution: [Int]
    public let nextLevelIDs: [String]
}

public typealias UnscrewContentLevel = LevelEnvelope<UnscrewContentPayload>

public struct UnscrewContentCatalog: Sendable {
    public static let titleID = "unscrew"
    public let envelope: CatalogEnvelope
    public let levels: [UnscrewContentLevel]

    public func nextLevel(after progress: SaveProgress, following last: String? = nil) -> UnscrewContentLevel {
        if let next = levels.first(where: { !progress.completedLevels.contains($0.id) }) { return next }
        guard let index = levels.firstIndex(where: { $0.id == last }) else { return levels[0] }
        return levels[(index + 1) % levels.count]
    }

    public static func decode(catalogData: Data, availableAssets: Set<String>,
                              levelData: (String) throws -> Data) throws -> UnscrewContentCatalog {
        let catalog = try CatalogEnvelope.decode(catalogData)
        try catalog.validate(availableAssets: availableAssets)
        guard catalog.titleID == titleID else {
            throw ContentValidationError(message: "catalog.json: expected \(titleID) title")
        }
        var levels: [UnscrewContentLevel] = []
        for (index, reference) in catalog.levels.enumerated() {
            do {
                guard reference.gameType == .unscrew else {
                    throw ContentValidationError(message: "only unscrew levels belong to this title")
                }
                let level = try UnscrewContentLevel.decode(try levelData(reference.file))
                try level.validate(reference: reference, catalog: catalog)
                let next = catalog.levels.dropFirst(index + 1).prefix(1).map(\.id)
                guard level.payload.nextLevelIDs == next else {
                    throw ContentValidationError(message: "unlock must follow catalog order")
                }
                try validate(level)
                levels.append(level)
            } catch {
                throw ContentValidationError(message: "\(reference.file) [\(reference.id)]: \(error.localizedDescription)")
            }
        }
        return UnscrewContentCatalog(envelope: catalog, levels: levels)
    }

    private static func validate(_ level: UnscrewContentLevel) throws {
        let panels = level.payload.panels
        let side = PanelGame.side
        guard (1...6).contains(panels.count), (2...3).contains(level.payload.holes) else {
            throw ContentValidationError(message: "expected 1...6 panels and 2...3 holes")
        }
        for (index, panel) in panels.enumerated() {
            let screws = panel.screws
            guard (2...level.payload.holes).contains(screws.count),
                  screws.allSatisfy({ (0..<(side * side)).contains($0) }),
                  screws == Set(screws).sorted(),
                  let first = screws.first, let last = screws.last,
                  first / side == last / side || first % side == last % side,
                  Set(screws).isSubset(of: panel.cells) else {
                throw ContentValidationError(message: "panel \(index) needs distinct screws in order on one strip")
            }
            let earlier = panels[..<index]
            guard panel.layer >= 0, panel.layer <= index, panel.layer >= (earlier.last?.layer ?? 0) else {
                throw ContentValidationError(message: "panels must be listed back to front")
            }
            let overlap = earlier.filter { !Set($0.cells).isDisjoint(with: panel.cells) }
            guard !overlap.contains(where: { $0.layer == panel.layer }),
                  panel.layer == 0 || overlap.contains(where: { $0.layer == panel.layer - 1 }) else {
                throw ContentValidationError(message: "panel \(index) has an invalid overlap or lacks support")
            }
        }
        var game = PanelGame(level: level)
        for (index, cell) in level.payload.solution.enumerated() {
            guard let screw = game.exposed.first(where: { $0.cell == cell }), game.remove(screw) else {
                throw ContentValidationError(message: "illegal solution move \(index + 1) at cell \(cell)")
            }
        }
        guard game.outcome == .cleared else {
            throw ContentValidationError(message: "solution leaves panels on the board")
        }
    }
}
