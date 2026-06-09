import SwiftUI
import SwiftData

struct SessionListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \CashSession.createdAt, order: .reverse) private var sessions: [CashSession]

    @State private var showingNewSession = false

    var body: some View {
        NavigationStack {
            Group {
                if sessions.isEmpty {
                    ContentUnavailableView {
                        Label("暂无现金局", systemImage: "dollarsign.circle")
                    } description: {
                        Text("创建一场 Session，用结构化方式记录手牌")
                    } actions: {
                        Button("新建 Session") { showingNewSession = true }
                            .buttonStyle(.borderedProminent)
                    }
                } else {
                    List {
                        ForEach(sessions) { session in
                            NavigationLink(value: session) {
                                SessionRow(session: session)
                            }
                        }
                        .onDelete(perform: deleteSessions)
                    }
                }
            }
            .navigationTitle("现金局")
            .navigationDestination(for: CashSession.self) { session in
                SessionDetailView(session: session)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingNewSession = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingNewSession) {
                NewSessionView()
            }
        }
    }

    private func deleteSessions(at offsets: IndexSet) {
        for i in offsets {
            modelContext.delete(sessions[i])
        }
    }
}

struct SessionRow: View {
    let session: CashSession

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(session.stakesLabel)
                    .font(.headline.monospaced())
                Spacer()
                if let p = session.sessionProfitCents {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(MoneyFormat.signedDollars(fromCents: p))
                            .font(.subheadline.monospaced())
                            .foregroundStyle(p >= 0 ? .green : .red)
                        if session.bigBlindCents > 0 {
                            Text(BBFormat.profitString(fromCents: p, bigBlindCents: session.bigBlindCents))
                                .font(.caption2.monospaced())
                                .foregroundStyle(.secondary)
                        }
                    }
                } else {
                    Text("盈亏 —")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            HStack(spacing: 10) {
                Label(session.formattedDate, systemImage: "calendar")
                Label("\(session.handCount) 手", systemImage: "suit.spade.fill")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            if !session.location.trimmingCharacters(in: .whitespaces).isEmpty {
                Label(session.location, systemImage: "mappin.and.ellipse")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    SessionListView()
        .modelContainer(for: [CashSession.self, CashHand.self], inMemory: true)
}
