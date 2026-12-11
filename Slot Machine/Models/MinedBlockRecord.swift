import Foundation
import SwiftData

@Model
final class MinedBlockRecord {
    var id: UUID
    var blockIndex: Int
    var timestamp: Date
    var balanceSnapshot: Double
    var blockTier: Int
    var problemExpression: String
    var expectedAnswer: Int
    var solveDuration: TimeInterval
    var creditsDelta: Double
    var xpDelta: Double
    var statusRaw: String

    init(
        id: UUID = UUID(),
        blockIndex: Int,
        timestamp: Date = Date(),
        balanceSnapshot: Double,
        blockTier: Int,
        problemExpression: String,
        expectedAnswer: Int,
        solveDuration: TimeInterval,
        creditsDelta: Double,
        xpDelta: Double,
        status: BlockStatus
    ) {
        self.id = id
        self.blockIndex = blockIndex
        self.timestamp = timestamp
        self.balanceSnapshot = balanceSnapshot
        self.blockTier = blockTier
        self.problemExpression = problemExpression
        self.expectedAnswer = expectedAnswer
        self.solveDuration = solveDuration
        self.creditsDelta = creditsDelta
        self.xpDelta = xpDelta
        self.statusRaw = status.rawValue
    }

    var status: BlockStatus {
        BlockStatus(rawValue: statusRaw) ?? .verified
    }

    var tier: MathTier {
        MathTier(rawValue: blockTier) ?? .tier1
    }
}
