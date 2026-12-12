import AppKit
import Foundation
import Observation
import SwiftData
import SwiftUI

struct GambleHashState: Identifiable, Sendable {
    let id = UUID()
    let originalWin: Double
    let problem: MathProblem
    var secondsRemaining: Double = 7.0
}

struct ToastNotice: Identifiable, Equatable, Sendable {
    let id = UUID()
    let title: String
    let subtitle: String
    let systemImage: String
    let tint: Color
}

@Observable
final class AppState {
    // Dependencies
    let slotEngine = SlotEngine()
    let mathEngine = MathGeneratorEngine()
    let boosterManager = BoosterTimerManager()
    let audioManager = AudioEngineManager()

    private var modelContext: ModelContext?

    // Persisted active state cached for fast reactive UI
    var profile: PlayerProfile = PlayerProfile()
    var upgrades: [UpgradeType: Int] = [:]
    var chips: [ModifierChip] = []
    var ledgerRecords: [MinedBlockRecord] = []

    // Navigation & Windowing
    var selectedTab: AppTab = .slotLounge {
        didSet {
            syncTimerPauseState()
            audioManager.playButtonClick()
        }
    }
    var isPiPOpen: Bool = false {
        didSet {
            syncTimerPauseState()
        }
    }

    // Slot Lounge Runtime State
    var currentBet: Double = 10
    var isSpinning: Bool = false
    var spinStartTime: Date = Date()
    var reelStopDates: [Date] = []
    var nearMissReelIndex: Int? = nil
    var displayedGrid: [[SlotSymbol]] = [
        [.cherry], [.coin], [.seven]
    ]
    var winningPositions: Set<GridPosition> = []
    var activeJumboOrigin: GridPosition? = nil
    var activeCascadeBadge: String? = nil
    var lastWinAmount: Double = 0
    var lastWinBanner: String? = nil
    var lastWinBurstDate: Date? = nil
    var lastWinBurstIsBig: Bool = false
    var useFreeSpinTicket: Bool = false
    var useMultiplierOrb: Bool = false
    var showPaytableSheet: Bool = false
    var activeGambleHash: GambleHashState? = nil
    private var gambleTask: Task<Void, Never>?

    // Math Miner Runtime State
    var selectedMathTier: MathTier = .tier1
    var currentProblem: MathProblem?
    var problemStartTime: Date = Date()
    var streakCount: Int = 0
    var isFirewallBossActive: Bool = false
    var bossLayerIndex: Int = 0
    var bossSecondsRemaining: Double = 22.0
    var mathInputText: String = ""
    var mathFeedbackMessage: String? = nil
    var mathFeedbackIsPositive: Bool = true
    var fractureProgress: Double = 0.0
    private var bossTimerTask: Task<Void, Never>?

    // Transient UI notifications
    var toastQueue: [ToastNotice] = []
    var activeToast: ToastNotice? = nil
    private var toastDismissTask: Task<Void, Never>?

    init() {
        boosterManager.onAutoSpinTick = { [weak self] in
            self?.triggerAutoSpin()
        }
        boosterManager.startLoop()
    }

    func attach(modelContext: ModelContext) {
        guard self.modelContext == nil else { return }
        self.modelContext = modelContext
        loadAllData()
        normalizeDisplayedGridForStage()
        if currentProblem == nil {
            loadNextMathProblem()
        }
        syncTimerPauseState()
    }

    // MARK: - Data Loading & Persistence
    private func loadAllData() {
        guard let modelContext else { return }

        let profileDescriptor = FetchDescriptor<PlayerProfile>()
        if let existing = try? modelContext.fetch(profileDescriptor).first {
            self.profile = existing
        } else {
            let fresh = PlayerProfile()
            modelContext.insert(fresh)
            self.profile = fresh
        }

        let upgradeDescriptor = FetchDescriptor<OwnedUpgrade>()
        let fetchedUpgrades = (try? modelContext.fetch(upgradeDescriptor)) ?? []
        var upgradeMap: [UpgradeType: Int] = [:]
        for item in fetchedUpgrades {
            if let type = item.upgradeType {
                upgradeMap[type] = item.level
            }
        }
        for type in UpgradeType.allCases where upgradeMap[type] == nil {
            let newRow = OwnedUpgrade(upgradeID: type.rawValue, level: 0)
            modelContext.insert(newRow)
            upgradeMap[type] = 0
        }
        self.upgrades = upgradeMap

        let chipDescriptor = FetchDescriptor<ModifierChip>(sortBy: [SortDescriptor(\.acquiredAt, order: .reverse)])
        let fetchedChips = (try? modelContext.fetch(chipDescriptor)) ?? []
        if fetchedChips.isEmpty {
            let starterChip = ModifierChip(kind: .calculusChip, isPrismatic: false, isEquipped: true, equippedSlotIndex: 0)
            modelContext.insert(starterChip)
            self.chips = [starterChip]
        } else {
            self.chips = fetchedChips
        }

        refreshLedger()
        saveContext()
    }

    private func refreshLedger() {
        guard let modelContext else { return }
        let descriptor = FetchDescriptor<MinedBlockRecord>(sortBy: [SortDescriptor(\.timestamp, order: .reverse)])
        self.ledgerRecords = (try? modelContext.fetch(descriptor)) ?? []
    }

