import Charts
import SwiftData
import SwiftUI

/// 「記録」タブ：14日のおしっこの回数（大きさ別）と、日ごとの一覧。
struct HistoryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Cat.order) private var cats: [Cat]
    @AppStorage(Picked.key) private var selected = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                if let cat = Picked.cat(cats, selected) {
                    VStack(alignment: .leading, spacing: 14) {
                        CatPicker(cats: cats, selected: $selected)
                        chart(cat)
                        days(cat)
                    }
                    .padding(16)
                }
            }
            .background(Look.sand.ignoresSafeArea())
            .navigationTitle("記録")
        }
    }

    private struct Bar: Identifiable {
        let day: Date
        let size: String
        let count: Int
        var id: String { "\(day.timeIntervalSince1970)-\(size)" }
    }

    private func chart(_ cat: Cat) -> some View {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let dayList = (0..<14).reversed().compactMap { cal.date(byAdding: .day, value: -$0, to: today) }
        let pees = (cat.visits ?? []).filter(\.deposit.isPee)
        var bars: [Bar] = []
        for d in dayList {
            for size in [Deposit.peeSmall, .peeMedium, .peeLarge] {
                let n = pees.filter { $0.deposit == size && cal.isDate($0.at, inSameDayAs: d) }.count
                bars.append(Bar(day: d, size: size.short, count: n))
            }
        }
        let usual = Usual.from(cat.visitMarks, now: Date())
        return Tile(label: "おしっこの回数（14日）", icon: "chart.bar.fill") {
            Chart {
                ForEach(bars) { b in
                    BarMark(x: .value("日", b.day, unit: .day), y: .value("回", b.count))
                        .foregroundStyle(by: .value("大きさ", b.size))
                }
                if let usual {
                    RuleMark(y: .value("ふだん", usual.peesPerDay))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                        .foregroundStyle(Look.rose)
                        .annotation(position: .top, alignment: .leading) { Text("ふだん").font(.caption2).foregroundStyle(Look.rose) }
                }
            }
            .chartForegroundStyleScale(["小": Look.water.opacity(0.45), "中": Look.water.opacity(0.75), "大": Look.water])
            .chartXAxis { AxisMarks(values: .stride(by: .day, count: 2)) { _ in AxisValueLabel(format: .dateTime.day()) } }
            .frame(height: 200)
            Text("小さいおしっこばかりで回数が増えたら、膀胱炎・尿石のサイン。大が増えて回数も多いなら、腎臓病などの多尿のサインです。")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private func days(_ cat: Cat) -> some View {
        let cal = Calendar.current
        let visits = (cat.visits ?? []).sorted { $0.at > $1.at }
        let grouped = Dictionary(grouping: visits) { cal.startOfDay(for: $0.at) }
        let keys = grouped.keys.sorted(by: >).prefix(14)
        return VStack(spacing: 10) {
            ForEach(Array(keys), id: \.self) { day in
                let list = grouped[day] ?? []
                let pees = list.filter(\.deposit.isPee)
                Tile(label: day.formatted(.dateTime.month().day().weekday()), icon: "calendar") {
                    Text("おしっこ \(pees.count)回・うんち \(list.count - pees.count)回")
                        .font(.caption).foregroundStyle(.secondary)
                    ForEach(list) { v in
                        VisitLine(visit: v)
                            .contextMenu {
                                Button("この記録を消す", systemImage: "trash", role: .destructive) { context.delete(v) }
                            }
                    }
                }
            }
        }
    }
}
