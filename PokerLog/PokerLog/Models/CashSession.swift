import Foundation
import SwiftData

@Model
final class CashSession {
    var id: UUID
    var date: Date
    var location: String
    var smallBlindCents: Int
    var bigBlindCents: Int
    var buyInCents: Int
    /// `nil` 表示尚未填写离桌金额
    var cashOutCents: Int?
    var tableSize: Int
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \CashHand.session)
    var hands: [CashHand]

    init(
        date: Date = .now,
        location: String,
        smallBlindCents: Int,
        bigBlindCents: Int,
        buyInCents: Int,
        tableSize: Int,
        cashOutCents: Int? = nil
    ) {
        self.id = UUID()
        self.date = date
        self.location = location
        self.smallBlindCents = smallBlindCents
        self.bigBlindCents = bigBlindCents
        self.buyInCents = buyInCents
        self.cashOutCents = cashOutCents
        self.tableSize = tableSize
        self.createdAt = .now
        self.hands = []
    }

    var handCount: Int { hands.count }

    var sortedHands: [CashHand] {
        hands.sorted { $0.recordedAt > $1.recordedAt }
    }

    var stakesKey: String {
        "\(smallBlindCents)_\(bigBlindCents)"
    }

    var stakesLabel: String {
        "\(MoneyFormat.dollarsNoSymbol(fromCents: smallBlindCents))/\(MoneyFormat.dollarsNoSymbol(fromCents: bigBlindCents))"
    }

    /// 会话级盈亏：离桌 − 买入（未填离桌则无法计算）
    var sessionProfitCents: Int? {
        guard let out = cashOutCents else { return nil }
        return out - buyInCents
    }

    var formattedDate: String {
        date.formatted(date: .abbreviated, time: .omitted)
    }
}