    private func saveContext() {
        try? modelContext?.save()
    }

    // MARK: - Computed Helpers
    var maxBetLimit: Double {
        UpgradeType.maxBet(forLevel: upgrades[.highRollerChip] ?? 0)
    }

    var gpuHashrateMultiplier: Double {
        let lvl = upgrades[.gpuHashrateAmplifier] ?? 0
        return 1.0 + Double(lvl) * 0.10
    }

    var equippedChips: [ModifierChip] {
        chips.filter { $0.isEquipped }.sorted { ($0.equippedSlotIndex ?? 99) < ($1.equippedSlotIndex ?? 99) }
    }

    var streakMultiplier: Double {
        switch streakCount {
        case 0: return 1.0
        case 1: return 1.5
        case 2: return 2.0
        default: return 3.0
        }
    }

    func hasEquippedChip(_ kind: ChipKind) -> (active: Bool, prismatic: Bool) {
        let matching = equippedChips.filter { $0.kind == kind }
        guard !matching.isEmpty else { return (false, false) }
        return (true, matching.contains { $0.isPrismatic })
    }

    var effectiveRTPPercent: Double {
        95.5 + (profile.genesisRTPBonus * 100.0) + (boosterManager.isLuckyAlgorithmActive ? 1.8 : 0.0)
    }

    // MARK: - Navigation & Timers
    private func syncTimerPauseState() {
        boosterManager.setSlotPresence(inSlotLounge: selectedTab == .slotLounge, isPiPOpen: isPiPOpen)
    }

    // MARK: - Slot Controls & Spin Execution
    func adjustBet(delta: Double) {
        let step = betStepAmount()
        let next = currentBet + (delta > 0 ? step : -step)
        currentBet = min(maxBetLimit, max(5, next))
        audioManager.playButtonClick()
    }

    func setMaxBet() {
        let affordable = max(5, floor(profile.credits / 5.0) * 5.0)
        currentBet = min(maxBetLimit, affordable)
        audioManager.playButtonClick()
    }

    private func betStepAmount() -> Double {
        if currentBet >= 1000 { return 250 }
        if currentBet >= 250 { return 50 }
        if currentBet >= 50 { return 10 }
        return 5
    }

    func normalizeDisplayedGridForStage() {
        let spec = MachineStageSpec.spec(for: profile.gridStage)
        if displayedGrid.count == spec.columns && (displayedGrid.first?.count ?? 0) == spec.rows {
            return
        }
        let defaults: [SlotSymbol] = [.seven, .diamond, .siliconChip, .bell, .coin, .battery]
        displayedGrid = (0..<spec.columns).map { c in
            (0..<spec.rows).map { r in
                defaults[(c + r) % defaults.count]
            }
        }
    }

    private func triggerAutoSpin() {
        guard !isSpinning, activeGambleHash == nil else { return }
        if profile.credits >= currentBet || profile.freeSpinTickets > 0 {
            spin(isAutoTriggered: true)
        }
    }

    func spin(isAutoTriggered: Bool = false) {
        guard !isSpinning, activeGambleHash == nil else { return }

        let usingFreeTicket = (useFreeSpinTicket || (isAutoTriggered && profile.credits < currentBet)) && profile.freeSpinTickets > 0
        let wager = min(currentBet, maxBetLimit)

        if !usingFreeTicket {
            guard profile.credits >= wager else {
                pushToast(
                    title: "Insufficient Credits",
                    subtitle: "Mine Math Blocks to generate more Hash Credits!",
                    systemImage: "cpu.fill",
                    tint: .orange
                )
                audioManager.playErrorBuzz()
                return
            }
            profile.credits -= wager
            profile.totalWagered += wager
        } else {
            profile.freeSpinTickets -= 1
            useFreeSpinTicket = false
        }

        let usingOrb = useMultiplierOrb && profile.multiplierOrbs > 0
        if usingOrb {
            profile.multiplierOrbs -= 1
            useMultiplierOrb = false
        }

        profile.totalSpins += 1

        let calculusChip = hasEquippedChip(.calculusChip)
        let chainChip = hasEquippedChip(.chainReactionChip)
        let siphonChip = hasEquippedChip(.quantumSiphonChip)

        let calculusActive = calculusChip.active && profile.calculusBuffSpinsRemaining > 0
        if profile.calculusBuffSpinsRemaining > 0 {
            profile.calculusBuffSpinsRemaining -= 1
        }

        let modifiers = SpinModifiers(
            stage: profile.gridStage,
            wager: wager,
            isFreeSpin: usingFreeTicket,
            decryptedIndices: Set(profile.decryptedTileIndices),
            genesisRTPBonus: profile.genesisRTPBonus,
            genesisXPMultiplier: profile.genesisXPMultiplier,
            isFeverActive: boosterManager.isFeverActive,
            feverMultiplier: boosterManager.feverMultiplier,
            hasOverclock2x: boosterManager.isOverclock2xActive,
            hasSurge3x: boosterManager.isSurge3xActive,
            hasLuckyAlgorithm: boosterManager.isLuckyAlgorithmActive,
            hasMultiplierOrb: usingOrb,
            calculusWildBoostActive: calculusActive,
            calculusPrismatic: calculusChip.prismatic,
            chainReactionActive: chainChip.active,
            chainReactionPrismatic: chainChip.prismatic,
            quantumSiphonActive: siphonChip.active,
            quantumSiphonPrismatic: siphonChip.prismatic
        )

        let outcome = slotEngine.executeSpin(modifiers: modifiers)

        isSpinning = true
        winningPositions = []
        activeJumboOrigin = nil
        activeCascadeBadge = nil
        lastWinBanner = nil

        let now = Date()
        spinStartTime = now

        var stops: [Date] = []
        for col in 0..<outcome.columns {
            let baseDelay = 0.65 + Double(col) * 0.28
            let nearMissExtra = (outcome.isNearMiss && col == outcome.columns - 1) ? 0.95 : 0.0
            stops.append(now.addingTimeInterval(baseDelay + nearMissExtra))
        }
        reelStopDates = stops
        nearMissReelIndex = outcome.isNearMiss ? (outcome.columns - 1) : nil

        Task { @MainActor [weak self] in
            guard let self else { return }
            await self.animateSpinSequence(outcome: outcome, wager: wager)
        }
    }

