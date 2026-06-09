import Foundation

/// 根据 Session 人数、翻前出现过的座位、弃牌等推断池内玩家与行动顺序。
enum HandContextEngine {
    /// 翻前说话顺序：UTG → UTG+1 → UTG+2 → MP → … → BB（满环 9 人；人数不足时从早位裁座）。
    static let preflopRing: [TablePosition] = [.utg, .utg1, .utg2, .mp, .hj, .co, .btn, .sb, .bb]

    /// 翻后首动顺序：SB → BB → UTG → … → BTN（满环；按本桌实际座位过滤）。
    static let postflopRingTemplate: [TablePosition] = [.sb, .bb, .utg, .utg1, .utg2, .mp, .hj, .co, .btn]

    static func streetIndex(_ s: Street) -> Int {
        switch s {
        case .preflop: return 0
        case .flop: return 1
        case .turn: return 2
        case .river: return 3
        }
    }

    static func position(fromActor actor: String, heroSeat: TablePosition) -> TablePosition? {
        if actor == ActorTokens.hero { return heroSeat }
        return TablePosition(rawValue: actor)
    }

    /// 本桌翻后按顺时针的座位环（只含当桌存在的座位）。
    static func postflopRingOrdered(tableSize: Int) -> [TablePosition] {
        let seats = Set(orderedSeatsForTableSize(tableSize))
        return postflopRingTemplate.filter { seats.contains($0) }
    }

    /// 本 Session 假定在桌的座位顺序（翻前按此依次提示）。满桌 9 人；人少时优先裁掉 UTG+2、UTG+1、MP… 以保留常见 6-max（UTG、HJ、CO、BTN、盲注）。
    static func orderedSeatsForTableSize(_ tableSize: Int) -> [TablePosition] {
        let target = min(max(tableSize, 2), preflopRing.count)
        var ring = Array(preflopRing)
        let shrinkOrder: [TablePosition] = [.utg2, .utg1, .mp, .utg, .hj, .co]
        while ring.count > target {
            if let v = shrinkOrder.first(where: { ring.contains($0) }) {
                ring.removeAll { $0 == v }
            } else if !ring.isEmpty {
                ring.removeFirst()
            } else {
                break
            }
        }
        return ring
    }

    /// 翻前行动里出现过的座位（含 Hero）。
    static func seatsTouchedOnPreflop(actions: [StructuredHandAction], heroSeat: TablePosition) -> Set<TablePosition> {
        var s = Set<TablePosition>()
        for a in actions where a.street == .preflop {
            if let p = position(fromActor: a.actor, heroSeat: heroSeat) {
                s.insert(p)
            }
        }
        return s
    }

    /// 翻前结束后仍在池内、且用于推断翻牌圈人数的集合。
    static func aliveAfterPreflop(sortedActions: [StructuredHandAction], heroSeat: TablePosition, tableSize: Int) -> Set<TablePosition> {
        var base = Set(orderedSeatsForTableSize(tableSize))
        for a in sortedActions where a.street == .preflop {
            if a.kind == .fold, let p = position(fromActor: a.actor, heroSeat: heroSeat) {
                base.remove(p)
            }
        }
        let touched = seatsTouchedOnPreflop(actions: sortedActions, heroSeat: heroSeat)
        if touched.count >= 2 {
            return base.intersection(touched)
        }
        return base
    }

    /// 进入 `street` 这一街**之前**（尚未记本街行动）的池内座位。
    static func remainingBefore(
        street: Street,
        actions: [StructuredHandAction],
        heroSeat: TablePosition,
        tableSize: Int
    ) -> Set<TablePosition> {
        let sorted = actions.sorted { $0.order < $1.order }
        let threshold = streetIndex(street)

        if street == .flop {
            return aliveAfterPreflop(sortedActions: sorted, heroSeat: heroSeat, tableSize: tableSize)
        }

        var alive = aliveAfterPreflop(sortedActions: sorted, heroSeat: heroSeat, tableSize: tableSize)
        for a in sorted {
            if streetIndex(a.street) >= threshold { break }
            if a.street == .preflop { continue }
            if a.kind == .fold, let p = position(fromActor: a.actor, heroSeat: heroSeat) {
                alive.remove(p)
            }
        }
        return alive
    }

