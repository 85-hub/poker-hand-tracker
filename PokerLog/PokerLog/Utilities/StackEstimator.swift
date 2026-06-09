import Foundation

/// 根据历史行动中该玩家填写的「后手」与之后的投入，估算当前行动前的后手（美分）。
enum StackEstimator {
    private static let investKinds: Set<PlayerActionKind> = [.call, .bet, .raise, .allIn, .straddle]

    static func matchesActor(_ a: StructuredHandAction, seat: TablePosition, heroSeat: TablePosition) -> Bool {
        if seat == heroSeat { return a.actor == ActorTokens.hero }
        return a.actor == seat.rawValue
    }

    /// 当前这条行动之前，该座位玩家的大致后手（无历史后手则为 0）。
    static func suggestedStackBeforeAction(
        seat: TablePosition,
        heroSeat: TablePosition,
        actions: [StructuredHandAction]
    ) -> Int {
        let sorted = actions.sorted { $0.order < $1.order }
        var anchorIndex: Int?
        var anchorStack = 0
        for (i, a) in sorted.enumerated() {
            guard matchesActor(a, seat: seat, heroSeat: heroSeat) else { continue }
            if let s = a.actorStackCents, s > 0 {
                anchorIndex = i
                anchorStack = s
            }
        }
        guard let startIdx = anchorIndex else { return 0 }
        var spent = 0
        if startIdx + 1 < sorted.count {
            for a in sorted[(startIdx + 1)...] {
                guard matchesActor(a, seat: seat, heroSeat: heroSeat), investKinds.contains(a.kind),
                      let amt = a.amountCents else { continue }
                spent += amt
            }
        }
        return max(0, anchorStack - spent)
    }

    /// 本行动结束后后手（用于写入 `actorStackCents`）：`before - 本行动投入`。
    static func stackAfterAction(
        before: Int,
        kind: PlayerActionKind,
        amountCents: Int?
    ) -> Int? {
        let amt = amountCents ?? 0
        guard before > 0 || amt > 0 else { return nil }
        switch kind {
        case .fold, .check:
            return before > 0 ? before : nil
        case .call, .bet, .raise, .allIn, .straddle, .limp:
            let v = max(0, before - amt)
            return v > 0 ? v : 0
        }
    }
}
