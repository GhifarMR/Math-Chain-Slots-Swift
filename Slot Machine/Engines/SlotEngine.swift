import Foundation

struct GridPosition: Hashable, Sendable {
    let col: Int
    let row: Int
}

struct PaylineWin: Identifiable, Sendable {
    let id = UUID()
    let lineName: String
    let symbol: SlotSymbol
    let positions: [GridPosition]
    let baseMultiplier: Double
}

struct CascadeStep: Identifiable, Sendable {
    let id = UUID()
    /// grid[col][row]
    let grid: [[SlotSymbol]]
    let wins: [PaylineWin]
    let stepMultiplier: Double
    let stepPayout: Double
    let winningPositions: Set<GridPosition>
    let jumboOrigin: GridPosition?
}

struct SpinOutcome: Sendable {
    let stage: Int
    let columns: Int
    let rows: Int
    let steps: [CascadeStep]
    let totalPayout: Double
    let totalMultiplierApplied: Double
    let scatterCount: Int
    let awardedFreeSpins: Int
    let batteryCount: Int
    let isNearMiss: Bool
    let triggeredBigWin: Bool
    let xpEarned: Double
    let heatEarned: Double
    let droppedQuantumHack: Bool
}

struct SpinModifiers: Sendable {
    let stage: Int
    let wager: Double
    let isFreeSpin: Bool
    let decryptedIndices: Set<Int>
    let genesisRTPBonus: Double
    let genesisXPMultiplier: Double
    let isFeverActive: Bool
    let feverMultiplier: Double
    let hasOverclock2x: Bool
    let hasSurge3x: Bool
    let hasLuckyAlgorithm: Bool
    let hasMultiplierOrb: Bool
    let calculusWildBoostActive: Bool
    let calculusPrismatic: Bool
    let chainReactionActive: Bool
    let chainReactionPrismatic: Bool
    let quantumSiphonActive: Bool
    let quantumSiphonPrismatic: Bool
}

/// Cryptographically fair slot machine engine with virtual reel strips,
/// payline evaluation, Stage 3 Overclock Center Tile, and Stage 4 Cascades + 2x2 Jumbo Symbols.
final class SlotEngine {

    /// Builds a 48-stop weighted virtual reel strip tuned for ~95.5% base RTP.
    func virtualReelStrip(
        stage: Int,
        luckyAlgorithm: Bool,
        calculusWildBoost: Bool,
        calculusPrismatic: Bool,
        genesisRTPBonus: Double
    ) -> [SlotSymbol] {
        var weights: [(SlotSymbol, Int)] = [
            (.cherry, 12),
            (.coin, 10),
            (.copperChip, 8),
            (.battery, 6),
            (.bell, 4),
            (.silverBar, 3),
            (.diamond, 2),
            (.siliconChip, 1),
            (.seven, 1),
            (.scatter, 2)
        ]

        if stage >= 2 {
            let baseWild = 1
            let wildBonus = (luckyAlgorithm ? 1 : 0) + (calculusWildBoost ? (calculusPrismatic ? 2 : 1) : 0)
            weights.append((.wild, baseWild + wildBonus))
            weights.append((.multiplier2x, 1))
        }

        if luckyAlgorithm {
            weights = weights.map { sym, w in
                switch sym {
                case .diamond, .siliconChip, .seven:
                    return (sym, w + 1)
                default:
                    return (sym, w)
                }
            }
        }

        if genesisRTPBonus >= 0.01 {
            weights = weights.map { sym, w in
                if sym == .diamond || sym == .bell {
                    return (sym, w + 1)
                }
                return (sym, w)
            }
        }

        var strip: [SlotSymbol] = []
        for (sym, count) in weights {
            for _ in 0..<count {
                strip.append(sym)
            }
        }
        return strip
    }

    /// Per-stage line divisor so total bet RTP stays balanced near ~95.5% across 1, 4, 8, and 20+ lines.
    private func stageLineDivisor(for stage: Int) -> Double {
        switch stage {
        case 1: return 0.16
        case 2: return 1.33
        case 3: return 3.90
        default: return 29.8
        }
    }

