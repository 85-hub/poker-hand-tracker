import Foundation

/// 根据结构化行动粗略估算 Hero 本手盈亏（美分）。会默认把 Session 的 **小盲+大盲** 算入底池，并把 Hero 在 **SB/BB 座位** 的盲注算入其投入；多路底池仅为近似，用户可再手动微调。
enum PnLEstimator {
    /// 带额且视为已投入底池的行动类型（盈亏估算与「本条后底池」累计一致）。
    static let chipsToPotKinds: Set<PlayerActionKind> = [.call, .bet, .raise, .allIn, .straddle, .limp]

    /// 与 `sortedActions` 等长：第 `i` 条为执行完 `sortedActions[i]` **之后** 的底池（含起手盲注；仅统计 `chipsToPotKinds` 且 `amountCents > 0`）。
    static func runningPotAfterEachAction(
        sortedActions: [StructuredHandAction],
        smallBlindCents: Int,
        bigBlindCents: Int
    ) -> [Int] {
        var pot = max(0, smallBlindCents) + max(0, bigBlindCents)
        return sortedActions.map { a in
            if let c = a.amountCents, c > 0, chipsToPotKinds.contains(a.kind) {
                pot += c
            }
            return pot
        }
    }

    static func estimateHeroProfitCents(
        outcome: HandOutcome,
        actions: [StructuredHandAction],
        smallBlindCents: Int,
        bigBlindCents: Int,
        heroSeat: TablePosition
    ) -> Int {
        let hero = ActorTokens.hero
        let heroInvestFromActions = actions
            .filter { $0.actor == hero && chipsToPotKinds.contains($0.kind) }
            .compactMap(\.amountCents)
            .reduce(0, +)

        var impliedBlinds = 0
        if heroSeat == .sb { impliedBlinds += smallBlindCents }
        if heroSeat == .bb { impliedBlinds += bigBlindCents }
        let heroInv = heroInvestFromActions + impliedBlinds

        let actionInvestTotal = actions
            .filter { chipsToPotKinds.contains($0.kind) }
            .compactMap(\.amountCents)
            .reduce(0, +)
        let blindPot = max(0, smallBlindCents) + max(0, bigBlindCents)
        let totalContributed = actionInvestTotal + blindPot

        switch outcome {
        case .split:
            return 0
        case .lose:
            return -heroInv
        case .win:
            let fromPot = totalContributed - heroInv
            if fromPot > 0 { return fromPot }
            if heroInv > 0 { return heroInv }
            return 0
        }
    }
}
