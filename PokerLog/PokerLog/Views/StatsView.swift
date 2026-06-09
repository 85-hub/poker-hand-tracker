import SwiftUI
import SwiftData

struct StatsView: View {
    @Query(sort: \CashSession.createdAt, order: .reverse) private var sessions: [CashSession]
    @Query(sort: \CashHand.recordedAt, order: .reverse) private var hands: [CashHand]

    var body: some View {
        NavigationStack {
            List {
                Section("总览") {
                    LabeledContent("Session 总数", value: "\(sessions.count)")
                    LabeledContent("手牌总数", value: "\(hands.count)")
                    VStack(alignment: .leading, spacing: 4) {
                        LabeledContent("已结算 Session 盈亏合计", value: MoneyFormat.signedDollars(fromCents: settledSessionPnL))
                            .foregroundStyle(settledSessionPnL >= 0 ? .green : .red)
                        if abs(settledSessionPnLBB) > 0.001 {
                            Text("合计 \(BBFormat.fromSummedBB(settledSessionPnLBB))")
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                        }
                    }
                    Text("「BB 合计」为每场 Session 按其自身大盲换算后相加；仅统计已填离桌的 Session。不同盲注混打时 BB 为近似。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("按盲注统计（已结算 Session）") {
                    if stakesRows.isEmpty {
                        Text("暂无已结算数据")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(stakesRows, id: \.stakesKey) { row in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(row.label)
                                    .font(.headline.monospaced())
                                HStack(alignment: .firstTextBaseline) {
                                    Text("\(row.sessionCount) 场")
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 2) {
                                        Text(MoneyFormat.signedDollars(fromCents: row.profitCents))
                                            .foregroundStyle(row.profitCents >= 0 ? .green : .red)
                                        if row.bigBlindCents > 0 {
                                            Text(BBFormat.profitString(fromCents: row.profitCents, bigBlindCents: row.bigBlindCents))
                                                .font(.caption.monospaced())
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                }
                                .font(.caption)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }

                Section("手牌盈亏合计（参考）") {
                    VStack(alignment: .leading, spacing: 4) {
                        LabeledContent("所有已记录手牌", value: MoneyFormat.signedDollars(fromCents: totalHandPnL))
                            .foregroundStyle(totalHandPnL >= 0 ? .green : .red)
                        if abs(totalHandPnLBB) > 0.001 {
                            Text("合计 \(BBFormat.fromSummedBB(totalHandPnLBB))")
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                        }
                    }
                    Text("单手盈亏之和；BB 为各手所属 Session 大盲换算后相加。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("统计")
        }
    }

    private var settledSessionPnL: Int {
        sessions.compactMap(\.sessionProfitCents).reduce(0, +)
    }

    /// 每场 Session 单独换算为 BB 后再相加（不同盲注可并存）。
    private var settledSessionPnLBB: Double {
        sessions.compactMap { s -> Double? in
            guard let p = s.sessionProfitCents, s.bigBlindCents > 0 else { return nil }
            return Double(p) / Double(s.bigBlindCents)
        }
        .reduce(0, +)
    }

    private var totalHandPnL: Int {
        hands.reduce(0) { $0 + $1.heroProfitCents }
    }

    private var totalHandPnLBB: Double {
        hands.compactMap { h -> Double? in
            guard let s = h.session, s.bigBlindCents > 0 else { return nil }
            return Double(h.heroProfitCents) / Double(s.bigBlindCents)
        }
        .reduce(0, +)
    }

    private struct StakesRow {
        var stakesKey: String
        var label: String
        var bigBlindCents: Int
        var sessionCount: Int
        var profitCents: Int
    }

    private var stakesRows: [StakesRow] {
        let settled = sessions.filter { $0.sessionProfitCents != nil }
        let grouped = Dictionary(grouping: settled, by: \.stakesKey)
        return grouped.map { key, list in
            let first = list[0]
            let label = "$\(first.stakesLabel)"
            let profit = list.compactMap(\.sessionProfitCents).reduce(0, +)
            return StakesRow(
                stakesKey: key,
                label: label,
                bigBlindCents: first.bigBlindCents,
                sessionCount: list.count,
                profitCents: profit
            )
        }
        .sorted { $0.label < $1.label }
    }
}

#Preview {
    StatsView()
        .modelContainer(for: [CashSession.self, CashHand.self], inMemory: true)
}
