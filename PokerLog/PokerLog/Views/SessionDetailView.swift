import SwiftUI
import SwiftData

struct SessionDetailView: View {
    @Bindable var session: CashSession

    @State private var cashOutCents: Int = 0
    @State private var showingNewHand = false
    @State private var showingEditCashOut = false

    var body: some View {
        List {
            Section("Session 概览") {
                LabeledContent("盲注", value: "$\(session.stakesLabel)")
                LabeledContent("地点", value: session.location.isEmpty ? "未填写" : session.location)
                LabeledContent("牌桌人数", value: "\(session.tableSize) 人")
                LabeledContent("买入", value: MoneyFormat.dollars(fromCents: session.buyInCents))
                if let out = session.cashOutCents {
                    LabeledContent("离桌", value: MoneyFormat.dollars(fromCents: out))
                } else {
                    LabeledContent("离桌", value: "未填写")
                }
                if let p = session.sessionProfitCents {
                    LabeledContent("会话盈亏", value: MoneyFormat.signedDollars(fromCents: p))
                        .foregroundStyle(p >= 0 ? .green : .red)
                    if session.bigBlindCents > 0 {
                        LabeledContent("约合", value: BBFormat.profitString(fromCents: p, bigBlindCents: session.bigBlindCents))
                            .foregroundStyle(.secondary)
                    }
                } else {
                    LabeledContent("会话盈亏", value: "填写离桌后计算")
                        .foregroundStyle(.secondary)
                }
                Button(session.cashOutCents == nil ? "填写离桌金额" : "修改离桌金额") {
                    cashOutCents = session.cashOutCents ?? session.buyInCents
                    showingEditCashOut = true
                }
            }

            Section {
                Button {
                    showingNewHand = true
                } label: {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("记录新手牌")
                            .fontWeight(.semibold)
                    }
                }
            }

            Section("已记录手牌 (\(session.handCount))") {
                if session.hands.isEmpty {
                    Text("暂无手牌")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(session.sortedHands) { hand in
                        NavigationLink(value: hand) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(hand.heroCardsDisplay)
                                    .font(.headline.monospaced())
                                Text(hand.handOutcome?.label ?? "")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                HStack(spacing: 8) {
                                    Text(MoneyFormat.signedDollars(fromCents: hand.heroProfitCents))
                                        .font(.subheadline.monospaced())
                                        .foregroundStyle(hand.heroProfitCents >= 0 ? .green : .red)
                                    if session.bigBlindCents > 0 {
                                        Text(BBFormat.profitString(fromCents: hand.heroProfitCents, bigBlindCents: session.bigBlindCents))
                                            .font(.caption.monospaced())
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }
            }
        }
        .navigationTitle("Session 详情")
        .navigationDestination(for: CashHand.self) { hand in
            CashHandDetailView(hand: hand)
        }
        .sheet(isPresented: $showingNewHand) {
            NewHandWizardView(session: session, existingHand: nil)
        }
        .sheet(isPresented: $showingEditCashOut) {
            NavigationStack {
                Form {
                    Section {
                        CentsQuickEditor(cents: $cashOutCents, title: "离桌带回")
                    }
                }
                .navigationTitle("离桌金额")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("取消") { showingEditCashOut = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("保存") {
                            session.cashOutCents = cashOutCents
                            showingEditCashOut = false
                        }
                    }
                }
            }
        }
    }
}

#Preview {
    let s = CashSession(
        date: .now,
        location: "Bellagio",
        smallBlindCents: 200,
        bigBlindCents: 500,
        buyInCents: 50_000,
        tableSize: 9
    )
    return NavigationStack {
        SessionDetailView(session: s)
    }
    .modelContainer(for: [CashSession.self, CashHand.self], inMemory: true)
}