    private func animateSpinSequence(outcome: SpinOutcome, wager: Double) async {
        // Staggered reel lock SFX & haptics
        for col in 0..<outcome.columns {
            let stopDate = reelStopDates[col]
            let remaining = stopDate.timeIntervalSinceNow
            if remaining > 0 {
                if nearMissReelIndex == col {
                    // Rising pitch ticks during near-miss suspense
                    let tickSteps = 7
                    let interval = remaining / Double(tickSteps)
                    for step in 0..<tickSteps {
                        try? await Task.sleep(for: .seconds(interval))
                        audioManager.playReelTick(pitchShiftCents: Float(step) * 140.0)
                    }
                } else {
                    audioManager.playReelTick(pitchShiftCents: Float(col) * 40.0)
                    try? await Task.sleep(for: .seconds(remaining))
                }
            }
            if col == 0, let firstGrid = outcome.steps.first?.grid {
                displayedGrid = firstGrid
            }
            audioManager.playReelLock(reelIndex: col)
            HapticManager.shared.triggerImportantEvent(
                .alignment,
                isAutoSpinning: boosterManager.isAutoSpinActive
            )
        }

        nearMissReelIndex = nil

        // Play cascade steps (Stage 1-3 has 1 step, Stage 4 can cascade multiple times)
        for (idx, step) in outcome.steps.enumerated() {
            displayedGrid = step.grid
            winningPositions = step.winningPositions
            activeJumboOrigin = step.jumboOrigin

            if !step.wins.isEmpty {
                if idx > 0 {
                    activeCascadeBadge = "CASCADE ×\(idx + 1)"
                    audioManager.playCrystalShatter()
                }
                try? await Task.sleep(for: .milliseconds(idx == 0 ? 480 : 620))
            }
        }

        // Apply payouts & synergies
        isSpinning = false
        lastWinAmount = outcome.totalPayout

        if outcome.totalPayout > 0 {
            profile.credits += outcome.totalPayout
            profile.totalWon += outcome.totalPayout

            let ratio = outcome.totalPayout / max(1.0, wager)
            let tier: WinAudioTier = ratio >= 25 ? .jackpot : (ratio >= 10 ? .big : (ratio >= 3 ? .medium : .small))
            audioManager.playWinCelebration(tier: tier)
            lastWinBurstDate = Date()
            lastWinBurstIsBig = ratio >= 5.0
            HapticManager.shared.triggerImportantEvent(
                .levelChange,
                isAutoSpinning: boosterManager.isAutoSpinActive,
                bypassAutoSpinSuppression: outcome.triggeredBigWin
            )

            if let firstWin = outcome.steps.first?.wins.first {
                lastWinBanner = "\(firstWin.lineName) • +\(Int(outcome.totalPayout)) HC"
            } else {
                lastWinBanner = "WIN • +\(Int(outcome.totalPayout)) HC"
            }
        } else {
            lastWinBanner = nil
        }

        // Overvolt Chip synergy: Battery extends Auto-Spin
        if outcome.batteryCount > 0 && boosterManager.isAutoSpinActive {
            let overvolt = hasEquippedChip(.overvoltChip)
            if overvolt.active {
                let extra = TimeInterval(outcome.batteryCount * (overvolt.prismatic ? 6 : 3))
                boosterManager.extendAutoSpin(by: extra)
                pushToast(
                    title: "Overvolt Triggered",
                    subtitle: "Auto-Spin extended +\(Int(extra))s",
                    systemImage: "bolt.batteryblock.fill",
                    tint: .green
                )
            }
        }

        // Scatter Free Spins
        if outcome.awardedFreeSpins > 0 {
            profile.freeSpinTickets += outcome.awardedFreeSpins
            pushToast(
                title: "Scatter Bonus!",
                subtitle: "+\(outcome.awardedFreeSpins) Free Spin Ticket(s) earned",
                systemImage: "sparkles",
                tint: .purple
            )
        }

        // Quantum Hack cross-loop drop
        if outcome.droppedQuantumHack {
            profile.quantumHacks += 1
            pushToast(
                title: "Quantum Hack Dropped!",
                subtitle: "Use in Math Miner to shatter a block instantly",
                systemImage: "wand.and.stars",
                tint: .cyan
            )
        }

        // Heat Meter -> Overdrive Fever Mode (45s, 2x-10x)
        if !boosterManager.isFeverActive {
            profile.heatMeter = min(1.0, profile.heatMeter + outcome.heatEarned)
            if profile.heatMeter >= 1.0 {
                profile.heatMeter = 0.0
                var rng = SystemRandomNumberGenerator()
                let feverMult = Double(Int.random(in: 2...10, using: &rng))
                boosterManager.activateFever(multiplier: feverMult)
                audioManager.playFeverActivate()
                HapticManager.shared.triggerImportantEvent(.levelChange, bypassAutoSpinSuppression: true)
                pushToast(
                    title: "OVERDRIVE FEVER!",
                    subtitle: "\(Int(feverMult))× Global Multiplier active for 45s",
                    systemImage: "flame.fill",
                    tint: .orange
                )
            }
        }

        grantXP(outcome.xpEarned)
        saveContext()

        // Optional Gamble Hash (7-second Double or Nothing) on big wins
        if outcome.triggeredBigWin && !boosterManager.isAutoSpinActive {
            startGambleHash(originalWin: outcome.totalPayout)
        }
    }

