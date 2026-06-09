import SwiftUI

/// 公共牌 5 张：翻牌三张 + 转 + 河；点选点数与花色。
struct BoardPickerView: View {
    @Binding var flop1: String
    @Binding var flop2: String
    @Binding var flop3: String
    @Binding var turn: String
    @Binding var river: String

    @State private var activeSlot: Int = 0
    @State private var pendingRank: CardRank?

    private let slotLabels = ["翻1", "翻2", "翻3", "转牌", "河牌"]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                ForEach(0..<5, id: \.self) { i in
                    slotButton(index: i)
                }
                if hasAnyCard {
                    Button("清空公牌") { clearAll() }
                        .font(.caption2)
                }
            }

            if pendingRank == nil {
                rankGrid
            } else {
                suitGrid
            }
        }
    }

    private var hasAnyCard: Bool {
        [flop1, flop2, flop3, turn, river].contains { !$0.isEmpty }
    }

    private func clearAll() {
        flop1 = ""; flop2 = ""; flop3 = ""; turn = ""; river = ""
        pendingRank = nil
        activeSlot = 0
    }

    private func slotButton(index: Int) -> some View {
        let key = binding(for: index).wrappedValue
        return Button {
            activeSlot = index
            pendingRank = nil
        } label: {
            VStack(spacing: 2) {
                Text(slotLabels[index])
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                CardFaceLabel(storageKey: key, placeholder: "—", font: .caption.monospaced())
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(width: 52, height: 40)
                    .background(activeSlot == index ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(activeSlot == index ? Color.accentColor : Color.clear, lineWidth: 2)
                    )
            }
        }
        .buttonStyle(.plain)
    }

    private func binding(for index: Int) -> Binding<String> {
        switch index {
        case 0: return $flop1
        case 1: return $flop2
        case 2: return $flop3
        case 3: return $turn
        default: return $river
        }
    }

    private var rankGrid: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("选择点数")
                .font(.caption)
                .foregroundStyle(.secondary)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 7), spacing: 8) {
                ForEach(CardRank.allCases) { rank in
                    Button(rank.rawValue) {
                        pendingRank = rank
                    }
                    .font(.headline.monospaced())
                    .frame(maxWidth: .infinity, minHeight: 40)
                    .background(Color.secondary.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
        }
    }

    private var suitGrid: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("选择花色")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("返回") { pendingRank = nil }
                    .font(.caption)
            }
            HStack(spacing: 10) {
                ForEach(CardSuit.allCases) { suit in
                    Button {
                        guard let rank = pendingRank else { return }
                        let card = PlayingCard(rank: rank, suit: suit)
                        binding(for: activeSlot).wrappedValue = card.storageKey
                        pendingRank = nil
                        if activeSlot < 4 { activeSlot += 1 }
                    } label: {
                        Text(suit.symbol)
                            .font(.title)
                            .foregroundStyle(suit.isRed ? .red : .primary)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(Color.secondary.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
        }
    }
}
