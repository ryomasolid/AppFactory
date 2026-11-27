import Charts
import SwiftData
import SwiftUI

/// 「体重・温度」：体重のグラフ（食べた日の印つき）→ 体重の記録 → ケージの温度の記録。
struct BodyScreen: View {
    @Query(sort: \Snake.order) private var snakes: [Snake]
    @AppStorage(Chosen.key) private var chosen = ""
    @Environment(\.modelContext) private var context

    private var snake: Snake? { Chosen.find(snakes, chosen) }

    var body: some View {
        NavigationStack {
            List {
                if let snake {
                    let weighs = (snake.weighs ?? []).sorted { $0.on > $1.on }
                    let climates = (snake.climates ?? []).sorted { $0.at > $1.at }
                    Section {
                        SnakePicker(all: snakes, chosen: $chosen)
                        MassChart(masses: snake.masses, tries: snake.tries)
                    } header: {
                        Text("体重（半年）")
                    }
                    .listRowBackground(Theme.card)
                    Section("体重の記録") {
                        if weighs.isEmpty { Text("「きょう」から記録できます。").font(.footnote).foregroundStyle(.secondary) }
                        ForEach(weighs) { w in
                            LabeledContent(Num.date(w.on), value: Num.g(w.grams))
                        }
                        .onDelete { idx in idx.map { weighs[$0] }.forEach(context.delete) }
                    }
                    .listRowBackground(Theme.card)
                    Section("ケージの温度") {
                        if climates.isEmpty { Text("「きょう」から記録できます。").font(.footnote).foregroundStyle(.secondary) }
                        ForEach(climates) { c in
                            HStack {
                                Text(Num.date(c.at)).foregroundStyle(Theme.bark)
                                Spacer()
                                Text("ホット \(Num.c(c.hot))・クール \(Num.c(c.cool))\(c.humidity.map { "・\(Int($0))%" } ?? "")")
                                    .font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                        .onDelete { idx in idx.map { climates[$0] }.forEach(context.delete) }
                    }
                    .listRowBackground(Theme.card)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.sand.ignoresSafeArea())
            .navigationTitle("体重・温度")
        }
    }
}

struct MassChart: View {
    let masses: [MassPoint]
    let tries: [FeedTry]

    var body: some View {
        let from = Days.add(-182, to: Date())
        let ms = masses.filter { $0.on >= from }
        let ate = tries.filter { $0.on >= from && $0.outcome == .ate }
        if ms.count < 2 {
            Text("体重を2回以上はかると、グラフが出ます。").font(.footnote).foregroundStyle(.secondary).padding(.vertical, 8)
        } else {
            let lo = (ms.map(\.g).min() ?? 0) * 0.94
            let hi = (ms.map(\.g).max() ?? 1) * 1.03
            let fast = Fasting.read(tries, masses)
            Chart {
                // 拒食のあいだを帯で。
                if let fast, fast.isOn, let since = fast.lastAte, since >= from {
                    RectangleMark(xStart: .value("日", since), xEnd: .value("日", Date()), yStart: .value("g", lo), yEnd: .value("g", hi))
                        .foregroundStyle(Theme.honey.opacity(0.14))
                        .annotation(position: .overlay, alignment: .top) {
                            Text("拒食 \(fast.days)日").font(.caption2.bold()).foregroundStyle(Theme.honey).padding(.top, 4)
                        }
                }
                ForEach(ms, id: \.on) { p in
                    LineMark(x: .value("日", p.on), y: .value("g", p.g))
                        .foregroundStyle(Theme.caramel)
                        .interpolationMethod(.monotone)
                    PointMark(x: .value("日", p.on), y: .value("g", p.g))
                        .foregroundStyle(Theme.caramel)
                        .symbolSize(18)
                }
                ForEach(ate, id: \.on) { t in
                    PointMark(x: .value("日", t.on), y: .value("g", lo))
                        .symbol(.triangle)
                        .symbolSize(30)
                        .foregroundStyle(Theme.moss)
                }
            }
            .chartYScale(domain: lo...hi)
            .chartYAxis { AxisMarks(position: .leading) }
            .frame(height: 200)
            .padding(.vertical, 6)
            Text("▲ は食べた日").font(.caption2).foregroundStyle(Theme.moss)
        }
    }
}
