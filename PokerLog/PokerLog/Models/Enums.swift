import Foundation

enum TablePosition: String, CaseIterable, Codable, Identifiable {
    case btn = "BTN"
    case co = "CO"
    case hj = "HJ"
    case mp = "MP"
    case utg2 = "UTG+2"
    case utg1 = "UTG+1"
    case utg = "UTG"
    case sb = "SB"
    case bb = "BB"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .btn: return "按钮位"
        case .co: return "关煞位"
        case .hj: return "劫持位"
        case .mp: return "中位"
        case .utg2: return "枪口+2"
        case .utg1: return "枪口+1"
        case .utg: return "枪口位"
        case .sb: return "小盲"
        case .bb: return "大盲"
        }
    }
}

enum Street: String, CaseIterable, Codable, Identifiable {
    case preflop
    case flop
    case turn
    case river

    var id: String { rawValue }

    var label: String {
        switch self {
        case .preflop: return "翻前"
        case .flop: return "翻牌"
        case .turn: return "转牌"
        case .river: return "河牌"
        }
    }
}

enum PlayerActionKind: String, CaseIterable, Codable, Identifiable {
    case fold
    case check
    case call
    case bet
    case raise
    case allIn
    case limp
    case straddle

    var id: String { rawValue }

    var label: String {
        switch self {
        case .fold: return "弃牌"
        case .check: return "过牌"
        case .call: return "跟注"
        case .bet: return "下注"
        case .raise: return "加注"
        case .allIn: return "全下"
        case .limp: return "溜入"
        case .straddle: return "Straddle"
        }
    }

    var typicallyHasAmount: Bool {
        switch self {
        case .bet, .raise, .call, .straddle, .allIn:
            return true
        default:
            return false
        }
    }
}

enum HandOutcome: String, CaseIterable, Codable, Identifiable {
    case win
    case lose
    case split

    var id: String { rawValue }

    var label: String {
        switch self {
        case .win: return "Hero 赢池"
        case .lose: return "Hero 输池"
        case .split: return "平分底池"
        }
    }
}

enum StakesPreset: String, CaseIterable, Identifiable {
    case s1_2
    case s1_3
    case s2_5
    case s5_10

    var id: String { rawValue }

    var label: String {
        switch self {
        case .s1_2: return "1/2"
        case .s1_3: return "1/3"
        case .s2_5: return "2/5"
        case .s5_10: return "5/10"
        }
    }

    var smallBlindCents: Int {
        switch self {
        case .s1_2: return 100
        case .s1_3: return 100
        case .s2_5: return 200
        case .s5_10: return 500
        }
    }

    var bigBlindCents: Int {
        switch self {
        case .s1_2: return 200
        case .s1_3: return 300
        case .s2_5: return 500
        case .s5_10: return 1_000
        }
    }
}

enum MoneyFormat {
    static func dollars(fromCents cents: Int) -> String {
        let v = Double(cents) / 100.0
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencyCode = "USD"
        f.maximumFractionDigits = 0
        f.minimumFractionDigits = 0
        return f.string(from: NSNumber(value: v)) ?? "$\(Int(v))"
    }

    static func dollarsNoSymbol(fromCents cents: Int) -> String {
        let v = Double(cents) / 100.0
        if v == floor(v) { return String(format: "%.0f", v) }
        return String(format: "%.2f", v)
    }

    static func signedDollars(fromCents cents: Int) -> String {
        if cents > 0 { return "+\(dollars(fromCents: cents))" }
        if cents < 0 { return "-\(dollars(fromCents: abs(cents)))" }
        return dollars(fromCents: 0)
    }
}

enum CardRank: String, CaseIterable, Identifiable {
    case ace = "A"
    case king = "K"
    case queen = "Q"
    case jack = "J"
    case ten = "T"
    case nine = "9"
    case eight = "8"
    case seven = "7"
    case six = "6"
    case five = "5"
    case four = "4"
    case three = "3"
    case two = "2"

    var id: String { rawValue }
}

enum CardSuit: String, CaseIterable, Identifiable {
    case spades = "s"
    case hearts = "h"
    case diamonds = "d"
    case clubs = "c"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .spades: return "♠"
        case .hearts: return "♥"
        case .diamonds: return "♦"
        case .clubs: return "♣"
        }
    }

    var isRed: Bool {
        self == .hearts || self == .diamonds
    }
}

struct PlayingCard: Equatable {
    var rank: CardRank
    var suit: CardSuit

    var storageKey: String { "\(rank.rawValue)\(suit.rawValue)" }

    var displayText: String { "\(rank.rawValue)\(suit.symbol)" }

    init?(storageKey: String) {
        guard storageKey.count == 2,
              let rank = CardRank(rawValue: String(storageKey.prefix(1))),
              let suit = CardSuit(rawValue: String(storageKey.suffix(1))) else {
            return nil
        }
        self.rank = rank
        self.suit = suit
    }

    init(rank: CardRank, suit: CardSuit) {
        self.rank = rank
        self.suit = suit
    }
}

enum ActorTokens {
    static let hero = "HERO"

    static func display(actor: String, heroSeat: TablePosition) -> String {
        if actor == hero { return "Hero（\(heroSeat.rawValue)）" }
        if let p = TablePosition(rawValue: actor) { return "\(p.rawValue)（\(p.label)）" }
        return actor
    }
}
