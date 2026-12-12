import AppKit
import Foundation

/// Throttled haptic manager that restricts trackpad Taptic Engine feedback
/// exclusively to meaningful moments (purchases, manual reel stops, and wins).
final class HapticManager {
    static let shared = HapticManager()

    private var lastTriggerTime: TimeInterval = 0
    private let cooldown: TimeInterval = 0.08 // 80ms minimum interval between haptics

    private init() {}

    /// Trigger haptics only on critical moments (wins, purchases, manual reel stops).
    /// Routine haptics are suppressed while Auto-Spin is active unless explicitly marked as a major event.
    func triggerImportantEvent(
        _ pattern: NSHapticFeedbackManager.FeedbackPattern = .generic,
        isAutoSpinning: Bool = false,
        bypassAutoSpinSuppression: Bool = false
    ) {
        if isAutoSpinning && !bypassAutoSpinSuppression {
            return
        }

        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastTriggerTime >= cooldown else { return }

        lastTriggerTime = now
        NSHapticFeedbackManager.defaultPerformer.perform(
            pattern,
            performanceTime: .now
        )
    }
}
