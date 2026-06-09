import SwiftUI

/// 用按钮与步进调整金额（美分），尽量少用键盘。
struct CentsQuickEditor: View {
    @Binding var cents: Int
    var title: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(MoneyFormat.dollars(fromCents: cents))
                .font(.title2.monospaced())
                .frame(maxWidth: .infinity, alignment: .center)
            HStack(spacing: 8) {
                Button("-$100") { cents = max(0, cents - 10_000) }
                Button("-$25") { cents = max(0, cents - 2_500) }
                Button("-$5") { cents = max(0, cents - 500) }
            }
            .buttonStyle(.bordered)
            .font(.caption)
            HStack(spacing: 8) {
                Button("+$5") { cents += 500 }
                Button("+$25") { cents += 2_500 }
                Button("+$100") { cents += 10_000 }
            }
            .buttonStyle(.bordered)
            .font(.caption)
            HStack {
                Button("常用 $500") { cents = 50_000 }
                    .buttonStyle(.borderedProminent)
                Spacer()
                Button("清零") { cents = 0 }
                    .buttonStyle(.bordered)
            }
            .font(.caption)
        }
        .padding(12)
        .background(Color.secondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