    func executeSpin(modifiers: SpinModifiers) -> SpinOutcome {
        var rng = SystemRandomNumberGenerator()
        let spec = MachineStageSpec.spec(for: modifiers.stage)
        let cols = spec.columns
        let rows = spec.rows

        let strip = virtualReelStrip(
            stage: modifiers.stage,
            luckyAlgorithm: modifiers.hasLuckyAlgorithm,
            calculusWildBoost: modifiers.calculusWildBoostActive,
            calculusPrismatic: modifiers.calculusPrismatic,
            genesisRTPBonus: modifiers.genesisRTPBonus
        )

        // Generate initial grid[col][row]
        var grid = (0..<cols).map { _ in
            (0..<rows).map { _ in
                strip[Int.random(in: 0..<strip.count, using: &rng)]
            }
        }

        // Stage 4: Optional 2x2 Jumbo Symbol spawn (12% chance)
        var jumboOrigin: GridPosition? = nil
        if modifiers.stage >= 4 && Int.random(in: 0..<100, using: &rng) < 12 {
            let originCol = Int.random(in: 0..<(cols - 1), using: &rng)
            let originRow = Int.random(in: 0..<(rows - 1), using: &rng)
            let jumboCandidates: [SlotSymbol] = [.bell, .silverBar, .diamond, .siliconChip, .seven]
            let jumboSym = jumboCandidates[Int.random(in: 0..<jumboCandidates.count, using: &rng)]
            for dc in 0...1 {
                for dr in 0...1 {
                    let c = originCol + dc
                    let r = originRow + dr
                    if isUnlocked(col: c, row: r, cols: cols, stage: modifiers.stage, decrypted: modifiers.decryptedIndices) {
                        grid[c][r] = jumboSym
                    }
                }
            }
            jumboOrigin = GridPosition(col: originCol, row: originRow)
        }

        // Near-miss check: Reels 0 & 1 match on a high-tier symbol (or 2 Scatters on Reels 0 & 1)
        let isNearMiss = detectNearMiss(grid: grid, cols: cols, rows: rows, stage: modifiers.stage, decrypted: modifiers.decryptedIndices)

        // Global multiplier from Fever, Boosters, Orbs, Genesis
        var globalMultiplier = 1.0
        if modifiers.isFeverActive {
            globalMultiplier *= modifiers.feverMultiplier
        }
        if modifiers.hasOverclock2x {
            globalMultiplier *= 2.0
        }
        if modifiers.hasSurge3x {
            globalMultiplier *= 3.0
        }
        if modifiers.hasMultiplierOrb {
            globalMultiplier *= 2.0
        }
        // Subtle RTP boost from Genesis Cores
        globalMultiplier *= (1.0 + modifiers.genesisRTPBonus * 4.0)

        var cascadeSteps: [CascadeStep] = []
        var totalPayout = 0.0
        var cascadeIndex = 0
        let maxCascades = modifiers.stage >= 4 ? 5 : 1

        var currentGrid = grid
        while cascadeIndex < maxCascades {
            let evaluation = evaluateGrid(
                currentGrid,
                stage: modifiers.stage,
                cols: cols,
                rows: rows,
                decrypted: modifiers.decryptedIndices
            )

            let chainBonus: Double
            if modifiers.chainReactionActive && cascadeIndex > 0 {
                let stepInc = modifiers.chainReactionPrismatic ? 1.0 : 0.5
                chainBonus = 1.0 + Double(cascadeIndex) * stepInc
            } else if cascadeIndex > 0 {
                chainBonus = 1.0 + Double(cascadeIndex) * 0.25
            } else {
                chainBonus = 1.0
            }

            let baseStepMultiplier = evaluation.wins.reduce(0.0) { $0 + $1.baseMultiplier }
            let normalizedStepMult = baseStepMultiplier / stageLineDivisor(for: modifiers.stage)
            let effectiveStepMult = normalizedStepMult * globalMultiplier * chainBonus
            let stepPayout = (effectiveStepMult * modifiers.wager).rounded(.toNearestOrAwayFromZero)

            let winningPositions = Set(evaluation.wins.flatMap { $0.positions })
            cascadeSteps.append(
                CascadeStep(
                    grid: currentGrid,
                    wins: evaluation.wins,
                    stepMultiplier: effectiveStepMult,
                    stepPayout: stepPayout,
                    winningPositions: winningPositions,
                    jumboOrigin: cascadeIndex == 0 ? jumboOrigin : nil
                )
            )
            totalPayout += stepPayout

            if modifiers.stage < 4 || evaluation.wins.isEmpty {
                break
            }

            // Stage 4 Cascade: remove winning positions and drop symbols down
            currentGrid = applyCascade(
                to: currentGrid,
                clearing: winningPositions,
                cols: cols,
                rows: rows,
                stage: modifiers.stage,
                decrypted: modifiers.decryptedIndices,
                strip: strip,
                rng: &rng
            )
            cascadeIndex += 1
        }

        // Count scatters & batteries on final settled grid (or initial grid)
        let firstGrid = cascadeSteps.first?.grid ?? grid
        var scatterCount = 0
        var batteryCount = 0
        for c in 0..<cols {
            for r in 0..<rows {
                guard isUnlocked(col: c, row: r, cols: cols, stage: modifiers.stage, decrypted: modifiers.decryptedIndices) else {
                    continue
                }
                let sym = firstGrid[c][r]
                if sym == .scatter { scatterCount += 1 }
                if sym == .battery { batteryCount += 1 }
            }
        }

        let awardedFreeSpins: Int
        if scatterCount >= 4 {
            awardedFreeSpins = 5
        } else if scatterCount == 3 {
            awardedFreeSpins = 3
        } else if scatterCount == 2 && modifiers.stage <= 2 {
            awardedFreeSpins = 1
        } else {
            awardedFreeSpins = 0
        }

        // Scatter consolation payout if 3+ scatters
        if scatterCount >= 3 {
            let scatterBonus = (Double(scatterCount) * 3.5 * modifiers.wager * (modifiers.isFeverActive ? modifiers.feverMultiplier : 1.0)).rounded()
            totalPayout += scatterBonus
        }

        let bigWin = totalPayout >= modifiers.wager * 5.0 && totalPayout > 0
        let xpEarned = (10.0 + min(80.0, (totalPayout / max(1.0, modifiers.wager)) * 6.0)) * modifiers.genesisXPMultiplier
        let heatEarned = totalPayout > 0 ? 0.11 : 0.08

        // Two-way synergy: Slot wins can drop Quantum Hacks
        var droppedHack = false
        if totalPayout > 0 {
            var dropChance = totalPayout >= modifiers.wager * 4.0 ? 22 : 10
            if modifiers.quantumSiphonActive {
                dropChance += modifiers.quantumSiphonPrismatic ? 16 : 8
            }
            if Int.random(in: 0..<100, using: &rng) < dropChance {
                droppedHack = true
            }
        }

        return SpinOutcome(
            stage: modifiers.stage,
            columns: cols,
            rows: rows,
            steps: cascadeSteps,
            totalPayout: totalPayout,
            totalMultiplierApplied: globalMultiplier,
            scatterCount: scatterCount,
            awardedFreeSpins: awardedFreeSpins,
            batteryCount: batteryCount,
            isNearMiss: isNearMiss,
            triggeredBigWin: bigWin,
            xpEarned: xpEarned,
            heatEarned: heatEarned,
            droppedQuantumHack: droppedHack
        )
    }

