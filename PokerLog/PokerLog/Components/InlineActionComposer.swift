import SwiftUI

/// 固定在某一街的「内联」行动输入：填完点「加入本条」即可，无需先打开其它按钮或 Sheet。
struct InlineActionComposer: View {
    let fixedStreet: Street
    let heroSeat: TablePosition
    let tableSize: Int
    @Binding var actions: [StructuredHandAction]

    @State private var useHero = false
    @State private var villainSeat: TablePosition = .utg
    @State private var kind: PlayerActionKind = .raise
    @State private var amountCents = 0
    @State private var actorStackCents = 0

    private var allowedKinds: [PlayerActionKind] {
        ActionKindAvailability.allowedKinds(
            street: fixedStreet,
            actions: actions,
            heroSeat: heroSeat,
            useHero: useHero,
            villainSeat: villainSeat
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("添加 \(fixedStreet.label) 行动")
                .font(.subheadline.weight(.semibold))

            Toggle("自己（Hero）", isOn: $useHero)
            if !useHero {
                Picker("座位", selection: $villainSeat) {
                    ForEach(HandContextEngine.orderedSeatsForTableSize(tableSize)) { p in
                        Text("\(p.rawValue) \(p.label)").tag(p)
                    }
                }
                .pickerStyle(.menu)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 80), spacing: 6)], spacing: 6) {
                ForEach(allowedKinds) { k in
                    SelectableChip(title: k.label, isSelected: kind == k) {
                        kind = k
                    }
                }
            }

            Text("动作列表已按本街上家与所选座位过滤；需要其它动作时请用完整向导。")
                .font(.caption2)
                .foregroundStyle(.tertiary)

            if kind.typicallyHasAmount {
                VStack(alignment: .leading, spacing: 6) {
                    Text("本行动金额（可选）")
                        .font(.caption)
                        .foregroundStyle(.secondary)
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

            VStack(alignment: .leading, spacing: 6) {
                Text("该玩家当时后手筹码（可选）")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(MoneyFormat.dollars(fromCents: actorStackCents))
                    .font(.subheadline.monospaced())
                HStack(spacing: 6) {
                    ForEach([5_000, 10_000, 25_000, 50_000, 100_000], id: \.self) { add in
                        Button(MoneyFormat.dollars(fromCents: add)) {
                            actorStackCents = add
                        }
                        .buttonStyle(.bordered)
                        .font(.caption2)
                    }
                }
                Stepper("后手以 $10 微调", value: $actorStackCents, in: 0...2_000_000, step: 1_000)
                Button("清除后手") { actorStackCents = 0 }
                    .font(.caption)
            }

            Button {
                appendAction()
            } label: {
                Label("加入本条", systemImage: "arrow.down.circle.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(12)
        .background(Color.secondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .onAppear {
            syncVillainSeatIfNeeded()
            clampKindToAllowed()
        }
        .onChange(of: tableSize) { _, _ in
            syncVillainSeatIfNeeded()
            clampKindToAllowed()
        }
        .onChange(of: heroSeat) { _, _ in
            syncVillainSeatIfNeeded()
            clampKindToAllowed()
        }
        .onChange(of: useHero) { _, _ in
            clampKindToAllowed()
        }
        .onChange(of: villainSeat) { _, _ in
            clampKindToAllowed()
        }
        .onChange(of: actions.count) { _, _ in
            clampKindToAllowed()
        }
    }

    private func syncVillainSeatIfNeeded() {
        let seats = HandContextEngine.orderedSeatsForTableSize(tableSize)
        guard !seats.isEmpty else { return }
        if !seats.contains(villainSeat) {
            villainSeat = seats.first(where: { $0 != heroSeat }) ?? seats[0]
        }
    }

    private func clampKindToAllowed() {
        kind = ActionKindAvailability.resolvedKind(current: kind, allowed: allowedKinds)
    }

    private func appendAction() {
        let actor = useHero ? ActorTokens.hero : villainSeat.rawValue
        let next = (actions.map(\.order).max() ?? -1) + 1
        let amt: Int? = kind.typicallyHasAmount && amountCents > 0 ? amountCents : nil
        let stack: Int? = actorStackCents > 0 ? actorStackCents : nil
        let row = StructuredHandAction(
            order: next,
            street: fixedStreet,
            actor: actor,
            kind: kind,
            amountCents: amt,
            actorStackCents: stack
        )
        actions.append(row)
        amountCents = 0
        actorStackCents = 0
    }
}
