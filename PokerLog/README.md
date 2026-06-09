# PokerLog — 德州现金局手牌记录（MVP）

NLH **现金局（Cash Game）** 专用：结构化记录 Session 与每一手牌，中文界面，本地 **SwiftData** 存储，可导出 JSON。

## 功能概览

- **Session**：盲注预设（1/2、1/3、2/5、5/10）、地点、买入（美分）、人数、离桌金额、会话盈亏。
- **手牌向导**：Hero 座位（随 Session 人数显示 **UTG / UTG+1 / UTG+2 / MP…** 等）→ 手牌 → **翻前**（智能顺序 + 下注轮结束后提示进入下一街）→ **翻后**（每街下注轮结束后不再循环提示下一位；对手全弃时自动标 **Hero 赢池**，Hero 弃牌自动标 **输**；未开「手动微调」时生效）→ 结果与盈亏 → 备注。
- **翻后智能记行动**：根据前序街道的弃牌推断仍在池内玩家；按 SB→BB→…→BTN 顺时针建议下一位；后手可根据历史「后手」与投入估算，支持手动覆盖。
- **行动类型**：弃牌、过牌、跟注、下注、加注、全下、溜入、Straddle；智能输入时会按**本街上一手行动**隐藏不合理项（例如有人下注后不再出现过牌）。
- **手牌详情**：完整时间线 + **复制结构化 JSON**（便于日后 LLM）。
- **统计**：Session 数、手数、已结算 Session 盈亏（美元 + BB）、按盲注聚合。

## 运行

1. 用 **Xcode 15+** 打开 `PokerLog.xcodeproj`。
2. 选择 iPhone 模拟器或真机，**Signing** 中选择你的 Team。
3. `Cmd + R` 运行。

> 若本机未安装完整 Xcode（仅有 Command Line Tools），需在 Mac 上安装 Xcode 后再编译。

## Demo 流程（验收）

1. **对局** Tab → 新建 **2/5** Session，买入 **$500**。
2. **记录新手牌**：选 Hero 座位与手牌；在 **翻前** 按提示记完翻前（行动列表会显示本条后的**底池**）。
3. 在 **翻牌圈** 先选三张公牌，再用 **「记录本条并推断下一位」** 记翻牌行动（顺序不对时用「指定下一位」）。
4. **转牌圈 / 河牌圈** 到该街时再选该张公牌并记行动（可跳过）。
5. **结果与盈亏**：自动估算（含 Session **小盲+大盲** 进池；Hero 在 SB/BB 时计入盲注投入）+ 可选手动微调 → **保存**。

## 数据模型（结构化）

- `CashSession`：盲注、地点、买入、离桌、人数、手牌列表。
- `CashHand`：Hero 座位、手牌、五张公牌、`actionsJSON`（`[StructuredHandAction]`）、结果、盈亏、备注；`buttonPosition` 字段仍保留（导出兼容，新建默认 BTN，向导不再填写）。
- `StructuredHandAction`：`order`、`street`、`actor`、`kind`、`amountCents?`、**`actorStackCents?`（后手）**。

金额在代码中统一为 **美分（Int）**，界面用美元展示。

## 与旧版锦标赛 MVP 的关系

锦标赛相关模型与页面已移除；若设备上曾安装旧版，**建议删除 App 后重装**，以免 SwiftData 旧 schema 冲突。

## 本版未做 / 后续建议

- 完整下注轮状态机（多次加注、面对 raise 的再行动顺序等）。
- 用「庄家位」精确计算抓头 / Straddle 等变体首动。
- 多币种、牌桌可视化、JSON 导入、iCloud。

## 目录结构（节选）

```
PokerLog/
├── Models/…, CashHand（含 buttonPosition）
├── Components/…, StreetBoardPicker, SmartStreetActionComposer, InlineActionComposer
└── Utilities/HandContextEngine, StackEstimator, PnLEstimator, BBFormat, HandHistoryLines
```
