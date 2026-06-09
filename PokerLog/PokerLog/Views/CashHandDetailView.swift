import SwiftUI
import SwiftData
#if canImport(UIKit)
import UIKit
#endif

struct CashHandDetailView: View {
    @Bindable var hand: CashHand

    @State private var showingEdit = false
    @State private var copiedToast = false

    var body: some View {
        List {
            Section("概要") {
                LabeledContent("Hero 座位", value: hand.heroTablePosition.map { "\($0.rawValue)（\($0.label)）" } ?? hand.heroPosition)
                LabeledContent("手牌", value: hand.heroCardsDisplay)
                LabeledContent("结果", value: hand.handOutcome?.label ?? "")
                LabeledContent("本手盈亏", value: MoneyFormat.signedDollars(fromCents: hand.heroProfitCents))
                    .foregroundStyle(hand.heroProfitCents >= 0 ? .green : .red)
                if let s = hand.session, s.bigBlindCents > 0 {
                    LabeledContent("约合", value: BBFormat.profitString(fromCents: hand.heroProfitCents, bigBlindCents: s.bigBlindCents))
                        .foregroundStyle(.secondary)
                }
                if !hand.note.isEmpty {
                    LabeledContent("备注", value: hand.note)
                }
            }

            Section("公共牌") {
                BoardCardsFlow(storageKeys: hand.boardCards, font: .body.monospaced())
            }

            Section("行动序列") {
                if HandHistoryLines.build(hand: hand).isEmpty {
                    Text("无行动记录")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(HandHistoryLines.build(hand: hand).enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .font(.subheadline)
                    }
                }
            }

            if let session = hand.session {
                Section("导出 JSON") {
                    Button("复制结构化 JSON") {
                        if let json = try? hand.exportJSONString(session: session) {
                            #if canImport(UIKit)
                            UIPasteboard.general.string = json
                            #endif
                            copiedToast = true
                        }
                    }
                    Text("用于未来 LLM 分析或外部工具导入。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("手牌详情")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if hand.session != nil {
                    Button("编辑") { showingEdit = true }
                }
            }
        }
        .sheet(isPresented: $showingEdit) {
            if let session = hand.session {
                NewHandWizardView(session: session, existingHand: hand)
            } else {
                Text("无法编辑：缺少所属 Session")
                    .padding()
            }
        }
        .alert("已复制到剪贴板", isPresented: $copiedToast) {
            Button("好", role: .cancel) {}
        }
    }
}
