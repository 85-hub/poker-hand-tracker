import SwiftUI

// MARK: - 翻后

/// 翻后：根据前面街道的弃牌与「翻前只记部分人」推断池内人数；顺时针下一位；后手可自动估算。
struct SmartStreetActionComposer: View {
    let street: Street
    let heroSeat: TablePosition
    let tableSize: Int
    @Binding var actions: [StructuredHandAction]

    private var bettingRoundDone: Bool {
        HandContextEngine.isBettingRoundComplete(
            street: street,
            actions: actions,
            heroSeat: heroSeat,
            tableSize: tableSize
        )
    }

    @State private var kind: PlayerActionKind = .check
    @State private var amountCents = 0
    @State private var manualStack = false
    @State private var stackField = 0
    @State private var seatOverride: TablePosition?

    private var poolNow: Set<TablePosition> {
        let start = HandContextEngine.aliveAtStartOfStreet(
            street: street,
            actions: actions,
            heroSeat: heroSeat,
            tableSize: tableSize
        )
        return HandContextEngine.remainingAfterStreetActions(
            street: street,
            actions: actions,
            heroSeat: heroSeat,
            start: start
        )
    }

    private var suggestedSeat: TablePosition? {
        HandContextEngine.suggestedNextSeat(
            street: street,
            actions: actions,
            heroSeat: heroSeat,
            seatOverride: seatOverride,
            tableSize: tableSize
        )
    }

    private var allowedKindsForCurrentTurn: [PlayerActionKind] {
        guard let seat = suggestedSeat else { return Array(PlayerActionKind.allCases) }
        return ActionKindAvailability.allowedKinds(street: street, actions: actions, suggestedSeat: seat)
    }