    // MARK: - Grid Evaluation & Paylines
    private func isUnlocked(col: Int, row: Int, cols: Int, stage: Int, decrypted: Set<Int>) -> Bool {
        if stage == 1 { return true }
        return decrypted.contains(row * cols + col)
    }

    private func paylines(for stage: Int, cols: Int, rows: Int) -> [(String, [GridPosition])] {
        switch stage {
        case 1:
            return [
                ("Center Line", [GridPosition(col: 0, row: 0), GridPosition(col: 1, row: 0), GridPosition(col: 2, row: 0)])
            ]
        case 2:
            return [
                ("Top Row", (0..<3).map { GridPosition(col: $0, row: 0) }),
                ("Bottom Row", (0..<3).map { GridPosition(col: $0, row: 1) }),
                ("Diag Down", [GridPosition(col: 0, row: 0), GridPosition(col: 1, row: 1), GridPosition(col: 2, row: 0)]),
                ("Diag Up", [GridPosition(col: 0, row: 1), GridPosition(col: 1, row: 0), GridPosition(col: 2, row: 1)])
            ]
        case 3:
            return [
                ("Top Row", (0..<3).map { GridPosition(col: $0, row: 0) }),
                ("Center Row", (0..<3).map { GridPosition(col: $0, row: 1) }),
                ("Bottom Row", (0..<3).map { GridPosition(col: $0, row: 2) }),
                ("Col 1", (0..<3).map { GridPosition(col: 0, row: $0) }),
                ("Col 2", (0..<3).map { GridPosition(col: 1, row: $0) }),
                ("Col 3", (0..<3).map { GridPosition(col: 2, row: $0) }),
                ("Main Diag", [GridPosition(col: 0, row: 0), GridPosition(col: 1, row: 1), GridPosition(col: 2, row: 2)]),
                ("Anti Diag", [GridPosition(col: 0, row: 2), GridPosition(col: 1, row: 1), GridPosition(col: 2, row: 0)])
            ]
        default:
            // Stage 4: 5x3 -> 20 classic paylines
            let patterns: [(String, [Int])] = [
                ("Mid Line", [1, 1, 1, 1, 1]),
                ("Top Line", [0, 0, 0, 0, 0]),
                ("Bot Line", [2, 2, 2, 2, 2]),
                ("V-Shape", [0, 1, 2, 1, 0]),
                ("Inverted V", [2, 1, 0, 1, 2]),
                ("W-Wave", [0, 2, 0, 2, 0]),
                ("M-Wave", [2, 0, 2, 0, 2]),
                ("Step Up", [2, 2, 1, 0, 0]),
                ("Step Down", [0, 0, 1, 2, 2]),
                ("Upper Arch", [1, 0, 0, 0, 1]),
                ("Lower Arch", [1, 2, 2, 2, 1]),
                ("Dip Mid", [0, 1, 1, 1, 0]),
                ("Peak Mid", [2, 1, 1, 1, 2]),
                ("ZigZag A", [0, 1, 0, 1, 0]),
                ("ZigZag B", [2, 1, 2, 1, 2]),
                ("Bridge Top", [1, 0, 1, 0, 1]),
                ("Bridge Bot", [1, 2, 1, 2, 1]),
                ("Pulse A", [0, 0, 2, 0, 0]),
                ("Pulse B", [2, 2, 0, 2, 2]),
                ("Core Horizon", [1, 0, 2, 0, 1])
            ]
            return patterns.map { name, rowIndices in
                (name, rowIndices.enumerated().map { col, row in GridPosition(col: col, row: row) })
            }
        }
    }

