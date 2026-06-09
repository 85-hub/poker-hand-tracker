import Foundation
import SwiftData

@Model
final class CashHand {
    var id: UUID
    var recordedAt: Date
    var heroPosition: String
    /// 本手庄家（按钮）座位；新建默认 BTN，旧数据迁移时亦默认 BTN。
    var buttonPosition: String = "BTN"
    var heroCard1: String
    var heroCard2: String
    var boardFlop1: String
    var boardFlop2: String
    var boardFlop3: String
    var boardTurn: String
    var boardRiver: String
    /// JSON 数组：`[StructuredHandAction]`
    var actionsJSON: String
    var outcome: String
    var heroProfitCents: Int
    var note: String

    var session: CashSession?

    init(
        heroPosition: TablePosition,
        buttonPosition: TablePosition = .btn,
        heroCard1: String = "",
        heroCard2: String = "",
        actions: [StructuredHandAction] = [],
        outcome: HandOutcome = .win,
        heroProfitCents: Int = 0,
        note: String = ""
    ) {
        self.id = UUID()
        self.recordedAt = .now
        self.heroPosition = heroPosition.rawValue
        self.buttonPosition = buttonPosition.rawValue
        self.heroCard1 = heroCard1
        self.heroCard2 = heroCard2
        self.boardFlop1 = ""
        self.boardFlop2 = ""
        self.boardFlop3 = ""
        self.boardTurn = ""
        self.boardRiver = ""
        self.actionsJSON = (try? HandHistoryCodec.encodeActions(actions)) ?? "[]"
        self.outcome = outcome.rawValue
        self.heroProfitCents = heroProfitCents
        self.note = note
    }

    var heroTablePosition: TablePosition? {
        TablePosition(rawValue: heroPosition)
    }

    var buttonTablePosition: TablePosition? {
        TablePosition(rawValue: buttonPosition)
    }

    var handOutcome: HandOutcome? {
        HandOutcome(rawValue: outcome)
    }

    func decodedActions() -> [StructuredHandAction] {
        (try? HandHistoryCodec.decodeActions(actionsJSON)) ?? []
    }

    func setActions(_ actions: [StructuredHandAction]) {
        actionsJSON = (try? HandHistoryCodec.encodeActions(actions)) ?? "[]"
    }

    var heroCardsDisplay: String {
        let c1 = PlayingCard(storageKey: heroCard1)?.displayText
        let c2 = PlayingCard(storageKey: heroCard2)?.displayText
        switch (c1, c2) {
        case let (.some(a), .some(b)): return "\(a) \(b)"
        case let (.some(a), .none): return a
        case let (.none, .some(b)): return b
        default: return "未记录"
        }
    }

    var boardCards: [String] {
        [boardFlop1, boardFlop2, boardFlop3, boardTurn, boardRiver].filter { !$0.isEmpty }
    }

    func exportDocument(session: CashSession) throws -> Data {
        let board: [String?] = [
            boardFlop1.isEmpty ? nil : boardFlop1,
            boardFlop2.isEmpty ? nil : boardFlop2,
            boardFlop3.isEmpty ? nil : boardFlop3,
            boardTurn.isEmpty ? nil : boardTurn,
            boardRiver.isEmpty ? nil : boardRiver
        ]
        let doc = HandExportDocument(
            schemaVersion: 1,
            session: SessionExportSnapshot(
                id: session.id,
                date: session.date,
                location: session.location,
                smallBlindCents: session.smallBlindCents,
                bigBlindCents: session.bigBlindCents,
                buyInCents: session.buyInCents,
                cashOutCents: session.cashOutCents,
                tableSize: session.tableSize
            ),
            hand: HandExportSnapshot(
                id: id,
                recordedAt: recordedAt,
                heroPosition: heroPosition,
                buttonPosition: buttonPosition,
                heroCards: [heroCard1, heroCard2].filter { !$0.isEmpty },
                board: board,
                actions: decodedActions().sorted { $0.order < $1.order },
                outcome: handOutcome ?? .win,
                heroProfitCents: heroProfitCents,
                note: note
            )
        )
        return try HandHistoryCodec.encoder.encode(doc)
    }

    func exportJSONString(session: CashSession) throws -> String {
        let data = try exportDocument(session: session)
        return String(data: data, encoding: .utf8) ?? "{}"
    }
}