    // MARK: - Gamble Hash (Double or Nothing)
    private func startGambleHash(originalWin: Double) {
        gambleTask?.cancel()
        let problem = mathEngine.generateGambleHashProblem()
        activeGambleHash = GambleHashState(originalWin: originalWin, problem: problem, secondsRemaining: 7.0)

        gambleTask = Task { @MainActor [weak self] in
            while let self, var state = self.activeGambleHash, state.secondsRemaining > 0 {
                try? await Task.sleep(for: .milliseconds(100))
                if Task.isCancelled { return }
                state.secondsRemaining = max(0, state.secondsRemaining - 0.1)
                self.activeGambleHash = state
                if state.secondsRemaining <= 0 {
                    self.forfeitGambleHash(reason: "Time expired!")
                    return
                }
            }
        }
    }

    func declineGambleHash() {
        gambleTask?.cancel()
        activeGambleHash = nil
        audioManager.playButtonClick()
    }

    func submitGambleHashAnswer(_ rawInput: String) {
        guard let state = activeGambleHash else { return }
        gambleTask?.cancel()

        let trimmed = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        if let val = Int(trimmed), val == state.problem.answer {
            profile.credits += state.originalWin
            lastWinAmount += state.originalWin
            lastWinBanner = "GAMBLE HASH DOUBLED! +\(Int(state.originalWin * 2)) HC"
            audioManager.playWinCelebration(tier: .jackpot)
            lastWinBurstDate = Date()
            lastWinBurstIsBig = true
            HapticManager.shared.triggerImportantEvent(.levelChange)
            pushToast(
                title: "Hash Verified! 2×",
                subtitle: "Doubled payout to +\(Int(state.originalWin * 2)) HC",
                systemImage: "checkmark.seal.fill",
                tint: .green
            )
            activeGambleHash = nil
            saveContext()
        } else {
            forfeitGambleHash(reason: "Incorrect hash!")
        }
    }

    private func forfeitGambleHash(reason: String) {
        guard let state = activeGambleHash else { return }
        let penalty = (state.originalWin * 0.5).rounded()
        profile.credits = max(0, profile.credits - penalty)
        lastWinBanner = "Gamble Failed (-50%)"
        audioManager.playErrorBuzz()
        pushToast(
            title: reason,
            subtitle: "Forfeited \(Int(penalty)) HC",
            systemImage: "xmark.octagon.fill",
            tint: .red
        )
        activeGambleHash = nil
        saveContext()
    }

    // MARK: - Math Miner Loop
    func selectMathTier(_ tier: MathTier) {
        guard profile.level >= tier.requiredLevel else {
            pushToast(
                title: "Tier Locked",
                subtitle: "Reach Level \(tier.requiredLevel) to unlock \(tier.name)",
                systemImage: "lock.fill",
                tint: .orange
            )
            return
        }
        selectedMathTier = tier
        if !isFirewallBossActive {
            loadNextMathProblem()
        }
        audioManager.playButtonClick()
    }

    func loadNextMathProblem() {
        bossTimerTask?.cancel()

        // Check Firewall Boss spawn (every 25 cleared blocks, or upon hitting multiples of 10 levels)
        if !isFirewallBossActive && profile.blocksSinceLastBoss >= 25 {
            startFirewallBoss()
            return
        }

        currentProblem = mathEngine.generateProblem(
            tier: selectedMathTier,
            adaptiveOffset: profile.adaptiveSkillOffset
        )
        problemStartTime = Date()
        mathInputText = ""
        fractureProgress = 0
    }

