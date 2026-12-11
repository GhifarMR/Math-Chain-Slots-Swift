import Foundation
import SwiftUI

enum AppTab: Int, CaseIterable, Identifiable, Sendable {
    case slotLounge = 1
    case mathMiner = 2
    case techStore = 3
    case ledgerAnalytics = 4

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .slotLounge: return "Slot Lounge"
        case .mathMiner: return "Math Miner"
        case .techStore: return "Tech Store"
        case .ledgerAnalytics: return "Ledger & Stats"
        }
    }

    var shortLabel: String {
        switch self {
        case .slotLounge: return "Slots"
        case .mathMiner: return "Miner"
        case .techStore: return "Store"
        case .ledgerAnalytics: return "Ledger"
        }
    }

    var systemImage: String {
        switch self {
        case .slotLounge: return "die.face.5.fill"
        case .mathMiner: return "cpu.fill"
        case .techStore: return "cart.fill"
        case .ledgerAnalytics: return "chart.xyaxis.line"
        }
    }

    var shortcutKey: KeyEquivalent {
        switch self {
        case .slotLounge: return "1"
        case .mathMiner: return "2"
        case .techStore: return "3"
        case .ledgerAnalytics: return "4"
        }
    }
}

enum GlassThemeID: String, CaseIterable, Identifiable, Codable, Sendable {
    case sonomaGlass = "sonoma_glass"
    case obsidianTitanium = "obsidian_titanium"
    case macintosh1984 = "macintosh_1984"
    case holoIridescent = "holo_iridescent"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .sonomaGlass: return "Sonoma Prism"
        case .obsidianTitanium: return "Obsidian Titanium"
        case .macintosh1984: return "1984 Monochrome"
        case .holoIridescent: return "Holo-Iridescent"
        }
    }

    var subtitle: String {
        switch self {
        case .sonomaGlass: return "Default translucent macOS glass"
        case .obsidianTitanium: return "Brushed dark alloy & amber highlights"
        case .macintosh1984: return "Retro CRT phosphor monochrome"
        case .holoIridescent: return "Prismatic cybernetic aurora"
        }
    }

    var coreCost: Int {
        switch self {
        case .sonomaGlass: return 0
        case .obsidianTitanium: return 1
        case .macintosh1984: return 2
        case .holoIridescent: return 3
        }
    }

    var accentColor: Color {
        switch self {
        case .sonomaGlass: return Color(red: 0.35, green: 0.72, blue: 1.0)
        case .obsidianTitanium: return Color(red: 0.96, green: 0.68, blue: 0.28)
        case .macintosh1984: return Color(red: 0.58, green: 0.96, blue: 0.68)
        case .holoIridescent: return Color(red: 0.88, green: 0.48, blue: 1.0)
        }
    }
}

enum BlockStatus: String, Codable, CaseIterable, Sendable {
    case verified = "verified"
    case skipped = "skipped"
    case bossCleared = "bossCleared"

    var displayLabel: String {
        switch self {
        case .verified: return "Verified"
        case .skipped: return "Orphaned"
        case .bossCleared: return "Firewall Boss"
        }
    }
}

enum MathTier: Int, CaseIterable, Identifiable, Codable, Sendable {
    case tier1 = 1
    case tier2 = 2
    case tier3 = 3
    case tier4 = 4
    case tier5 = 5

    var id: Int { rawValue }

    var name: String {
        switch self {
        case .tier1: return "Speed Arithmetic"
        case .tier2: return "Linear Algebra"
        case .tier3: return "Exponents & Logs"
        case .tier4: return "Limits & Derivatives"
        case .tier5: return "Definite Integrals"
        }
    }

    var shortName: String {
        switch self {
        case .tier1: return "Arithmetic"
        case .tier2: return "Algebra"
        case .tier3: return "Exp & Logs"
        case .tier4: return "Calculus I"
        case .tier5: return "Integrals"
        }
    }

    var baseCredits: Double {
        switch self {
        case .tier1: return 25
        case .tier2: return 55
        case .tier3: return 110
        case .tier4: return 210
        case .tier5: return 360
        }
    }

    var baseXP: Double {
        switch self {
        case .tier1: return 18
        case .tier2: return 36
        case .tier3: return 65
        case .tier4: return 115
        case .tier5: return 190
        }
    }

    var requiredLevel: Int {
        switch self {
        case .tier1: return 1
        case .tier2: return 2
        case .tier3: return 4
        case .tier4: return 6
        case .tier5: return 9
        }
    }

    var tintColor: Color {
        switch self {
        case .tier1: return .cyan
        case .tier2: return .mint
        case .tier3: return .indigo
        case .tier4: return .orange
        case .tier5: return .pink
        }
    }
}

