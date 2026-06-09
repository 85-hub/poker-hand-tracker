import SwiftUI
import SwiftData

struct NewHandWizardView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let session: CashSession
    var existingHand: CashHand?

    @State private var heroSeat: TablePosition = .btn
    @State private var hole1: PlayingCard?
    @State private var hole2: PlayingCard?
    @State private var flop1 = ""
    @State private var flop2 = ""
    @State private var flop3 = ""
    @State private var turn = ""
    @State private var river = ""
    @State private var actions: [StructuredHandAction] = []
    @State private var outcome: HandOutcome = .win
    @State private var heroProfitCents: Int = 0
    @State private var note = ""
    /// 为 true 时不再根据结果 + 行动自动改写盈亏（编辑旧手牌时默认开启）
    @State private var manualProfitOverride = false

    private var estimatedProfitCents: Int {
        PnLEstimator.estimateHeroProfitCents(
            outcome: outcome,
            actions: normalizedPreview(),
            smallBlindCents: session.smallBlindCents,
            bigBlindCents: session.bigBlindCents,
            heroSeat: heroSeat
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    sectionCard(title: "Hero 座位", subtitle: "仅显示本 Session 人数下的在桌座位（含 UTG+1、UTG+2 等）") {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                            ForEach(HandContextEngine.orderedSeatsForTableSize(session.tableSize)) { p in
                                SelectableChip(title: p.rawValue, subtitle: p.label, isSelected: heroSeat == p) {
                                    heroSeat = p
                                }
                            }
                        }
                    }

                    sectionCard(title: "Hero 手牌", subtitle: "两张牌都可选；也可先记行动后补牌") {
                        CardPickerView(card1: $hole1, card2: $hole2)
                    }

                    preflopBlock(hint: "下方按顺序记行动；翻后各街会用上表推断仍在池内的玩家与顺序。")

                    postflopBlock(
                        title: "翻牌圈",
                        street: .flop,
                        boardMode: .flop,
                        hint: "先选三张翻牌，再按「当前轮到」依次点动作；复杂局面可用「指定下一位」纠正。"
                    )
                    postflopBlock(
                        title: "转牌圈",
                        street: .turn,
                        boardMode: .turn,
                        hint: "到转牌时再选转牌；若直接过到河牌可跳过本街公牌与行动。"
                    )
                    postflopBlock(
                        title: "河牌圈",
                        street: .river,
                        boardMode: .river,
                        hint: "到河牌时再选河牌；无需河牌时可跳过。"
                    )

                    sectionCard(title: "结果与盈亏", subtitle: "选结果后会按行动金额自动估算；需要精确数字时可打开手动微调") {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 8) {
                                ForEach(HandOutcome.allCases) { o in
                                    SelectableChip(title: o.label, isSelected: outcome == o) {
                                        outcome = o
                                        syncProfitFromEstimateIfAllowed()
                                    }
                                }
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text("自动估算（行动金额 + Session 盲注）")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text("估算会加上本局 **小盲+大盲** 进底池；若 Hero 在 SB/BB 座位，也会把对应盲注算进 Hero 投入。若你已在行动里记过盲注金额，可能重复，请用手动微调。")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                                HStack(alignment: .firstTextBaseline) {
                                    Text(MoneyFormat.signedDollars(fromCents: estimatedProfitCents))
                                        .font(.title3.monospaced())
                                        .foregroundStyle(estimatedProfitCents >= 0 ? .green : .red)
                                    if session.bigBlindCents > 0 {
                                        Text(BBFormat.profitString(fromCents: estimatedProfitCents, bigBlindCents: session.bigBlindCents))
                                            .font(.subheadline.monospaced())
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }

                            Toggle("手动微调本手盈亏", isOn: $manualProfitOverride)
                                .onChange(of: manualProfitOverride) { _, on in
                                    if !on { syncProfitFromEstimateIfAllowed() }
                                }

                            if manualProfitOverride {
                                CentsQuickEditor(cents: $heroProfitCents, title: "本手盈亏（手动）")
                                HStack(spacing: 8) {
                                    Button("+$180") { heroProfitCents = 18_000 }
                                    Button("+$100") { heroProfitCents = 10_000 }
                                    Button("-$100") { heroProfitCents = -10_000 }
                                }
                                .buttonStyle(.bordered)
                                .font(.caption)
                            } else {
                                Text("保存时将使用上方自动估算的盈亏。")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text("备注（可选）")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                TextField("简短备注", text: $note, axis: .vertical)
                                    .lineLimit(2...5)
                                    .padding(10)
                                    .background(Color.secondary.opacity(0.1))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                        }
                    }
                }
                .padding()
                .padding(.bottom, 88)
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 0) {
                    Divider()
                    Button {
                        saveHand()
                    } label: {
                        Text("保存本手")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .padding()
                    .disabled(!canSave)
                }
                .background(.bar)
            }
            .navigationTitle(existingHand == nil ? "记录新手牌" : "编辑手牌")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
            .onAppear(perform: loadExistingIfNeeded)
            .onChange(of: actions.count) { _, _ in
                applyAutoOutcomeFromActions()
                syncProfitFromEstimateIfAllowed()
            }
            .onChange(of: outcome) { _, _ in
                syncProfitFromEstimateIfAllowed()
            }
            .onChange(of: heroSeat) { _, _ in
                applyAutoOutcomeFromActions()
                syncProfitFromEstimateIfAllowed()
            }
        }
    }

    private func sectionCard<Content: View>(title: String, subtitle: String?, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.title3.weight(.semibold))
            if let subtitle {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func preflopBlock(hint: String?) -> some View {
        sectionCard(title: "翻前", subtitle: hint) {
            actionRows(for: .preflop)
            SmartPreflopComposer(tableSize: session.tableSize, heroSeat: heroSeat, actions: $actions)
            DisclosureGroup("手动补充翻前行动（可选）") {
                InlineActionComposer(fixedStreet: .preflop, heroSeat: heroSeat, tableSize: session.tableSize, actions: $actions)
            }
            .font(.caption)
        }
    }

    private func postflopBlock(title: String, street: Street, boardMode: StreetBoardPicker.Mode, hint: String?) -> some View {
        sectionCard(title: title, subtitle: hint) {
            StreetBoardPicker(
                mode: boardMode,
                flop1: $flop1,
                flop2: $flop2,
                flop3: $flop3,
                turn: $turn,
                river: $river
            )
            actionRows(for: street)
            SmartStreetActionComposer(street: street, heroSeat: heroSeat, tableSize: session.tableSize, actions: $actions)
        }
    }

    @ViewBuilder
    private func actionRows(for street: Street) -> some View {
        let sorted = normalizedPreview().sorted { $0.order < $1.order }
        let pots = PnLEstimator.runningPotAfterEachAction(
            sortedActions: sorted,
            smallBlindCents: session.smallBlindCents,
            bigBlindCents: session.bigBlindCents
        )
        let potById: [UUID: Int] = Dictionary(uniqueKeysWithValues: zip(sorted.map(\.id), pots))
        let rows = sorted.filter { $0.street == street }
        if rows.isEmpty {
            Text("（暂无）")
                .font(.caption)
                .foregroundStyle(.secondary)
        } else {
            ForEach(Array(rows.enumerated()), id: \.element.id) { idx, a in
                HStack(alignment: .top) {
                    Text("\(idx + 1).")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(line(for: a))
                            .font(.subheadline)
                        if let p = potById[a.id] {
                            Text("底池 \(MoneyFormat.dollars(fromCents: p))")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }
                    Spacer()
                    Button(role: .destructive) {
                        actions.removeAll { $0.id == a.id }
                    } label: {
                        Image(systemName: "trash")
                            .imageScale(.small)
                    }
                    .buttonStyle(.borderless)
                }
            }
        }
    }

    private func line(for a: StructuredHandAction) -> String {
        var s = "\(ActorTokens.display(actor: a.actor, heroSeat: heroSeat)) · \(a.kind.label)"
        if let c = a.amountCents, c > 0 {
            s += " · \(MoneyFormat.dollars(fromCents: c))"
        }
        if let st = a.actorStackCents, st > 0 {
            s += " · 后手 \(MoneyFormat.dollars(fromCents: st))"
        }
        return s
    }

    private func normalizedPreview() -> [StructuredHandAction] {
        let sorted = actions.sorted { $0.order < $1.order }
        return sorted.enumerated().map { i, old in
            StructuredHandAction(
                id: old.id,
                order: i,
                street: old.street,
                actor: old.actor,
                kind: old.kind,
                amountCents: old.amountCents,
                actorStackCents: old.actorStackCents
            )
        }
    }

    private func applyAutoOutcomeFromActions() {
        guard !manualProfitOverride else { return }
        let sorted = actions.sorted { $0.order < $1.order }
        if sorted.contains(where: { $0.actor == ActorTokens.hero && $0.kind == .fold }) {
            if outcome != .lose { outcome = .lose }
            syncProfitFromEstimateIfAllowed()
            return
        }
        let alive = HandContextEngine.aliveAfterHandActions(sortedActions: sorted, heroSeat: heroSeat, tableSize: session.tableSize)
        if alive.count == 1, alive.contains(heroSeat) {
            if outcome != .win { outcome = .win }
            syncProfitFromEstimateIfAllowed()
        }
    }

    private var canSave: Bool {
        !actions.isEmpty
    }

    private func syncProfitFromEstimateIfAllowed() {
        guard !manualProfitOverride else { return }
        heroProfitCents = estimatedProfitCents
    }

    private func loadExistingIfNeeded() {
        guard let h = existingHand else {
            manualProfitOverride = false
            applyAutoOutcomeFromActions()
            syncProfitFromEstimateIfAllowed()
            return
        }
        heroSeat = h.heroTablePosition ?? .btn
        hole1 = PlayingCard(storageKey: h.heroCard1)
        hole2 = PlayingCard(storageKey: h.heroCard2)
        flop1 = h.boardFlop1
        flop2 = h.boardFlop2
        flop3 = h.boardFlop3
        turn = h.boardTurn
        river = h.boardRiver
        actions = h.decodedActions()
        outcome = h.handOutcome ?? .win
        heroProfitCents = h.heroProfitCents
        note = h.note
        manualProfitOverride = true
    }

    private func saveHand() {
        let normalized = normalizedPreview()
        if let h = existingHand {
            h.heroPosition = heroSeat.rawValue
            h.heroCard1 = hole1?.storageKey ?? ""
            h.heroCard2 = hole2?.storageKey ?? ""
            h.boardFlop1 = flop1
            h.boardFlop2 = flop2
            h.boardFlop3 = flop3
            h.boardTurn = turn
            h.boardRiver = river
            h.setActions(normalized)
            h.outcome = outcome.rawValue
            h.heroProfitCents = heroProfitCents
            h.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        } else {
            let h = CashHand(
                heroPosition: heroSeat,
                buttonPosition: .btn,
                heroCard1: hole1?.storageKey ?? "",
                heroCard2: hole2?.storageKey ?? "",
                actions: normalized,
                outcome: outcome,
                heroProfitCents: heroProfitCents,
                note: note.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            h.boardFlop1 = flop1
            h.boardFlop2 = flop2
            h.boardFlop3 = flop3
            h.boardTurn = turn
            h.boardRiver = river
            h.session = session
            session.hands.append(h)
            modelContext.insert(h)
        }
        dismiss()
    }
}