    /// 本街**第一条**行动发出前，池中仍活跃的座位（推断「下一位」与下注轮是否结束）。
    static func aliveAtStartOfStreet(
        street: Street,
        actions: [StructuredHandAction],
        heroSeat: TablePosition,
        tableSize: Int
    ) -> Set<TablePosition> {
        let sorted = actions.sorted { $0.order < $1.order }
        guard let firstOrder = sorted.first(where: { $0.street == street })?.order else {
            if street == .preflop {
                var s = Set(orderedSeatsForTableSize(tableSize))
                let touched = seatsTouchedOnPreflop(actions: sorted, heroSeat: heroSeat)
                if touched.count >= 2 { s = s.intersection(touched) }
                return s
            }
            return remainingBefore(street: street, actions: actions, heroSeat: heroSeat, tableSize: tableSize)
        }

        let prior = sorted.filter { $0.order < firstOrder }
        if street == .preflop {
            var s = Set(orderedSeatsForTableSize(tableSize))
            let touched = seatsTouchedOnPreflop(actions: prior, heroSeat: heroSeat)
            if touched.count >= 2 { s = s.intersection(touched) }
            for a in prior where a.street == .preflop && a.kind == .fold {
                if let p = position(fromActor: a.actor, heroSeat: heroSeat) { s.remove(p) }
            }
            return s
        }
        return remainingBefore(street: street, actions: prior, heroSeat: heroSeat, tableSize: tableSize)
    }

    /// 本街行动序列结束后仍存活（再减去本街上的弃牌）。
    static func remainingAfterStreetActions(
        street: Street,
        actions: [StructuredHandAction],
        heroSeat: TablePosition,
        start: Set<TablePosition>
    ) -> Set<TablePosition> {
        var r = start
        let onStreet = actions.filter { $0.street == street }.sorted { $0.order < $1.order }
        for a in onStreet {
            if a.kind == .fold, let p = position(fromActor: a.actor, heroSeat: heroSeat) {
                r.remove(p)
            }
        }
        return r
    }

    /// 全手结束后仍在池内的座位（含翻前「只记部分人」交集规则 + 各街弃牌）。
    static func aliveAfterHandActions(sortedActions: [StructuredHandAction], heroSeat: TablePosition, tableSize: Int) -> Set<TablePosition> {
        var alive = aliveAfterPreflop(sortedActions: sortedActions, heroSeat: heroSeat, tableSize: tableSize)
        for a in sortedActions where a.street != .preflop {
            if a.kind == .fold, let p = position(fromActor: a.actor, heroSeat: heroSeat) {
                alive.remove(p)
            }
        }
        return alive
    }

    /// 本街下注轮是否已结束（无人再需行动）：含「全体过牌」、加注后大家跟完/弃完等。
    static func isBettingRoundComplete(
        street: Street,
        actions: [StructuredHandAction],
        heroSeat: TablePosition,
        tableSize: Int
    ) -> Bool {
        let start = aliveAtStartOfStreet(street: street, actions: actions, heroSeat: heroSeat, tableSize: tableSize)
        if start.count <= 1 { return true }

        let onStreet = actions.filter { $0.street == street }.sorted { $0.order < $1.order }
        if onStreet.isEmpty { return false }

        var alive = start
        var pending = start

        for a in onStreet {
            guard let p = position(fromActor: a.actor, heroSeat: heroSeat), alive.contains(p) else { continue }

            switch a.kind {
            case .fold:
                alive.remove(p)
                pending.remove(p)
            case .check:
                pending.remove(p)
            case .call, .limp:
                pending.remove(p)
            case .bet, .raise, .straddle:
                pending.remove(p)
                let chips = a.amountCents ?? 0
                if chips > 0 || a.kind == .bet || a.kind == .raise {
                    pending = alive.subtracting([p])
                }
            case .allIn:
                pending.remove(p)
                if (a.amountCents ?? 0) > 0 {
                    pending = alive.subtracting([p])
                }
            }
        }

        return pending.isEmpty
    }

