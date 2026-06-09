import SwiftUI
import SwiftData

struct NewSessionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var date = Date()
    @State private var location = ""
    @State private var selectedPreset: StakesPreset = .s2_5
    @State private var buyInCents = 0
    @State private var tableSize = 9

    var body: some View {
        NavigationStack {
            Form {
                Section("盲注级别") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 8)], spacing: 8) {
                        ForEach(StakesPreset.allCases) { p in
                            SelectableChip(title: p.label, isSelected: selectedPreset == p) {
                                selectedPreset = p
                            }
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                }

                Section("时间与地点") {
                    DatePicker("日期", selection: $date, displayedComponents: [.date])
                    TextField("地点（可选）", text: $location)
                }

                Section("买入") {
                    CentsQuickEditor(cents: $buyInCents, title: "本次买入")
                }

                Section("牌桌人数") {
                    Picker("人数", selection: $tableSize) {
                        ForEach([6, 7, 8, 9, 10], id: \.self) { n in
                            Text("\(n) 人").tag(n)
                        }
                    }
                    .pickerStyle(.segmented)
                }
            }
            .navigationTitle("新建 Session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("创建") { create() }
                        .disabled(buyInCents <= 0)
                }
            }
        }
    }

    private func create() {
        let s = CashSession(
            date: date,
            location: location.trimmingCharacters(in: .whitespacesAndNewlines),
            smallBlindCents: selectedPreset.smallBlindCents,
            bigBlindCents: selectedPreset.bigBlindCents,
            buyInCents: buyInCents,
            tableSize: tableSize,
            cashOutCents: nil
        )
        modelContext.insert(s)
        dismiss()
    }
}

#Preview {
    NewSessionView()
        .modelContainer(for: [CashSession.self, CashHand.self], inMemory: true)
}