    private func startFirewallBoss() {
        isFirewallBossActive = true
        bossLayerIndex = 0
        bossSecondsRemaining = 22.0
        let bossTier = MathTier(rawValue: min(selectedMathTier.rawValue + 1, 5)) ?? selectedMathTier
        currentProblem = mathEngine.generateProblem(
            tier: bossTier,
            adaptiveOffset: profile.adaptiveSkillOffset + 1.0,
            isBossLayer: true,
            bossLayerIndex: 0
        )
        problemStartTime = Date()
        mathInputText = ""
        fractureProgress = 0.15

        pushToast(
            title: "FIREWALL BOSS DETECTED!",
            subtitle: "Clear 3 timed math layers for a rare Chip & Decryption Key",
            systemImage: "shield.lefthalf.filled.trianglebadge.exclamationmark",
            tint: .red
        )
        startBossCountdown()
    }

    private func startBossCountdown() {
        bossTimerTask?.cancel()
        bossSecondsRemaining = 22.0
        bossTimerTask = Task { @MainActor [weak self] in
            while let self, self.isFirewallBossActive, self.bossSecondsRemaining > 0 {
                try? await Task.sleep(for: .milliseconds(100))
                if Task.isCancelled { return }
                self.bossSecondsRemaining = max(0, self.bossSecondsRemaining - 0.1)
                if self.bossSecondsRemaining <= 0 {
                    self.handleBossTimeout()
                    return
                }
            }
        }
    }

    private func handleBossTimeout() {
        bossTimerTask?.cancel()
        isFirewallBossActive = false
        profile.blocksSinceLastBoss = 0
        streakCount = 0
        audioManager.playErrorBuzz()
        mathFeedbackMessage = "Firewall Boss escaped! Streak reset."
        mathFeedbackIsPositive = false
        if let problem = currentProblem {
            recordLedgerEntry(problem: problem, duration: 22.0, credits: 0, xp: 0, status: .skipped)
        }
        loadNextMathProblem()
        saveContext()
    }

    func updateMathInput(_ newText: String) {
        mathInputText = newText
        // Visual progressive fracture feedback as the player types
        let count = newText.trimmingCharacters(in: .whitespaces).count
        let base = isFirewallBossActive ? (Double(bossLayerIndex) * 0.30) : 0.0
        fractureProgress = min(0.85, base + Double(count) * 0.18)
    }

    func submitMathAnswer() {
        guard let problem = currentProblem else { return }
        let cleaned = mathInputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let parsed = Int(cleaned) else {
            audioManager.playErrorBuzz()
            mathFeedbackMessage = "Enter a valid integer"
            mathFeedbackIsPositive = false
            return
        }

        if parsed == problem.answer {
            let duration = max(0.3, Date().timeIntervalSince(problemStartTime))
            handleSolvedProblem(problem, duration: duration, viaQuantumHack: false)
        } else {
            streakCount = 0
            audioManager.playErrorBuzz()
            mathFeedbackMessage = "Hash mismatch — try again or Esc to skip"
            mathFeedbackIsPositive = false
            mathInputText = ""
        }
    }

    func deployQuantumHack() {
        guard profile.quantumHacks > 0, let problem = currentProblem else { return }
        profile.quantumHacks -= 1
        handleSolvedProblem(problem, duration: 0.5, viaQuantumHack: true)
    }

    func skipCurrentBlock() {
        guard let problem = currentProblem else { return }
        bossTimerTask?.cancel()
        isFirewallBossActive = false
        streakCount = 0
        profile.adaptiveSkillOffset = max(0, profile.adaptiveSkillOffset - 0.4)
        if profile.blocksSinceLastBoss >= 25 {
            profile.blocksSinceLastBoss = 0
        }
        audioManager.playButtonClick()
        mathFeedbackMessage = "Block marked Orphaned (Streak reset to 1.0×)"
        mathFeedbackIsPositive = false
        recordLedgerEntry(problem: problem, duration: Date().timeIntervalSince(problemStartTime), credits: 0, xp: 0, status: .skipped)
        loadNextMathProblem()
        saveContext()
    }

