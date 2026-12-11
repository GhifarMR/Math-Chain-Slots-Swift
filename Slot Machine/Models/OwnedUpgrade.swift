import Foundation
import SwiftData

@Model
final class OwnedUpgrade {
    var upgradeID: String
    var level: Int

    init(upgradeID: String, level: Int = 0) {
        self.upgradeID = upgradeID
        self.level = level
    }

    var upgradeType: UpgradeType? {
        UpgradeType(rawValue: upgradeID)
    }
}