enum SlotSymbol: String, CaseIterable, Identifiable, Codable, Sendable {
    case cherry
    case coin
    case copperChip
    case battery
    case bell
    case silverBar
    case diamond
    case siliconChip
    case seven
    case wild
    case multiplier2x
    case scatter

    var id: String { rawValue }

    enum Rarity: String, Sendable {
        case common = "Common"
        case uncommon = "Uncommon"
        case rare = "Rare"
        case special = "Special"
    }

    var rarity: Rarity {
        switch self {
        case .cherry, .coin, .copperChip: return .common
        case .battery, .bell, .silverBar: return .uncommon
        case .diamond, .siliconChip, .seven: return .rare
        case .wild, .multiplier2x, .scatter: return .special
        }
    }

    var displayName: String {
        switch self {
        case .cherry: return "Cherry"
        case .coin: return "Hash Coin"
        case .copperChip: return "Copper Die"
        case .battery: return "Power Cell"
        case .bell: return "Chime Bell"
        case .silverBar: return "Silver Bullion"
        case .diamond: return "Prism Diamond"
        case .siliconChip: return "M-Series Core"
        case .seven: return "Triple 7"
        case .wild: return "WILD"
        case .multiplier2x: return "2x Overclock"
        case .scatter: return "SCATTER"
        }
    }

    var glyph: String {
        switch self {
        case .cherry: return "🍒"
        case .coin: return "🪙"
        case .copperChip: return "🟧"
        case .battery: return "🔋"
        case .bell: return "🔔"
        case .silverBar: return "🥈"
        case .diamond: return "💎"
        case .siliconChip: return "🧠"
        case .seven: return "777"
        case .wild: return "WILD"
        case .multiplier2x: return "2×"
        case .scatter: return "✨"
        }
    }

    var sfSymbol: String {
        switch self {
        case .cherry: return "leaf.fill"
        case .coin: return "bitcoinsign.circle.fill"
        case .copperChip: return "memorychip"
        case .battery: return "battery.100.bolt"
        case .bell: return "bell.fill"
        case .silverBar: return "rectangle.3.group.fill"
        case .diamond: return "diamond.fill"
        case .siliconChip: return "cpu.fill"
        case .seven: return "7.square.fill"
        case .wild: return "bolt.shield.fill"
        case .multiplier2x: return "multiply.circle.fill"
        case .scatter: return "sparkles"
        }
    }

    var accentColor: Color {
        switch self {
        case .cherry: return Color(red: 1.0, green: 0.28, blue: 0.42)
        case .coin: return Color(red: 1.0, green: 0.78, blue: 0.18)
        case .copperChip: return Color(red: 0.90, green: 0.48, blue: 0.24)
        case .battery: return Color(red: 0.24, green: 0.92, blue: 0.56)
        case .bell: return Color(red: 1.0, green: 0.84, blue: 0.35)
        case .silverBar: return Color(red: 0.78, green: 0.86, blue: 0.96)
        case .diamond: return Color(red: 0.32, green: 0.88, blue: 1.0)
        case .siliconChip: return Color(red: 0.65, green: 0.52, blue: 1.0)
        case .seven: return Color(red: 1.0, green: 0.36, blue: 0.24)
        case .wild: return Color(red: 1.0, green: 0.86, blue: 0.22)
        case .multiplier2x: return Color(red: 0.28, green: 0.94, blue: 0.98)
        case .scatter: return Color(red: 0.98, green: 0.44, blue: 0.92)
        }
    }

    /// Payout multiplier for 3-of-a-kind (scaled for 4- and 5-of-a-kind in Stage 4)
    var threeOfAKindMultiplier: Double {
        switch self {
        case .cherry: return 1.5
        case .coin: return 2.5
        case .copperChip: return 4.0
        case .battery: return 5.0
        case .bell: return 8.0
        case .silverBar: return 15.0
        case .diamond: return 25.0
        case .siliconChip: return 65.0
        case .seven: return 250.0
        case .wild: return 100.0
        case .multiplier2x: return 10.0
        case .scatter: return 6.0
        }
    }

    var isHighTier: Bool {
        rarity == .rare || self == .wild
    }

    var minimumStage: Int {
        switch self {
        case .wild, .multiplier2x: return 2
        default: return 1
        }
    }
}

enum BoosterType: String, CaseIterable, Identifiable, Codable, Sendable {
    case autoSpin2m
    case autoSpin5m
    case autoSpin10m
    case creditOverclock2x
    case quantumSurge3x
    case luckyAlgorithm

