import Foundation

/// 根据本街已记录行动与当前座位，约束可选动作（近似规则；复杂边池请用手动补充）。
enum ActionKindAvailability {
    /// UI 展示顺序
    static let displayOrder: [PlayerActionKind] = [
        .fold, .check, .call, .limp, .bet, .raise, .straddle, .allIn
    ]

    private static func sortedOnStreet(street: Street, actions: [StructuredHandAction]) -> [StructuredHandAction] {
        actions.filter { $0.street == street }.sorted { $0.order < $1.order }
    }

    /// 从街尾向前，第一条非弃牌行动。
    static func lastMeaningfulNonFold(onStreet: [StructuredHandAction]) -> StructuredHandAction? {
        for a in onStreet.reversed() where a.kind != .fold {
            return a
        }
        return nil
    }

    /// 本街是否已出现「下注 / 加注 / 带额全下 / 带额 straddle」。
    static func hasCommittedAggression(onStreet: [StructuredHandAction]) -> Bool {
        onStreet.contains { a in
            switch a.kind {
            case .bet, .raise: return true
            case .allIn, .straddle: return (a.amountCents ?? 0) > 0
            default: return false
            }
        }
    }

    /// 当前轮到的人是否允许出现过牌（无人对你下可跟注的注时）。
    static func mayCheck(
        street: Street,
        actions: [StructuredHandAction],
        suggestedSeat: TablePosition?
    ) -> Bool {
        let onStreet = sortedOnStreet(street: street, actions: actions)
        let hasAgg = hasCommittedAggression(onStreet: onStreet)

        // 翻前：面对盲注，第一条行动通常不能过；大盲在未有人加注时永远可以选过牌。
        if street == .preflop {
            if let s = suggestedSeat, s == .bb, !hasAgg {
                return true
            }
            if onStreet.isEmpty {
                return false
            }
        }

        guard let last = lastMeaningfulNonFold(onStreet: onStreet) else {
            return street != .preflop
        }

        switch last.kind {
        case .check:
            return true
        case .call, .limp, .bet, .raise, .straddle, .allIn:
            return false
        case .fold:
            return true
        }
    }

    /// 当前轮到的人可选的动作种类。
    static func allowedKinds(
        street: Street,
        actions: [StructuredHandAction],
        suggestedSeat: TablePosition?
    ) -> [PlayerActionKind] {
        let onStreet = sortedOnStreet(street: street, actions: actions)
        let may = mayCheck(street: street, actions: actions, suggestedSeat: suggestedSeat)
        let hasAgg = hasCommittedAggression(onStreet: onStreet)

        return displayOrder.filter { k in
            switch k {
            case .fold, .allIn:
                return true
            case .check:
                return may
            case .call, .raise:
                return true
            case .bet:
                return may
            case .limp, .straddle:
                return street == .preflop && onStreet.isEmpty
            }
        }
    }

    /// 内联补充：按当前选的座位与街，过滤动作。
    static func allowedKinds(
        street: Street,
        actions: [StructuredHandAction],
        heroSeat: TablePosition,
        useHero: Bool,
        villainSeat: TablePosition
    ) -> [PlayerActionKind] {
        let seat = useHero ? heroSeat : villainSeat
        return allowedKinds(street: street, actions: actions, suggestedSeat: seat)
    }

    /// 当前 `kind` 若不在允许列表中，则选一个更合理的默认（优先过牌/跟注/下注，而非一上来就是弃牌）。
    static func resolvedKind(current: PlayerActionKind, allowed: [PlayerActionKind]) -> PlayerActionKind {
        if allowed.contains(current) { return current }
        let preference: [PlayerActionKind] = [.check, .call, .bet, .raise, .limp, .straddle, .allIn, .fold]
        for c in preference where allowed.contains(c) {
            return c
        }
        return allowed.first ?? .fold
    }
}
