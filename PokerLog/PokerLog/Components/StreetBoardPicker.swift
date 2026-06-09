import SwiftUI

/// 按「意识流」分街输入公共牌：只显示本街对应数量的牌槽（翻牌 3 张 / 转牌 1 / 河牌 1）。
struct StreetBoardPicker: View {
    enum Mode {
        case flop
        case turn
        case river
    }

    let mode: Mode
    @Binding var flop1: String
    @Binding var flop2: String
    @Binding var flop3: String
    @Binding var turn: String
    @Binding var river: String

    @State private var activeSlot: Int = 0
    @State private var pendingRank: CardRank?

    private var slotCount: Int {
        switch mode {
        case .flop: return 3
        case .turn, .river: return 1
        }
    }

    private var title: String {
        switch mode {
        case .flop: return "发出三张翻牌"
        case .turn: return "发出转牌"
        case .river: return "发出河牌"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.subheadline.weight(.semibold))
            HStack(spacing: 8) {
                ForEach(0..<slotCount, id: \.self) { i in
                    slotButton(localIndex: i)
                }
                if hasAnyInScope {
                    Button("清空本街公牌") { clearScope() }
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

    private var hasAnyInScope: Bool {
        switch mode {
        case .flop: return [flop1, flop2, flop3].contains { !$0.isEmpty }
        case .turn: return !turn.isEmpty
        case .river: return !river.isEmpty
        }
    }

    private func clearScope() {
        switch mode {
        case .flop: flop1 = ""; flop2 = ""; flop3 = ""
        case .turn: turn = ""
        case .river: river = ""
        }
        pendingRank = nil
        activeSlot = 0
    }

    private func label(localIndex: Int) -> String {
        switch mode {
        case .flop: return ["翻1", "翻2", "翻3"][localIndex]
        case .turn: return "转牌"
        case .river: return "河牌"
        }
    }

    private func binding(localIndex: Int) -> Binding<String> {
        switch mode {
        case .flop:
            switch localIndex {
            case 0: return $flop1
            case 1: return $flop2
            default: return $flop3
            }
        case .turn: return $turn
        case .river: return $river
        }
    }

    private func slotButton(localIndex: Int) -> some View {
        let key = binding(localIndex: localIndex).wrappedValue
        return Button {
            activeSlot = localIndex
            pendingRank = nil
        } label: {
            VStack(spacing: 2) {
                Text(label(localIndex: localIndex))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                CardFaceLabel(storageKey: key, placeholder: "—", font: .title3.monospaced())
                    .frame(minWidth: 56, minHeight: 44)
                    .background(activeSlot == localIndex ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(activeSlot == localIndex ? Color.accentColor : Color.clear, lineWidth: 2)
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
                        binding(localIndex: activeSlot).wrappedValue = card.storageKey
                        pendingRank = nil
                        if mode == .flop && activeSlot < 2 { activeSlot += 1 }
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