    var id: String { rawValue }

    var title: String {
        switch self {
        case .autoSpin2m: return "Auto-Spin Module (2m)"
        case .autoSpin5m: return "Auto-Spin Module (5m)"
        case .autoSpin10m: return "Auto-Spin Module (10m)"
        case .creditOverclock2x: return "2x Credit Overclock (3m)"
        case .quantumSurge3x: return "3x Quantum Surge (2m)"
        case .luckyAlgorithm: return "Lucky Algorithm (5m)"
        }
    }

    var shortName: String {
        switch self {
        case .autoSpin2m, .autoSpin5m, .autoSpin10m: return "Auto-Spin"
        case .creditOverclock2x: return "2× Overclock"
        case .quantumSurge3x: return "3× Surge"
        case .luckyAlgorithm: return "Lucky Algo"
        }
    }

    var description: String {
        switch self {
        case .autoSpin2m: return "Automatically triggers spins every 2.2s for 2 minutes."
        case .autoSpin5m: return "Automatically triggers spins every 2.2s for 5 minutes."
        case .autoSpin10m: return "Automatically triggers spins every 2.2s for 10 minutes."
        case .creditOverclock2x: return "Doubles all Slot Lounge payouts for 3 minutes."
        case .quantumSurge3x: return "Triples all Slot Lounge payouts for 2 minutes."
        case .luckyAlgorithm: return "Boosts Wild & Rare symbol weights for 5 minutes."
        }
    }

    var durationSeconds: TimeInterval {
        switch self {
        case .autoSpin2m: return 120
        case .autoSpin5m: return 300
        case .autoSpin10m: return 600
        case .creditOverclock2x: return 180
        case .quantumSurge3x: return 120
        case .luckyAlgorithm: return 300
        }
    }

    var cost: Double {
        switch self {
        case .autoSpin2m: return 150
        case .autoSpin5m: return 340
        case .autoSpin10m: return 620
        case .creditOverclock2x: return 450
        case .quantumSurge3x: return 750
        case .luckyAlgorithm: return 520
        }
    }

    var systemImage: String {
        switch self {
        case .autoSpin2m, .autoSpin5m, .autoSpin10m: return "arrow.trianglehead.2.clockwise.rotate.90"
        case .creditOverclock2x: return "bolt.fill"
        case .quantumSurge3x: return "flame.fill"
        case .luckyAlgorithm: return "sparkles"
        }
    }

    var tintColor: Color {
        switch self {
        case .autoSpin2m, .autoSpin5m, .autoSpin10m: return .cyan
        case .creditOverclock2x: return .yellow
        case .quantumSurge3x: return .orange
        case .luckyAlgorithm: return .purple
        }
    }

    /// Timer category so buying multiple Auto-Spins stacks duration cleanly.
    enum Category: String, Codable, CaseIterable, Identifiable, Sendable {
        case autoSpin
        case overclock2x
        case surge3x
        case luckyAlgorithm

        var id: String { rawValue }
    }

    var category: Category {
        switch self {
        case .autoSpin2m, .autoSpin5m, .autoSpin10m: return .autoSpin
        case .creditOverclock2x: return .overclock2x
        case .quantumSurge3x: return .surge3x
        case .luckyAlgorithm: return .luckyAlgorithm
        }
    }
}

enum UpgradeType: String, CaseIterable, Identifiable, Codable, Sendable {
    case chassisExpansion
    case highRollerChip
    case gpuHashrateAmplifier

    var id: String { rawValue }

    var title: String {
        switch self {
        case .chassisExpansion: return "Chassis Expansion"
        case .highRollerChip: return "High-Roller Chip"
        case .gpuHashrateAmplifier: return "GPU Hashrate Amplifier"
        }
    }

    var maxLevel: Int {
        switch self {
        case .chassisExpansion: return 3
        case .highRollerChip: return 5
        case .gpuHashrateAmplifier: return 10
        }
    }

    var systemImage: String {
        switch self {
        case .chassisExpansion: return "square.grid.3x3.topleft.filled"
        case .highRollerChip: return "dollarsign.gauge.chart.lefthalf.righthalf"
        case .gpuHashrateAmplifier: return "gpu"
        }
    }

