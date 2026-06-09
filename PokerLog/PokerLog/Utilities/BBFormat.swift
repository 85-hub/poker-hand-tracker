import Foundation

enum BBFormat {
    /// 将金额（美分）换算为以大盲为单位的字符串，例如 `+3.6 BB`。
    static func profitString(fromCents profitCents: Int, bigBlindCents: Int) -> String {
        guard bigBlindCents > 0 else { return "— BB" }
        let bb = Double(profitCents) / Double(bigBlindCents)
        if abs(bb) >= 100 { return String(format: "%+.0f BB", bb) }
        if abs(bb) >= 10 { return String(format: "%+.1f BB", bb) }
        return String(format: "%+.2f BB", bb)
    }

    /// 已按各 Session 大盲换算并相加后的 BB 总量（可为小数）。
    static func fromSummedBB(_ bb: Double) -> String {
        if abs(bb) >= 100 { return String(format: "%+.0f BB", bb) }
        if abs(bb) >= 10 { return String(format: "%+.1f BB", bb) }
        return String(format: "%+.2f BB", bb)
    }
}
