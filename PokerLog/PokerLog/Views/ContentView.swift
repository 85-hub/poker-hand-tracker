import SwiftUI
import SwiftData

struct ContentView: View {
    var body: some View {
        TabView {
            SessionListView()
                .tabItem { Label("对局", systemImage: "list.bullet.rectangle") }

            StatsView()
                .tabItem { Label("统计", systemImage: "chart.bar") }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [CashSession.self, CashHand.self], inMemory: true)
}
