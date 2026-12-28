import SwiftData
import SwiftUI

/// 日付が変わってから開いた人のための、きのうのしめ忘れ。ここでしめれば連続記録がつながる。
struct YesterdayCard: View {
    let day: Date

    @Environment(\.modelContext) private var context
    @State private var spending = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("きのうを しめ忘れています", systemImage: "clock.arrow.circlepath")
                .font(.headline)
                .foregroundStyle(Hue.ink)
            HStack {
                Button("ムダ遣いしなかった") {
                    withAnimation { context.insert(DayMark(day: day)) }
                    try? context.save()
                    Task { await Notice.reschedule(context) }
                }
                .buttonStyle(.borderedProminent)
                .tint(Hue.mint)
                .accessibilityIdentifier("close-yesterday")
                Button("使った") { spending = true }
                    .buttonStyle(.bordered)
                    .tint(Hue.ink)
            }
            .font(.subheadline.weight(.semibold))
        }
        .card()
        .sheet(isPresented: $spending) { SpendSheet(day: day) }
    }
}