    private func evaluateGrid(
        _ grid: [[SlotSymbol]],
        stage: Int,
        cols: Int,
        rows: Int,
        decrypted: Set<Int>
    ) -> (wins: [PaylineWin], totalBase: Double) {
        var wins: [PaylineWin] = []
        let lines = paylines(for: stage, cols: cols, rows: rows)

        for (name, positions) in lines {
            // All positions on a payline must be decrypted to score full line,
            // or in 5-col grids we check consecutive unlocked matching symbols from col 0.
            var unlockedSymbols: [(GridPosition, SlotSymbol)] = []
            for pos in positions {
                guard isUnlocked(col: pos.col, row: pos.row, cols: cols, stage: stage, decrypted: decrypted) else {
                    break
                }
                unlockedSymbols.append((pos, grid[pos.col][pos.row]))
            }

            guard unlockedSymbols.count >= 3 else { continue }

            if let match = matchPrefix(unlockedSymbols, stage: stage, lineName: name) {
                wins.append(match)
            }
        }

        // Stage 4 Adjacent Ways bonus: check if adjacent left-to-right columns share any non-payline 3+ match
        if stage >= 4 {
            let candidateSymbols = SlotSymbol.allCases.filter { $0 != .wild && $0 != .multiplier2x && $0 != .scatter }
            for target in candidateSymbols {
                var matchingCols: [[GridPosition]] = []
                for c in 0..<cols {
                    var colHits: [GridPosition] = []
                    for r in 0..<rows {
                        guard isUnlocked(col: c, row: r, cols: cols, stage: stage, decrypted: decrypted) else { continue }
                        let s = grid[c][r]
                        if s == target || s == .wild || s == .multiplier2x {
                            colHits.append(GridPosition(col: c, row: r))
                        }
                    }
                    if colHits.isEmpty { break }
                    matchingCols.append(colHits)
                }
                if matchingCols.count >= 3 {
                    let waysCount = matchingCols.reduce(1) { $0 * $1.count }
                    // Avoid double counting single straight lines; reward multi-way splits
                    if waysCount > 1 {
                        let positions = matchingCols.flatMap { $0 }
                        let lengthScale = matchingCols.count == 5 ? 2.0 : (matchingCols.count == 4 ? 1.4 : 1.0)
                        let waysMult = (target.threeOfAKindMultiplier * 0.12 * lengthScale * Double(min(6, waysCount - 1)))
                        wins.append(
                            PaylineWin(
                                lineName: "\(waysCount) Ways (\(target.displayName))",
                                symbol: target,
                                positions: positions,
                                baseMultiplier: waysMult
                            )
                        )
                    }
                }
            }
        }

        let total = wins.reduce(0.0) { $0 + $1.baseMultiplier }
        return (wins, total)
    }

