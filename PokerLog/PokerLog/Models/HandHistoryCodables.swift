import Foundation

/// 单条结构化行动，可序列化为 JSON（便于未来 LLM / 导出）。
struct StructuredHandAction: Codable, Equatable, Identifiable, Hashable {
    var id: UUID
    /// 从 0 递增，表示时间顺序
    var order: Int
    var street: Street
    /// `"HERO"` 或座位 `TablePosition.rawValue`（如 `"HJ"`）
    var actor: String
    var kind: PlayerActionKind
    /// 可选金额（美分），如加注到 $15 → 1500
    var amountCents: Int?
    /// 行动方在该时刻的剩余后手（可选，美分）
    var actorStackCents: Int?

    init(
        id: UUID = UUID(),
        order: Int,
        street: Street,
        actor: String,
        kind: PlayerActionKind,
        amountCents: Int? = nil,
        actorStackCents: Int? = nil
    ) {
        self.id = id
        self.order = order
        self.street = street
        self.actor = actor
        self.kind = kind
        self.amountCents = amountCents
        self.actorStackCents = actorStackCents
    }
}

/// 导出给外部消费的完整一手牌 JSON 结构
struct HandExportDocument: Codable {
    var schemaVersion: Int
    var session: SessionExportSnapshot
    var hand: HandExportSnapshot
}

struct SessionExportSnapshot: Codable {
    var id: UUID
    var date: Date
    var location: String
    var smallBlindCents: Int
    var bigBlindCents: Int
    var buyInCents: Int
    var cashOutCents: Int?
    var tableSize: Int
}

struct HandExportSnapshot: Codable {
    var id: UUID
    var recordedAt: Date
    var heroPosition: String
    var buttonPosition: String?
    var heroCards: [String]
    var board: [String?]
    var actions: [StructuredHandAction]
    var outcome: HandOutcome
    var heroProfitCents: Int
    var note: String
}

enum HandHistoryCodec {
    static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.outputFormatting = [.sortedKeys, .prettyPrinted]
        e.dateEncodingStrategy = .iso8601
        return e
    }()

    static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    static func encodeActions(_ actions: [StructuredHandAction]) throws -> String {
        let sorted = actions.sorted { $0.order < $1.order }
        let data = try encoder.encode(sorted)
        guard let s = String(data: data, encoding: .utf8) else {
            throw NSError(domain: "HandHistoryCodec", code: 1)
        }
        return s
    }

    static func decodeActions(_ json: String) throws -> [StructuredHandAction] {
        guard let data = json.data(using: .utf8) else { return [] }
        return try decoder.decode([StructuredHandAction].self, from: data)
    }
}
