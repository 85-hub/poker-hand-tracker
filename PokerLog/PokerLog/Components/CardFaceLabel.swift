import SwiftUI

/// 牌面文字：点数 + 花色符号，红心/方块为红色，便于与黑桃/梅花区分。
struct CardFaceLabel: View {
    private let card: PlayingCard?
    let placeholder: String
    let font: Font

    init(card: PlayingCard?, placeholder: String = "—", font: Font = .body.monospaced()) {
        self.card = card
        self.placeholder = placeholder
        self.font = font
    }

    init(storageKey: String, placeholder: String = "—", font: Font = .body.monospaced()) {
        let trimmed = storageKey.trimmingCharacters(in: .whitespacesAndNewlines)
        self.card = trimmed.isEmpty ? nil : PlayingCard(storageKey: trimmed)
        self.placeholder = placeholder
        self.font = font
    }

    var body: some View {
        Group {
            if let c = card {
                (Text(c.rank.rawValue)
                    .foregroundStyle(Color.primary)
                    + Text(c.suit.symbol)
                    .foregroundStyle(c.suit.isRed ? Color.red : Color.primary))
                .font(font)
            } else if !placeholder.isEmpty {
                Text(placeholder)
                    .font(font)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

/// 公牌多张小横排，用于详情等。
struct BoardCardsFlow: View {
    let storageKeys: [String]
    var font: Font = .body.monospaced()

    var body: some View {
        let keys = storageKeys.filter { !$0.isEmpty }
        if keys.isEmpty {
            Text("（未记录公牌）")
                .foregroundStyle(.secondary)
        } else {
            HStack(spacing: 6) {
                ForEach(keys, id: \.self) { k in
                    CardFaceLabel(storageKey: k, placeholder: "", font: font)
                }
            }
        }
    }
}