    private func handleSolvedProblem(_ problem: MathProblem, duration: TimeInterval, viaQuantumHack: Bool) {
        let precisionChip = hasEquippedChip(.precisionCoreChip)
        let fastThreshold = precisionChip.active ? (precisionChip.prismatic ? 7.0 : 6.0) : 5.0

        if duration <= fastThreshold || viaQuantumHack {
            streakCount += 1
            profile.adaptiveSkillOffset = min(4.0, profile.adaptiveSkillOffset + 0.25)
        } else {
            streakCount = max(0, streakCount - 1)
        }

        if isFirewallBossActive {
            if bossLayerIndex < 2 {
                bossLayerIndex += 1
                audioManager.playCrystalFracture(layer: bossLayerIndex)
                HapticManager.shared.triggerImportantEvent(.alignment)
                let bossTier = MathTier(rawValue: min(selectedMathTier.rawValue + 1, 5)) ?? selectedMathTier
                currentProblem = mathEngine.generateProblem(
                    tier: bossTier,
                    adaptiveOffset: profile.adaptiveSkillOffset + 1.0,
                    isBossLayer: true,
                    bossLayerIndex: bossLayerIndex
                )
                problemStartTime = Date()
                mathInputText = ""
                fractureProgress = Double(bossLayerIndex) * 0.33
                mathFeedbackMessage = "Layer \(bossLayerIndex)/3 cracked!"
                mathFeedbackIsPositive = true
                startBossCountdown()
                return
            } else {
                // Firewall Boss defeated!
                bossTimerTask?.cancel()
                isFirewallBossActive = false
                profile.blocksSinceLastBoss = 0

                let bossCredits = (problem.estimatedBaseCredits * 4.5 * gpuHashrateMultiplier * streakMultiplier).rounded()
                let bossXP = (problem.estimatedBaseXP * 3.5 * profile.genesisXPMultiplier).rounded()
                profile.credits += bossCredits
                profile.blocksSolvedTotal += 1
                profile.decryptionKeys += 1
                grantXP(bossXP)
                grantRandomChipDrop()
                advanceTileDecryptionProgress(by: 2)
                recordLedgerEntry(problem: problem, duration: duration, credits: bossCredits, xp: bossXP, status: .bossCleared)

                audioManager.playCrystalShatter()
                audioManager.playWinCelebration(tier: .big)
                HapticManager.shared.triggerImportantEvent(.levelChange)
                mathFeedbackMessage = "FIREWALL BOSS DEFEATED! +\(Int(bossCredits)) HC + Chip + Key!"
                mathFeedbackIsPositive = true
                loadNextMathProblem()
                saveContext()
                return
            }
        }

        // Standard block shatter
        let speedBonus = duration <= fastThreshold ? 1.25 : 1.0
        let earnedCredits = (problem.estimatedBaseCredits * gpuHashrateMultiplier * streakMultiplier * speedBonus).rounded()
        var xpMult = profile.genesisXPMultiplier
        if precisionChip.active {
            xpMult *= precisionChip.prismatic ? 1.30 : 1.15
        }
        let earnedXP = (problem.estimatedBaseXP * xpMult).rounded()

        profile.credits += earnedCredits
        profile.blocksSolvedTotal += 1
        profile.blocksSinceLastBoss += 1

        // Charge Heat Meter from Math Mining
        if !boosterManager.isFeverActive {
            profile.heatMeter = min(1.0, profile.heatMeter + 0.09)
        }

        // Calculus Chip synergy: Tier 4 or 5 grants +Wild weight for 3 spins
        if problem.tier == .tier4 || problem.tier == .tier5 {
            if hasEquippedChip(.calculusChip).active {
                profile.calculusBuffSpinsRemaining = 3
            }
        }

        // Two-way synergy: chance to drop Free Spin Ticket or Multiplier Orb
        var rng = SystemRandomNumberGenerator()
        let siphon = hasEquippedChip(.quantumSiphonChip)
        let dropBonus = siphon.active ? (siphon.prismatic ? 16 : 8) : 0
        let roll = Int.random(in: 0..<100, using: &rng)
        if roll < (12 + dropBonus) {
            profile.freeSpinTickets += 1
            pushToast(
                title: "Free Spin Ticket Dropped!",
                subtitle: "Ready for use in Slot Lounge",
                systemImage: "ticket.fill",
                tint: .mint
            )
        } else if roll < (20 + dropBonus * 2) {
            profile.multiplierOrbs += 1
            pushToast(
                title: "Multiplier Orb Dropped!",
                subtitle: "Apply 2× boost to your next spin",
                systemImage: "circle.hexagongrid.fill",
                tint: .purple
            )
        }

        advanceTileDecryptionProgress(by: 1)
        grantXP(earnedXP)
        recordLedgerEntry(problem: problem, duration: duration, credits: earnedCredits, xp: earnedXP, status: .verified)

        audioManager.playCrystalShatter()
        HapticManager.shared.triggerImportantEvent(.generic)

        mathFeedbackMessage = "Block Shattered! +\(Int(earnedCredits)) HC (\(String(format: "%.1f", duration))s)"
        mathFeedbackIsPositive = true

        loadNextMathProblem()
        saveContext()
    }

    private func recordLedgerEntry(
        problem: MathProblem,
        duration: TimeInterval,
        credits: Double,
        xp: Double,
        status: BlockStatus
    ) {
        guard let modelContext else { return }
        let nextIndex = (ledgerRecords.first?.blockIndex ?? 0) + 1
        let record = MinedBlockRecord(
            blockIndex: nextIndex,
            timestamp: Date(),
            balanceSnapshot: profile.credits,
            blockTier: problem.tier.rawValue,
            problemExpression: problem.prompt,
            expectedAnswer: problem.answer,
            solveDuration: duration,
            creditsDelta: credits,
            xpDelta: xp,
            status: status
        )
        modelContext.insert(record)
        refreshLedger()
    }

    private func advanceTileDecryptionProgress(by blocks: Int) {
        guard profile.encryptedTileCount > 0 else {
            profile.blocksTowardNextDecrypt = 0
            return
        }
        profile.blocksTowardNextDecrypt += blocks
        let req = profile.blocksRequiredPerDecrypt
        while profile.blocksTowardNextDecrypt >= req && profile.encryptedTileCount > 0 {
            profile.blocksTowardNextDecrypt -= req
            decryptOneEncryptedTile()
        }
    }

    func decryptTileWithKey() {
        guard profile.decryptionKeys > 0, profile.encryptedTileCount > 0 else { return }
        profile.decryptionKeys -= 1
        decryptOneEncryptedTile()
        audioManager.playCrystalShatter()
        saveContext()
    }

