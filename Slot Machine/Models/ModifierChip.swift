import Foundation
import SwiftData

@Model
final class ModifierChip {
    var id: UUID
    var kindRaw: String
    var isPrismatic: Bool
    var isEquipped: Bool
    var equippedSlotIndex: Int?
    var acquiredAt: Date

    init(
        id: UUID = UUID(),
        kind: ChipKind,
        isPrismatic: Bool = false,
        isEquipped: Bool = false,
        equippedSlotIndex: Int? = nil,
        acquiredAt: Date = Date()
    ) {
        self.id = id
        self.kindRaw = kind.rawValue
        self.isPrismatic = isPrismatic
        self.isEquipped = isEquipped
        self.equippedSlotIndex = equippedSlotIndex
        self.acquiredAt = acquiredAt
    }

    var kind: ChipKind {
        ChipKind(rawValue: kindRaw) ?? .calculusChip
    }
}
