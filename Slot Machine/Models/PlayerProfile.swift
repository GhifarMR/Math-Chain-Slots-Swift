import Foundation
import SwiftData

@Model
final class PlayerProfile {
    var credits: Double
    var level: Int
    var xp: Double
    var gridStage: Int
    var heatMeter: Double
    var genesisCores: Int
    var activeThemeID: String
    var unlockedThemesRaw: [String]

    // Cross-loop synergy consumables
    var quantumHacks: Int
    var freeSpinTickets: Int
    var multiplierOrbs: Int
    var decryptionKeys: Int

    // Encrypted tile decryption state
    var decryptedTileIndices: [Int]
    var blocksTowardNextDecrypt: Int

    // Lifetime & progression tracking
    var blocksSolvedTotal: Int
    var blocksSinceLastBoss: Int
    var totalSpins: Int
    var totalWagered: Double
    var totalWon: Double
    var adaptiveSkillOffset: Double
    var calculusBuffSpinsRemaining: Int

    init(
        credits: Double = 300,
        level: Int = 1,
        xp: Double = 0,
        gridStage: Int = 1,
        heatMeter: Double = 0,
        genesisCores: Int = 0,
        activeThemeID: String = GlassThemeID.sonomaGlass.rawValue,
        unlockedThemesRaw: [String] = [GlassThemeID.sonomaGlass.rawValue],
        quantumHacks: Int = 1,
        freeSpinTickets: Int = 1,
        multiplierOrbs: Int = 0,
        decryptionKeys: Int = 0,
        decryptedTileIndices: [Int] = [0, 1, 2],
        blocksTowardNextDecrypt: Int = 0,
        blocksSolvedTotal: Int = 0,
        blocksSinceLastBoss: Int = 0,
        totalSpins: Int = 0,
        totalWagered: Double = 0,
        totalWon: Double = 0,
        adaptiveSkillOffset: Double = 0,
        calculusBuffSpinsRemaining: Int = 0
    ) {
        self.credits = credits
        self.level = level
        self.xp = xp
        self.gridStage = gridStage
        self.heatMeter = heatMeter
        self.genesisCores = genesisCores
        self.activeThemeID = activeThemeID
        self.unlockedThemesRaw = unlockedThemesRaw
        self.quantumHacks = quantumHacks
        self.freeSpinTickets = freeSpinTickets
        self.multiplierOrbs = multiplierOrbs
        self.decryptionKeys = decryptionKeys
        self.decryptedTileIndices = decryptedTileIndices
        self.blocksTowardNextDecrypt = blocksTowardNextDecrypt
        self.blocksSolvedTotal = blocksSolvedTotal
        self.blocksSinceLastBoss = blocksSinceLastBoss
        self.totalSpins = totalSpins
        self.totalWagered = totalWagered
        self.totalWon = totalWon
        self.adaptiveSkillOffset = adaptiveSkillOffset
        self.calculusBuffSpinsRemaining = calculusBuffSpinsRemaining
    }

    var activeTheme: GlassThemeID {
        GlassThemeID(rawValue: activeThemeID) ?? .sonomaGlass
    }

    var xpRequiredForNextLevel: Double {
        100.0 * pow(1.32, Double(max(0, level - 1)))
    }

    var xpProgressFraction: Double {
        min(1.0, max(0.0, xp / max(1.0, xpRequiredForNextLevel)))
    }

    /// Genesis Cores permanently boost Base RTP (+0.35% per core, capped at +4.2%)
    var genesisRTPBonus: Double {
        min(0.042, Double(genesisCores) * 0.0035)
    }

    /// Genesis Cores permanently multiply XP gain (+20% per core)
    var genesisXPMultiplier: Double {
        1.0 + Double(genesisCores) * 0.20
    }

    /// Chip deck capacity expands with Chassis stage (3 base, 4 at stage 2/3, 5 at stage 4)
    var chipDeckCapacity: Int {
        switch gridStage {
        case 1: return 3
        case 2, 3: return 4
        default: return 5
        }
    }

    var totalTilesInCurrentStage: Int {
        let spec = MachineStageSpec.spec(for: gridStage)
        return spec.columns * spec.rows
    }

    func isTileDecrypted(col: Int, row: Int) -> Bool {
        let spec = MachineStageSpec.spec(for: gridStage)
        let flatIndex = row * spec.columns + col
        if gridStage == 1 { return true }
        return decryptedTileIndices.contains(flatIndex)
    }

    var encryptedTileCount: Int {
        let total = totalTilesInCurrentStage
        let decrypted = (0..<total).filter { decryptedTileIndices.contains($0) }.count
        return max(0, total - decrypted)
    }

    /// Number of math blocks needed to decrypt the next encrypted tile.
    var blocksRequiredPerDecrypt: Int {
        switch gridStage {
        case 2: return 2
        case 3: return 3
        default: return 4
        }
    }

    var canHardFork: Bool {
        gridStage >= 4 && level >= 8
    }

    var projectedGenesisCoresFromFork: Int {
        guard canHardFork else { return 0 }
        let levelBonus = max(1, (level - 6) / 2)
        let wealthBonus = credits >= 25_000 ? 1 : 0
        return levelBonus + wealthBonus
    }
}