    private func decryptOneEncryptedTile() {
        let total = profile.totalTilesInCurrentStage
        if let nextLocked = (0..<total).first(where: { !profile.decryptedTileIndices.contains($0) }) {
            profile.decryptedTileIndices.append(nextLocked)
            pushToast(
                title: "Grid Tile Decrypted!",
                subtitle: "Slot tile #\(nextLocked + 1) is now online",
                systemImage: "lock.open.fill",
                tint: .cyan
            )
        }
    }

    private func grantXP(_ amount: Double) {
        profile.xp += amount
        while profile.xp >= profile.xpRequiredForNextLevel {
            profile.xp -= profile.xpRequiredForNextLevel
            profile.level += 1
            if profile.level % 10 == 0 {
                profile.blocksSinceLastBoss = 25 // Trigger Firewall Boss on next mine
            }
            pushToast(
                title: "Level Up! Level \(profile.level)",
                subtitle: "Check Math Miner for newly unlocked tiers",
                systemImage: "arrow.up.circle.fill",
                tint: .yellow
            )
        }
    }

    // MARK: - Store, Upgrades & Chip Fusion Lab
    func buyBooster(_ booster: BoosterType) {
        guard profile.credits >= booster.cost else {
            audioManager.playErrorBuzz()
            pushToast(title: "Insufficient Credits", subtitle: "Need \(Int(booster.cost)) HC", systemImage: "exclamationmark.triangle.fill", tint: .orange)
            return
        }
        profile.credits -= booster.cost
        boosterManager.activateBooster(booster)
        audioManager.playWinCelebration(tier: .small)
        HapticManager.shared.triggerImportantEvent(.generic)
        pushToast(title: "Activated \(booster.shortName)", subtitle: booster.description, systemImage: booster.systemImage, tint: booster.tintColor)
        saveContext()
    }

    func buyUpgrade(_ upgrade: UpgradeType) {
        let currentLevel = upgrades[upgrade] ?? 0
        guard currentLevel < upgrade.maxLevel else { return }
        let cost = upgrade.cost(forCurrentLevel: currentLevel).rounded()
        guard profile.credits >= cost else {
            audioManager.playErrorBuzz()
            pushToast(title: "Insufficient Credits", subtitle: "Need \(Int(cost)) HC", systemImage: "exclamationmark.triangle.fill", tint: .orange)
            return
        }

        profile.credits -= cost
        let nextLevel = currentLevel + 1
        upgrades[upgrade] = nextLevel

        if let modelContext {
            let descriptor = FetchDescriptor<OwnedUpgrade>()
            if let row = (try? modelContext.fetch(descriptor))?.first(where: { $0.upgradeID == upgrade.rawValue }) {
                row.level = nextLevel
            }
        }

        if upgrade == .chassisExpansion {
            let oldStage = profile.gridStage
            let newStage = min(4, nextLevel + 1)
            remapDecryptedTilesForUpgrade(fromStage: oldStage, toStage: newStage)
            profile.gridStage = newStage
            normalizeDisplayedGridForStage()
            let spec = MachineStageSpec.spec(for: newStage)
            pushToast(
                title: "Chassis Expanded: \(spec.name)",
                subtitle: "Mine Math Blocks to decrypt the new frosted tiles!",
                systemImage: "square.grid.3x3.topleft.filled",
                tint: .cyan
            )
        } else {
            pushToast(
                title: "\(upgrade.title) Lv.\(nextLevel)",
                subtitle: "Permanent hardware upgrade installed",
                systemImage: upgrade.systemImage,
                tint: .green
            )
        }

        audioManager.playWinCelebration(tier: .medium)
        HapticManager.shared.triggerImportantEvent(.generic)
        saveContext()
    }

    private func remapDecryptedTilesForUpgrade(fromStage: Int, toStage: Int) {
        let oldCols = MachineStageSpec.spec(for: fromStage).columns
        let newCols = MachineStageSpec.spec(for: toStage).columns

        var remapped: Set<Int> = []
        for flat in profile.decryptedTileIndices {
            let r = flat / oldCols
            let c = flat % oldCols
            remapped.insert(r * newCols + c)
        }
        profile.decryptedTileIndices = Array(remapped).sorted()
    }

    func buyMysteryChip() {
        let cost = 220.0
        guard profile.credits >= cost else {
            audioManager.playErrorBuzz()
            pushToast(title: "Insufficient Credits", subtitle: "Need \(Int(cost)) HC", systemImage: "cpu", tint: .orange)
            return
        }
        profile.credits -= cost
        let kind = grantRandomChipDrop()
        audioManager.playWinCelebration(tier: .small)
        HapticManager.shared.triggerImportantEvent(.generic)
        pushToast(title: "Fabricated \(kind.title)", subtitle: "Equip or fuse 3 identical chips into Prismatic", systemImage: kind.systemImage, tint: kind.tintColor)
        saveContext()
    }

    @discardableResult
    private func grantRandomChipDrop() -> ChipKind {
        var rng = SystemRandomNumberGenerator()
        let kind = ChipKind.allCases[Int.random(in: 0..<ChipKind.allCases.count, using: &rng)]
        let chip = ModifierChip(kind: kind, isPrismatic: false, isEquipped: false, equippedSlotIndex: nil)
        modelContext?.insert(chip)
        chips.insert(chip, at: 0)
        return kind
    }