    private func matchPrefix(
        _ line: [(GridPosition, SlotSymbol)],
        stage: Int,
        lineName: String
    ) -> PaylineWin? {
        // Determine target base symbol (first non-wild/non-2x symbol)
        var targetSymbol: SlotSymbol? = nil
        for (_, sym) in line {
            if sym == .scatter { return nil }
            if sym != .wild && sym != .multiplier2x {
                targetSymbol = sym
                break
            }
        }
        let resolvedTarget = targetSymbol ?? .wild

        var matchedPositions: [GridPosition] = []
        var has2xSymbol = false
        var hitsCenterOverclock = false

        for (pos, sym) in line {
            if sym == resolvedTarget || sym == .wild || sym == .multiplier2x {
                matchedPositions.append(pos)
                if sym == .multiplier2x { has2xSymbol = true }
                if stage >= 3 && pos.col == 1 && pos.row == 1 {
                    hitsCenterOverclock = true
                }
            } else {
                break
            }
        }

        // Stage 1: allow 2-of-a-kind left-to-right mini-wins so starter 3x1 machine has smooth hit rate (~95.5% RTP)
        if stage == 1 && matchedPositions.count == 2 {
            let pairMult = resolvedTarget.threeOfAKindMultiplier * 0.14
            return PaylineWin(
                lineName: "\(lineName) (Pair)",
                symbol: resolvedTarget,
                positions: matchedPositions,
                baseMultiplier: pairMult
            )
        }

        guard matchedPositions.count >= 3 else { return nil }

        let lengthFactor: Double
        switch matchedPositions.count {
        case 3: lengthFactor = 1.0
        case 4: lengthFactor = 2.5
        default: lengthFactor = 6.0
        }

        var mult = resolvedTarget.threeOfAKindMultiplier * lengthFactor
        if has2xSymbol { mult *= 2.0 }
        if hitsCenterOverclock { mult *= 2.0 }

        return PaylineWin(
            lineName: lineName,
            symbol: resolvedTarget,
            positions: matchedPositions,
            baseMultiplier: mult
        )
    }

    private func applyCascade(
        to grid: [[SlotSymbol]],
        clearing: Set<GridPosition>,
        cols: Int,
        rows: Int,
        stage: Int,
        decrypted: Set<Int>,
        strip: [SlotSymbol],
        rng: inout SystemRandomNumberGenerator
    ) -> [[SlotSymbol]] {
        var nextGrid = grid
        for c in 0..<cols {
            var remaining: [SlotSymbol] = []
            for r in (0..<rows).reversed() {
                let pos = GridPosition(col: c, row: r)
                if !isUnlocked(col: c, row: r, cols: cols, stage: stage, decrypted: decrypted) {
                    continue
                }
                if !clearing.contains(pos) {
                    remaining.append(grid[c][r])
                }
            }
            for r in (0..<rows).reversed() {
                if !isUnlocked(col: c, row: r, cols: cols, stage: stage, decrypted: decrypted) {
                    continue
                }
                if !remaining.isEmpty {
                    nextGrid[c][r] = remaining.removeFirst()
                } else {
                    nextGrid[c][r] = strip[Int.random(in: 0..<strip.count, using: &rng)]
                }
            }
        }
        return nextGrid
    }

    private func detectNearMiss(
        grid: [[SlotSymbol]],
        cols: Int,
        rows: Int,
        stage: Int,
        decrypted: Set<Int>
    ) -> Bool {
        guard cols >= 3 else { return false }
        for r in 0..<rows {
            guard isUnlocked(col: 0, row: r, cols: cols, stage: stage, decrypted: decrypted),
                  isUnlocked(col: 1, row: r, cols: cols, stage: stage, decrypted: decrypted) else {
                continue
            }
            let s0 = grid[0][r]
            let s1 = grid[1][r]
            if (s0 == s1 || s0 == .wild || s1 == .wild) && (s0.isHighTier || s1.isHighTier) {
                return true
            }
        }
        // Also check 2 Scatters in first two reels
        var scatterInFirstTwo = 0
        for c in 0..<2 {
            for r in 0..<rows where grid[c][r] == .scatter {
                scatterInFirstTwo += 1
            }
        }
        return scatterInFirstTwo >= 2
    }
}
