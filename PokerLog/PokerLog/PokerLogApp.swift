import SwiftUI
import SwiftData

@main
struct PokerLogApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [CashSession.self, CashHand.self])
    }
}