    func toggleEquipChip(_ chip: ModifierChip) {
        if chip.isEquipped {
            chip.isEquipped = false
            chip.equippedSlotIndex = nil
            audioManager.playButtonClick()
            saveContext()
            return
        }

        let usedSlots = Set(equippedChips.compactMap { $0.equippedSlotIndex })
        let capacity = profile.chipDeckCapacity
        guard let freeSlot = (0..<capacity).first(where: { !usedSlots.contains($0) }) else {
            audioManager.playErrorBuzz()
            pushToast(
                title: "Chip Deck Full (\(capacity)/\(capacity))",
                subtitle: "Unequip a chip or expand Chassis for more slots",
                systemImage: "memorychip",
                tint: .orange
            )
            return
        }

        chip.isEquipped = true
        chip.equippedSlotIndex = freeSlot
        audioManager.playButtonClick()
        saveContext()
    }

    func fusableCount(for kind: ChipKind) -> Int {
        chips.filter { $0.kind == kind && !$0.isPrismatic }.count
    }

    func fuseThreeChips(ofKind kind: ChipKind) {
        let candidates = chips.filter { $0.kind == kind && !$0.isPrismatic }
        guard candidates.count >= 3 else { return }

        let toConsume = Array(candidates.prefix(3))
        for chip in toConsume {
            modelContext?.delete(chip)
        }
        let consumedIDs = Set(toConsume.map(\.id))
        chips.removeAll { consumedIDs.contains($0.id) }

        let prismatic = ModifierChip(kind: kind, isPrismatic: true, isEquipped: false, equippedSlotIndex: nil)
        modelContext?.insert(prismatic)
        chips.insert(prismatic, at: 0)

        audioManager.playCrystalShatter()
        audioManager.playWinCelebration(tier: .big)
        HapticManager.shared.triggerImportantEvent(.levelChange)
        pushToast(
            title: "PRISMATIC FUSION!",
            subtitle: "Created Prismatic \(kind.title) with 2× passive effects",
            systemImage: "sparkles",
            tint: .purple
        )
        saveContext()
    }

    // MARK: - Hard Fork (Prestige) & Themes
    func performHardFork() {
        guard profile.canHardFork else { return }
        let earnedCores = profile.projectedGenesisCoresFromFork

        profile.genesisCores += earnedCores
        profile.credits = 300
        profile.level = 1
        profile.xp = 0
        profile.gridStage = 1
        profile.heatMeter = 0
        profile.decryptedTileIndices = [0, 1, 2]
        profile.blocksTowardNextDecrypt = 0
        profile.blocksSinceLastBoss = 0
        profile.adaptiveSkillOffset = 0
        profile.calculusBuffSpinsRemaining = 0

        for type in UpgradeType.allCases {
            upgrades[type] = 0
        }
        if let modelContext {
            let rows = (try? modelContext.fetch(FetchDescriptor<OwnedUpgrade>())) ?? []
            for row in rows { row.level = 0 }
        }

        boosterManager.clearAllTimers()
        currentBet = 10
        selectedMathTier = .tier1
        normalizeDisplayedGridForStage()
        loadNextMathProblem()

        audioManager.playFeverActivate()
        HapticManager.shared.triggerImportantEvent(.levelChange)
        pushToast(
            title: "HARD FORK COMPLETE!",
            subtitle: "+\(earnedCores) Genesis Core(s) forged! Permanent RTP & XP boosted",
            systemImage: "arrow.triangle.branch",
            tint: .yellow
        )
        saveContext()
    }

    func selectOrUnlockTheme(_ theme: GlassThemeID) {
        if profile.unlockedThemesRaw.contains(theme.rawValue) {
            profile.activeThemeID = theme.rawValue
            audioManager.playButtonClick()
            saveContext()
            return
        }

        guard profile.genesisCores >= theme.coreCost else {
            audioManager.playErrorBuzz()
            pushToast(
                title: "Theme Locked",
                subtitle: "Requires \(theme.coreCost) Genesis Core(s) from Hard Fork",
                systemImage: "lock.fill",
                tint: .orange
            )
            return
        }

        profile.genesisCores -= theme.coreCost
        profile.unlockedThemesRaw.append(theme.rawValue)
        profile.activeThemeID = theme.rawValue
        audioManager.playWinCelebration(tier: .medium)
        HapticManager.shared.triggerImportantEvent(.generic)
        pushToast(title: "Theme Unlocked", subtitle: theme.displayName, systemImage: "paintbrush.fill", tint: theme.accentColor)
        saveContext()
    }

    // MARK: - Toasts
    func pushToast(title: String, subtitle: String, systemImage: String, tint: Color) {
        let notice = ToastNotice(title: title, subtitle: subtitle, systemImage: systemImage, tint: tint)
        activeToast = notice
        toastDismissTask?.cancel()
        toastDismissTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(3.2))
            if !Task.isCancelled {
                withAnimation(.easeOut(duration: 0.25)) {
                    self?.activeToast = nil
                }
            }
        }
    }
}
