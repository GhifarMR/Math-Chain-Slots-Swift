import Foundation
import Observation

struct ActiveBoosterState: Identifiable, Sendable {
    let category: BoosterType.Category
    var title: String
    var remaining: TimeInterval
    var total: TimeInterval

    var id: String { category.rawValue }

    var progress: Double {
        guard total > 0 else { return 0 }
        return min(1.0, max(0.0, remaining / total))
    }
}

@Observable
final class BoosterTimerManager {
    private(set) var activeBoosters: [BoosterType.Category: ActiveBoosterState] = [:]
    private(set) var feverRemaining: TimeInterval = 0
    let feverTotalDuration: TimeInterval = 45.0
    private(set) var feverMultiplier: Double = 1.0

    private(set) var isPaused: Bool = false

    private var tickerTask: Task<Void, Never>?
    private var autoSpinAccumulator: TimeInterval = 0
    var onAutoSpinTick: (() -> Void)?

    var isAutoSpinActive: Bool {
        (activeBoosters[.autoSpin]?.remaining ?? 0) > 0
    }

    var isOverclock2xActive: Bool {
        (activeBoosters[.overclock2x]?.remaining ?? 0) > 0
    }

    var isSurge3xActive: Bool {
        (activeBoosters[.surge3x]?.remaining ?? 0) > 0
    }

    var isLuckyAlgorithmActive: Bool {
        (activeBoosters[.luckyAlgorithm]?.remaining ?? 0) > 0
    }

    var isFeverActive: Bool {
        feverRemaining > 0
    }

    var feverProgress: Double {
        min(1.0, max(0.0, feverRemaining / feverTotalDuration))
    }

    var sortedActiveBoosters: [ActiveBoosterState] {
        BoosterType.Category.allCases.compactMap { activeBoosters[$0] }
    }

    func startLoop() {
        guard tickerTask == nil else { return }
        tickerTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(100))
                self?.step(dt: 0.1)
            }
        }
    }

    func stopLoop() {
        tickerTask?.cancel()
        tickerTask = nil
    }

    func setSlotPresence(inSlotLounge: Bool, isPiPOpen: Bool) {
        isPaused = !(inSlotLounge || isPiPOpen)
    }

    func activateBooster(_ booster: BoosterType) {
        let cat = booster.category
        if var existing = activeBoosters[cat] {
            existing.remaining += booster.durationSeconds
            existing.total = max(existing.total, existing.remaining)
            existing.title = booster.shortName
            activeBoosters[cat] = existing
        } else {
            activeBoosters[cat] = ActiveBoosterState(
                category: cat,
                title: booster.shortName,
                remaining: booster.durationSeconds,
                total: booster.durationSeconds
            )
        }
    }

    func extendAutoSpin(by seconds: TimeInterval) {
        guard var autoState = activeBoosters[.autoSpin] else { return }
        autoState.remaining += seconds
        autoState.total = max(autoState.total, autoState.remaining)
        activeBoosters[.autoSpin] = autoState
    }

    func activateFever(multiplier: Double) {
        feverMultiplier = multiplier
        feverRemaining = feverTotalDuration
    }

    func clearAllTimers() {
        activeBoosters.removeAll()
        feverRemaining = 0
        feverMultiplier = 1.0
        autoSpinAccumulator = 0
    }

    private func step(dt: TimeInterval) {
        guard !isPaused else { return }

        if feverRemaining > 0 {
            feverRemaining = max(0, feverRemaining - dt)
            if feverRemaining == 0 {
                feverMultiplier = 1.0
            }
        }

        var expired: [BoosterType.Category] = []
        for (cat, var state) in activeBoosters {
            state.remaining = max(0, state.remaining - dt)
            if state.remaining == 0 {
                expired.append(cat)
            } else {
                activeBoosters[cat] = state
            }
        }
        for cat in expired {
            activeBoosters.removeValue(forKey: cat)
        }

        if isAutoSpinActive {
            autoSpinAccumulator += dt
            if autoSpinAccumulator >= 2.2 {
                autoSpinAccumulator = 0
                onAutoSpinTick?()
            }
        } else {
            autoSpinAccumulator = 0
        }
    }
}
