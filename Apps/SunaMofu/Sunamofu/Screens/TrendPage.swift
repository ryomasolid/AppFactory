import Charts
import SwiftUI

/// グラフ。上は体重、下はその日いちばん暑かったときのメーターの数。
struct TrendPage: View {
    var chin: Chin
    @Environment(Keeper.self) private var keeper
    @State private var days = 30

    /// 1日ごとの、いちばん大きい暑さの数。
    static func peaks(_ airs: [Air]) -> [(day: Date, value: Double)] {
        Dictionary(grouping: airs) { Calendar.current.startOfDay(for: $0.at) }
            .map { ($0.key, $0.value.map { Heat.meter($0.celsius, $0.humidity) }.max()!) }.sorted { $0.0 < $1.0 }
    }

    var body: some View {
        let from = Calendar.current.date(byAdding: .day, value: -days, to: Date())!
        let weights = keeper.book.moments.filter { $0.chin == chin.id && $0.grams != nil && $0.at >= from }.sorted { $0.at < $1.at }
        let heat = Self.peaks(keeper.book.airs.filter { $0.at >= from })
        ScrollView {
            VStack(spacing: 14) {
                Picker("期間", selection: $days) { Text("30日").tag(30); Text("90日").tag(90); Text("1年").tag(365) }.pickerStyle(.segmented)
                Slab {
                    HStack(alignment: .firstTextBaseline) {
                        Text("体重").font(.headline)
                        Spacer()
                        if let g = weights.last?.grams { Text("\(g)g").font(.title.weight(.black)).accessibilityIdentifier("trend-grams") }
                    }
                    if weights.isEmpty { hint("アルバムの「1枚のこす」で体重を入れると、ここに線が出ます。") } else {
                        let all = weights.compactMap(\.grams)
                        Chart(weights) { m in
                            AreaMark(x: .value("日", m.at), yStart: .value("下", all.min()! - 20), yEnd: .value("g", m.grams!)).foregroundStyle(Dust.ice.opacity(0.2))
                            LineMark(x: .value("日", m.at), y: .value("g", m.grams!)).foregroundStyle(Dust.slate)
                            PointMark(x: .value("日", m.at), y: .value("g", m.grams!)).foregroundStyle(Dust.slate)
                        }
                        .chartYScale(domain: (all.min()! - 20)...(all.max()! + 20)).frame(height: 190)
                    }
                }
                Slab {
                    Text("おへやの暑さ（1日の最高）").font(.headline)
                    if heat.isEmpty { hint("「おへや」で空気を記録すると、暑い日が見えてきます。") } else {
                        Chart {
                            ForEach(heat, id: \.day) { h in
                                BarMark(x: .value("日", h.day, unit: .day), yStart: .value("下", 70), yEnd: .value("数", max(71, h.value)))
                                    .foregroundStyle(h.value > 150 ? Dust.fire : h.value >= 140 ? Dust.amber : Dust.mint)
                            }
                            RuleMark(y: .value("危険", 150)).foregroundStyle(Dust.fire).lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5])).annotation(position: .top, alignment: .leading) { Text("危険 150").font(.caption2).foregroundStyle(Dust.fire) }
                        }
                        .chartYScale(domain: 70...175).frame(height: 190)
                    }
                }
                let noticed = keeper.book.moments.filter { $0.chin == chin.id && !$0.signs.isEmpty && $0.at >= from }.sorted { $0.at > $1.at }
                if !noticed.isEmpty {
                    Slab {
                        Text("気づいたこと").font(.headline)
                        ForEach(noticed) { m in
                            HStack(alignment: .top) { Text(ja(m.at, "M/d")).bold().frame(width: 52, alignment: .leading); Text(Sign.allCases.filter { m.signs.contains($0) }.map(\.label).joined(separator: "、")) }.font(.subheadline)
                        }
                    }
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 12)
        }
    }

    private func hint(_ s: String) -> some View { Text(s).font(.subheadline).foregroundStyle(Dust.stone) }
}