    /// 翻后：在当桌翻后环中第一个仍在池内的座位。
    static func firstToActPostflop(remaining: Set<TablePosition>, tableSize: Int) -> TablePosition? {
        postflopRingOrdered(tableSize: tableSize).first { remaining.contains($0) }
    }

    /// 翻前：在当桌顺序中第一个仍在池内的座位。
    static func firstToActPreflop(remaining: Set<TablePosition>, tableSize: Int) -> TablePosition? {
        orderedSeatsForTableSize(tableSize).first { remaining.contains($0) }
    }

    /// 在 `ring` 顺序上从 `last` 找下一个仍在 `remaining` 的座位（环状）。
    static func nextInRing(from last: TablePosition, remaining: Set<TablePosition>, ring: [TablePosition]) -> TablePosition? {
        guard !remaining.isEmpty else { return nil }
        guard let idx = ring.firstIndex(of: last) else {
            return ring.first { remaining.contains($0) }
        }
        for o in 1...ring.count {
            let p = ring[(idx + o) % ring.count]
            if remaining.contains(p) { return p }
        }
        return nil
    }

    /// 当前街建议下一位；翻前用当桌顺序环，翻后用当桌翻后环。若本街下注轮已结束或只剩一人，返回 `nil`。
    static func suggestedNextSeat(
        street: Street,
        actions: [StructuredHandAction],
        heroSeat: TablePosition,
        seatOverride: TablePosition?,
        tableSize: Int
    ) -> TablePosition? {
        let sorted = actions.sorted { $0.order < $1.order }
        if sorted.contains(where: { $0.actor == ActorTokens.hero && $0.kind == .fold }) {
            return nil
        }
        let start = aliveAtStartOfStreet(street: street, actions: actions, heroSeat: heroSeat, tableSize: tableSize)

        let now = remainingAfterStreetActions(street: street, actions: actions, heroSeat: heroSeat, start: start)
        guard now.count > 1 else { return nil }

        if isBettingRoundComplete(street: street, actions: actions, heroSeat: heroSeat, tableSize: tableSize) {
            return nil
        }

        if let o = seatOverride, now.contains(o) { return o }

        let onStreet = actions.filter { $0.street == street }.sorted { $0.order < $1.order }
        let ring = street == .preflop ? orderedSeatsForTableSize(tableSize) : postflopRingOrdered(tableSize: tableSize)

        if onStreet.isEmpty {
            return street == .preflop
                ? firstToActPreflop(remaining: now, tableSize: tableSize)
                : firstToActPostflop(remaining: now, tableSize: tableSize)
        }
        guard let lastA = onStreet.last,
              let lastP = position(fromActor: lastA.actor, heroSeat: heroSeat) else {
            return street == .preflop
                ? firstToActPreflop(remaining: now, tableSize: tableSize)
                : firstToActPostflop(remaining: now, tableSize: tableSize)
        }
        return nextInRing(from: lastP, remaining: now, ring: ring)
    }

    /// 用于 UI：进入该街前的池内名单（按该街所用顺序排列）。
    static func aliveNames(
        street: Street,
        actions: [StructuredHandAction],
        heroSeat: TablePosition,
        tableSize: Int
    ) -> String {
        let set = aliveAtStartOfStreet(street: street, actions: actions, heroSeat: heroSeat, tableSize: tableSize)
        let ring = street == .preflop ? orderedSeatsForTableSize(tableSize) : postflopRingOrdered(tableSize: tableSize)
        let parts = ring.filter { set.contains($0) }.map { p in
            p == heroSeat ? "Hero" : p.rawValue
        }
        return parts.isEmpty ? "—" : parts.joined(separator: "、")
    }
}
