import Foundation

enum HandHistoryLines {
    static func build(hand: CashHand) -> [String] {
        let heroSeat = hand.heroTablePosition ?? .btn
        let sorted = hand.decodedActions().sorted { $0.order < $1.order }
        let sb = hand.session?.smallBlindCents ?? 0
        let bb = hand.session?.bigBlindCents ?? 0
        let pots = PnLEstimator.runningPotAfterEachAction(sortedActions: sorted, smallBlindCents: sb, bigBlindCents: bb)
        return sorted.enumerated().map { idx, a in
            var line = "[\(idx + 1)] \(a.street.label) · \(ActorTokens.display(actor: a.actor, heroSeat: heroSeat)) · \(a.kind.label)"
            if let c = a.amountCents, c > 0 {
                line += " · \(MoneyFormat.dollars(fromCents: c))"
            }
            if let s = a.actorStackCents, s > 0 {
                line += " · 后手 \(MoneyFormat.dollars(fromCents: s))"
            }
            if idx < pots.count {
                line += " · 底池 \(MoneyFormat.dollars(fromCents: pots[idx]))"
            }
            return line
        }
    }

    static func boardLine(hand: CashHand) -> String {
        let parts = hand.boardCards.compactMap { PlayingCard(storageKey: $0)?.displayText }
        if parts.isEmpty { return "（未记录公牌）" }
        return parts.joined(separator: " ")
    }
}