    private var beforeStack: Int {
        guard let s = suggestedSeat else { return 0 }
        return StackEstimator.suggestedStackBeforeAction(seat: s, heroSeat: heroSeat, actions: actions)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("智能记行动（\(street.label)）")
                .font(.subheadline.weight(.semibold))

            Text("仍在池中：\(HandContextEngine.aliveNames(street: street, actions: actions, heroSeat: heroSeat, tableSize: tableSize))")
                .font(.caption)
                .foregroundStyle(.secondary)

            Text("顺序按 SB→BB→…→BTN（随人数含 UTG+1 等）；若翻前只记了部分人的行动，这里会按交集推断人数。复杂局面请用「指定下一位」。")
                .font(.caption2)
                .foregroundStyle(.tertiary)

            if poolNow.count <= 1 {
                Text("对手均已弃牌。若未开启「手动微调本手盈亏」，结果已自动设为 Hero 赢池。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if bettingRoundDone {
                Text("本街下注轮已结束（过齐或跟齐）。请选下一街公牌（若有）并在下一街继续记行动。")
                    .font(.caption)
                    .foregroundStyle(.green)
            } else if let seat = suggestedSeat {
                Text("当前轮到：\(seat == heroSeat ? "Hero（\(heroSeat.rawValue)）" : "\(seat.rawValue)（\(seat.label)）")")
                    .font(.headline)

                Menu {
                    ForEach(HandContextEngine.postflopRingOrdered(tableSize: tableSize).filter { poolNow.contains($0) }) { p in
                        Button {
                            seatOverride = p
                        } label: {
                            Text(p == heroSeat ? "Hero（\(p.rawValue)）" : "\(p.rawValue) \(p.label)")
                        }
                    }
                    if seatOverride != nil {
                        Button("恢复自动推断", role: .destructive) {
                            seatOverride = nil
                        }
                    }
                } label: {
                    Label(seatOverride == nil ? "指定下一位（可选）" : "已指定：\(seatOverride!.rawValue)", systemImage: "person.line.dotted.person.fill")
                }
                .font(.caption)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 80), spacing: 6)], spacing: 6) {
                    ForEach(allowedKindsForCurrentTurn) { k in
                        SelectableChip(title: k.label, isSelected: kind == k) {
                            kind = k
                        }
                    }
                }

                Text("可选动作已按本街上家过滤（例如有人下注后不能过牌）；特殊情况请用手动补充。")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)

                if kind.typicallyHasAmount {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(MoneyFormat.dollars(fromCents: amountCents))
                            .font(.title3.monospaced())
                        HStack(spacing: 6) {
                            ForEach([500, 1_000, 1_500, 2_500, 5_000, 10_000], id: \.self) { add in
                                Button(MoneyFormat.dollars(fromCents: add)) {
                                    amountCents = add
                                }
                                .buttonStyle(.bordered)
                                .font(.caption2)
                            }
                        }
                        Stepper("以 $1 微调", value: $amountCents, in: 0...500_000, step: 100)
                    }
                }

                Toggle("手动填写后手（本行动后）", isOn: $manualStack)
                    .font(.caption)

                if manualStack {
                    Text(MoneyFormat.dollars(fromCents: stackField))
                        .font(.subheadline.monospaced())
                    Stepper("后手以 $10 微调", value: $stackField, in: 0...2_000_000, step: 1_000)
                    HStack(spacing: 6) {
                        ForEach([10_000, 25_000, 50_000, 100_000], id: \.self) { add in
                            Button(MoneyFormat.dollars(fromCents: add)) {
                                stackField = add
                            }
                            .buttonStyle(.bordered)
                            .font(.caption2)
                        }
                    }
                } else {
                    Text("估算后手（行动前）：\(MoneyFormat.dollars(fromCents: beforeStack))")
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                    if let after = StackEstimator.stackAfterAction(
                        before: beforeStack,
                        kind: kind,
                        amountCents: kind.typicallyHasAmount && amountCents > 0 ? amountCents : nil
                    ), after >= 0 {
                        Text("写入本行动后约：\(MoneyFormat.dollars(fromCents: after))")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }

                Button {
                    commit(seat: seat)
                } label: {
                    Label("记录本条并推断下一位", systemImage: "arrow.down.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            } else {
                Text("无法推断下一位（请检查前序街道的弃牌是否已记录）。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .background(Color.secondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .onChange(of: actions.count) { _, _ in
            clampKindToAllowedStreet()
            refreshStackFieldFromEstimate()
        }
        .onChange(of: suggestedSeat?.rawValue) { _, _ in
            clampKindToAllowedStreet()
            refreshStackFieldFromEstimate()
        }
        .onChange(of: seatOverride?.rawValue) { _, _ in
            clampKindToAllowedStreet()
            refreshStackFieldFromEstimate()
        }
        .onAppear {
            clampKindToAllowedStreet()
            refreshStackFieldFromEstimate()
        }
    }

    private func refreshStackFieldFromEstimate() {
        guard let s = suggestedSeat else { return }
        if !manualStack {
            stackField = StackEstimator.suggestedStackBeforeAction(seat: s, heroSeat: heroSeat, actions: actions)
        }
    }

    private func clampKindToAllowedStreet() {
        kind = ActionKindAvailability.resolvedKind(current: kind, allowed: allowedKindsForCurrentTurn)
    }

    private func commit(seat: TablePosition) {
        let useHero = seat == heroSeat
        let actor = useHero ? ActorTokens.hero : seat.rawValue
        let next = (actions.map(\.order).max() ?? -1) + 1
        let amt: Int? = kind.typicallyHasAmount && amountCents > 0 ? amountCents : nil
        let before = StackEstimator.suggestedStackBeforeAction(seat: seat, heroSeat: heroSeat, actions: actions)

        let storedStack: Int?
        if manualStack {
            storedStack = stackField > 0 ? stackField : nil
        } else {
            storedStack = StackEstimator.stackAfterAction(before: before, kind: kind, amountCents: amt)
        }

        let row = StructuredHandAction(
            order: next,
            street: street,
            actor: actor,
            kind: kind,
            amountCents: amt,
            actorStackCents: storedStack
        )
        actions.append(row)
        amountCents = 0
        seatOverride = nil
        kind = .check
    }
}

// MARK: - 翻前

/// 翻前：按本 Session 人数顺序依次提示座位；已弃牌座位不再出现；可「指定下一位」或手动后手。
struct SmartPreflopComposer: View {
    let tableSize: Int
    let heroSeat: TablePosition
    @Binding var actions: [StructuredHandAction]

    private var bettingRoundDone: Bool {
        HandContextEngine.isBettingRoundComplete(
            street: .preflop,
            actions: actions,
            heroSeat: heroSeat,
            tableSize: tableSize
        )
    }

    @State private var kind: PlayerActionKind = .check
    @State private var amountCents = 0
    @State private var manualStack = false
    @State private var stackField = 0
    @State private var seatOverride: TablePosition?

    private var poolNow: Set<TablePosition> {
        let start = HandContextEngine.aliveAtStartOfStreet(
            street: .preflop,
            actions: actions,
            heroSeat: heroSeat,
            tableSize: tableSize
        )
        return HandContextEngine.remainingAfterStreetActions(
            street: .preflop,
            actions: actions,
            heroSeat: heroSeat,
            start: start
        )
    }

    private var suggestedSeat: TablePosition? {
        HandContextEngine.suggestedNextSeat(
            street: .preflop,
            actions: actions,
            heroSeat: heroSeat,
            seatOverride: seatOverride,
            tableSize: tableSize
        )
    }

    private var allowedKindsForCurrentTurn: [PlayerActionKind] {
        guard let seat = suggestedSeat else { return Array(PlayerActionKind.allCases) }
        return ActionKindAvailability.allowedKinds(street: .preflop, actions: actions, suggestedSeat: seat)
    }

    private var beforeStack: Int {
        guard let s = suggestedSeat else { return 0 }
        return StackEstimator.suggestedStackBeforeAction(seat: s, heroSeat: heroSeat, actions: actions)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("智能记翻前（\(tableSize) 人桌）")
                .font(.subheadline.weight(.semibold))

            Text("仍在池中：\(HandContextEngine.aliveNames(street: .preflop, actions: actions, heroSeat: heroSeat, tableSize: tableSize))")
                .font(.caption)
                .foregroundStyle(.secondary)

            Text("顺序：\(HandContextEngine.orderedSeatsForTableSize(tableSize).map(\.rawValue).joined(separator: " → "))；弃牌后不再轮到该座位。")
                .font(.caption2)
                .foregroundStyle(.tertiary)

            if poolNow.count <= 1 {
                Text("池中仅剩一人，翻前无需再记行动；若未开「手动微调本手盈亏」，结果已自动更新。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if bettingRoundDone {
                Text("翻前下注轮已结束。请选三张翻牌并记翻牌圈。")
                    .font(.caption)
                    .foregroundStyle(.green)
            } else if let seat = suggestedSeat {
                Text("当前轮到：\(seat == heroSeat ? "Hero（\(heroSeat.rawValue)）" : "\(seat.rawValue)（\(seat.label)）")")
                    .font(.headline)

                Menu {
                    ForEach(HandContextEngine.orderedSeatsForTableSize(tableSize).filter { poolNow.contains($0) }) { p in
                        Button {
                            seatOverride = p
                        } label: {
                            Text(p == heroSeat ? "Hero（\(p.rawValue)）" : "\(p.rawValue) \(p.label)")
                        }
                    }
                    if seatOverride != nil {
                        Button("恢复自动顺序", role: .destructive) {
                            seatOverride = nil
                        }
                    }
                } label: {
                    Label(seatOverride == nil ? "指定下一位（可选）" : "已指定：\(seatOverride!.rawValue)", systemImage: "person.line.dotted.person.fill")
                }
                .font(.caption)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 80), spacing: 6)], spacing: 6) {
                    ForEach(allowedKindsForCurrentTurn) { k in
                        SelectableChip(title: k.label, isSelected: kind == k) {
                            kind = k
                        }
                    }
                }

                Text("可选动作已按本街上家过滤（例如有人加注后不能过牌）；特殊情况请用手动补充。")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)

                if kind.typicallyHasAmount {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(MoneyFormat.dollars(fromCents: amountCents))
                            .font(.title3.monospaced())
                        HStack(spacing: 6) {
                            ForEach([500, 1_000, 1_500, 2_500, 5_000, 10_000], id: \.self) { add in
                                Button(MoneyFormat.dollars(fromCents: add)) {
                                    amountCents = add
                                }
                                .buttonStyle(.bordered)
                                .font(.caption2)
                            }
                        }
                        Stepper("以 $1 微调", value: $amountCents, in: 0...500_000, step: 100)
                    }
                }

                Toggle("手动填写后手（本行动后）", isOn: $manualStack)
                    .font(.caption)

                if manualStack {
                    Text(MoneyFormat.dollars(fromCents: stackField))
                        .font(.subheadline.monospaced())
                    Stepper("后手以 $10 微调", value: $stackField, in: 0...2_000_000, step: 1_000)
                    HStack(spacing: 6) {
                        ForEach([10_000, 25_000, 50_000, 100_000], id: \.self) { add in
                            Button(MoneyFormat.dollars(fromCents: add)) {
                                stackField = add
                            }
                            .buttonStyle(.bordered)
                            .font(.caption2)
                        }
                    }
                } else {
                    Text("估算后手（行动前）：\(MoneyFormat.dollars(fromCents: beforeStack))")
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                    if let after = StackEstimator.stackAfterAction(
                        before: beforeStack,
                        kind: kind,
                        amountCents: kind.typicallyHasAmount && amountCents > 0 ? amountCents : nil
                    ), after >= 0 {
                        Text("写入本行动后约：\(MoneyFormat.dollars(fromCents: after))")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }

                Button {
                    commit(seat: seat)
                } label: {
                    Label("记录本条并下一位", systemImage: "arrow.down.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            } else {
                Text("翻前已轮完或无法推断（若需补记请用下方「手动补充」）。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .background(Color.secondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .onChange(of: actions.count) { _, _ in
            clampKindToAllowedPreflop()
            refreshStackFieldFromEstimatePreflop()
        }
        .onChange(of: suggestedSeat?.rawValue) { _, _ in
            clampKindToAllowedPreflop()
            refreshStackFieldFromEstimatePreflop()
        }
        .onChange(of: seatOverride?.rawValue) { _, _ in
            clampKindToAllowedPreflop()
            refreshStackFieldFromEstimatePreflop()
        }
        .onAppear {
            clampKindToAllowedPreflop()
            refreshStackFieldFromEstimatePreflop()
        }
    }

    private func refreshStackFieldFromEstimatePreflop() {
        guard let s = suggestedSeat else { return }
        if !manualStack {
            stackField = StackEstimator.suggestedStackBeforeAction(seat: s, heroSeat: heroSeat, actions: actions)
        }
    }

    private func clampKindToAllowedPreflop() {
        kind = ActionKindAvailability.resolvedKind(current: kind, allowed: allowedKindsForCurrentTurn)
    }

    private func commit(seat: TablePosition) {
        let useHero = seat == heroSeat
        let actor = useHero ? ActorTokens.hero : seat.rawValue
        let next = (actions.map(\.order).max() ?? -1) + 1
        let amt: Int? = kind.typicallyHasAmount && amountCents > 0 ? amountCents : nil
        let before = StackEstimator.suggestedStackBeforeAction(seat: seat, heroSeat: heroSeat, actions: actions)

        let storedStack: Int?
        if manualStack {
            storedStack = stackField > 0 ? stackField : nil
        } else {
            storedStack = StackEstimator.stackAfterAction(before: before, kind: kind, amountCents: amt)
        }

        let row = StructuredHandAction(
            order: next,
            street: .preflop,
            actor: actor,
            kind: kind,
            amountCents: amt,
            actorStackCents: storedStack
        )
        actions.append(row)
        amountCents = 0
        seatOverride = nil
        kind = .check
    }
}