    func description(forCurrentLevel level: Int) -> String {
        switch self {
        case .chassisExpansion:
            switch level {
            case 0: return "Expands grid to Stage 2 Dual-Core (3×2, 4 paylines) & 4 Chip Slots."
            case 1: return "Expands grid to Stage 3 Matrix (3×3, Overclock Center) & 4 Chip Slots."
            case 2: return "Expands grid to Stage 4 Widescreen Pro (5×3, Cascades, 2×2 Jumbo) & 5 Chip Slots."
            default: return "Maximum Widescreen Pro 15-Slot chassis unlocked."
            }
        case .highRollerChip:
            return "Raises maximum slot wager limit (Current max: \(Int(Self.maxBet(forLevel: level))) HC)."
        case .gpuHashrateAmplifier:
            return "Permanently increases Math Mining credit yields by +10% per level (Current: +\(level * 10)%)."
        }
    }

    func cost(forCurrentLevel level: Int) -> Double {
        switch self {
        case .chassisExpansion:
            switch level {
            case 0: return 650
            case 1: return 2_400
            case 2: return 7_500
            default: return 0
            }
        case .highRollerChip:
            return 300 * pow(2.3, Double(level))
        case .gpuHashrateAmplifier:
            return 220 * pow(1.65, Double(level))
        }
    }

    static func maxBet(forLevel level: Int) -> Double {
        switch level {
        case 0: return 50
        case 1: return 150
        case 2: return 500
        case 3: return 1_500
        case 4: return 5_000
        default: return 25_000
        }
    }
}

enum ChipKind: String, CaseIterable, Identifiable, Codable, Sendable {
    case calculusChip
    case overvoltChip
    case chainReactionChip
    case quantumSiphonChip
    case precisionCoreChip

    var id: String { rawValue }

    var title: String {
        switch self {
        case .calculusChip: return "Calculus Chip"
        case .overvoltChip: return "Overvolt Chip"
        case .chainReactionChip: return "Chain Reaction Chip"
        case .quantumSiphonChip: return "Quantum Siphon Chip"
        case .precisionCoreChip: return "Precision Core Chip"
        }
    }

    var systemImage: String {
        switch self {
        case .calculusChip: return "function"
        case .overvoltChip: return "bolt.batteryblock.fill"
        case .chainReactionChip: return "link.circle.fill"
        case .quantumSiphonChip: return "atom"
        case .precisionCoreChip: return "scope"
        }
    }

    var tintColor: Color {
        switch self {
        case .calculusChip: return .orange
        case .overvoltChip: return .green
        case .chainReactionChip: return .cyan
        case .quantumSiphonChip: return .purple
        case .precisionCoreChip: return .mint
        }
    }

    func effectDescription(prismatic: Bool) -> String {
        let factor = prismatic ? 2 : 1
        switch self {
        case .calculusChip:
            return "+\(5 * factor)% Wild spawn weight for 3 spins after solving a Derivative or Integral block."
        case .overvoltChip:
            return "Extends active Auto-Spin duration by +\(3 * factor)s whenever a Battery symbol lands."
        case .chainReactionChip:
            let step = prismatic ? "1.0x" : "0.5x"
            return "Escalates win multiplier by +\(step) with each consecutive Cascade."
        case .quantumSiphonChip:
            return "+\(8 * factor)% chance to drop Quantum Hacks & Free Spin Tickets across loops."
        case .precisionCoreChip:
            return "+\(15 * factor)% Math Mining XP and faster Streak Multiplier growth."
        }
    }
}

nonisolated struct MachineStageSpec: Sendable {
    let stage: Int
    let name: String
    let columns: Int
    let rows: Int
    let paylineSummary: String
    let mechanicSummary: String

    static func spec(for stage: Int) -> MachineStageSpec {
        switch stage {
        case 1:
            return MachineStageSpec(
                stage: 1,
                name: "Classic 3-Slot",
                columns: 3,
                rows: 1,
                paylineSummary: "1 center horizontal payline",
                mechanicSummary: "Starter chassis for building initial bankroll."
            )
        case 2:
            return MachineStageSpec(
                stage: 2,
                name: "Dual-Core 6-Slot",
                columns: 3,
                rows: 2,
                paylineSummary: "4 patterns (2 horizontal, 2 diagonal crosses)",
                mechanicSummary: "Unlocks WILD and 2x Overclock Multiplier symbols."
            )
        case 3:
            return MachineStageSpec(
                stage: 3,
                name: "Matrix 9-Slot",
                columns: 3,
                rows: 3,
                paylineSummary: "8 patterns (3 horizontal, 3 vertical, 2 diagonal)",
                mechanicSummary: "Overclock Center Tile: center tile grants 2x payout multiplier."
            )
        default:
            return MachineStageSpec(
                stage: 4,
                name: "Widescreen Pro 15-Slot",
                columns: 5,
                rows: 3,
                paylineSummary: "20 paylines + Adjacent Ways",
                mechanicSummary: "Cascade shattering drops + 2×2 Jumbo Symbols."
            )
        }
    }
}
