import SwiftUI

struct CardPickerView: View {
    @Binding var card1: PlayingCard?
    @Binding var card2: PlayingCard?

    @State private var selectingSlot: Int = 1
    @State private var pendingRank: CardRank?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                cardSlotButton(slot: 1, card: card1)
                cardSlotButton(slot: 2, card: card2)
                if card1 != nil || card2 != nil {
                    Button("清除") {
                        card1 = nil
                        card2 = nil
                        selectingSlot = 1
                        pendingRank = nil
                    }
                    .font(.caption)
                }
            }

            if pendingRank == nil {
                rankGrid
            } else {
                suitGrid
            }
        }
    }

    private func cardSlotButton(slot: Int, card: PlayingCard?) -> some View {
        Button {
            selectingSlot = slot
            pendingRank = nil
        } label: {
            VStack(spacing: 4) {
                Text(slot == 1 ? "第一张" : "第二张")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                CardFaceLabel(card: card, placeholder: "选牌", font: .title2.monospaced())
                    .frame(width: 72, height: 48)
                    .background(selectingSlot == slot ? Color.accentColor.opacity(0.15) : Color.secondary.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(selectingSlot == slot ? Color.accentColor : Color.clear, lineWidth: 2)
                    )
            }
        }
        .buttonStyle(.plain)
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
                        if selectingSlot == 1 {
                            card1 = card
                            selectingSlot = 2
                        } else {
                            card2 = card
                        }
                        pendingRank = nil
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

#Preview {
    struct PreviewWrapper: View {
        @State var c1: PlayingCard?
        @State var c2: PlayingCard?
        var body: some View {
            CardPickerView(card1: $c1, card2: $c2)
                .padding()
        }
    }
    return PreviewWrapper()
}
