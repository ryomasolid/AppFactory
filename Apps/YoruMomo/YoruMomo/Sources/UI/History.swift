import Charts
import SwiftData
import SwiftUI

/// 「体重」：3か月の体重 → 記録。
struct WeightView: View {
    @Query(sort: \Glider.order) private var all: [Glider]
    @AppStorage(Chosen.key) private var chosen = ""
    var beat = Beat()

    var body: some View {
        let _ = beat.marks
        NavigationStack {
            List {
                if let g = Chosen.of(all, chosen) {
                    let from = When.add(-90, When.start(Date()))
                    let pts = g.weights.filter { $0.at >= from }
                    Section {
                        GliderSwitch(all: all, chosen: $chosen)
                        if pts.count >= 2 {
                            let lo = (pts.map(\.g).min() ?? 100) - 10
                            let hi = (pts.map(\.g).max() ?? 140) + 10
                            Chart {
                                ForEach(pts, id: \.at) { p in
                                    LineMark(x: .value("日", p.at), y: .value("g", p.g)).foregroundStyle(Ink.moon).interpolationMethod(.monotone)
                                    PointMark(x: .value("日", p.at), y: .value("g", p.g)).foregroundStyle(Ink.moon).symbolSize(26)
                                }
                            }
                            .chartYScale(domain: lo...hi)
                            .chartXAxis { AxisMarks(values: .stride(by: .month)) { _ in AxisValueLabel(format: .dateTime.month(.defaultDigits)) } }
                            .frame(height: 190)
                        } else {
                            Text("体重を2回以上記録するとグラフになります").font(.footnote).foregroundStyle(.secondary)
                        }
                        HStack {
                            Metric(value: g.weights.last.map { Say.g($0.g) } ?? "—", label: "いま")
                            Metric(value: Scale.drift(g.weights).map { ($0 >= 0 ? "+" : "−") + Say.pct(abs($0)) } ?? "—", label: "2週間の変化")
                            Metric(value: pts.isEmpty ? "—" : Say.g(pts.map(\.g).reduce(0, +) / Double(pts.count)), label: "3か月の平均")
                        }
                    } header: {
                        Text("\(g.name)の体重（3か月）")
                    } footer: {
                        Text("2週間で5%へったら気をつけたい、10%なら動物病院へ。週に1回、同じ時間に量りましょう。")
                    }
                    .listRowBackground(Ink.sheet)

                    let rows = (g.weighIns ?? []).sorted { $0.at > $1.at }
                    Section("体重の記録") {
                        ForEach(rows) { w in
                            LabeledContent(Say.day(w.at), value: Say.g(w.grams))
                        }
                        .onDelete { idx in idx.map { rows[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Ink.sheet)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Ink.dusk.ignoresSafeArea())
            .navigationTitle("体重")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// 「ごはん」：2週の皿の中身（積み上げ）→ 1週間の割合 → 記録。
struct DietView: View {
    @Query(sort: \Glider.order) private var all: [Glider]
    @AppStorage(Chosen.key) private var chosen = ""
    var beat = Beat()

    private struct Part: Identifiable {
        var day: Date
        var name: String
        var amount: Int
        var id: String { "\(day.timeIntervalSince1970)-\(name)" }
    }

    var body: some View {
        let _ = beat.marks
        NavigationStack {
            List {
                if let g = Chosen.of(all, chosen) {
                    let today = When.start(Date())
                    let days = (0..<14).reversed().map { When.add(-$0, today) }
                    let dishes = g.dishes
                    let parts: [Part] = days.flatMap { d -> [Part] in
                        let ds = dishes.filter { When.same($0.at, d) }
                        return [("果物", ds.map(\.fruit)), ("野菜", ds.map(\.veggie)), ("たんぱく質", ds.map(\.protein)), ("ネクター", ds.map(\.nectar))]
                            .map { Part(day: d, name: $0.0, amount: $0.1.reduce(0, +)) }
                    }
                    Section {
                        GliderSwitch(all: all, chosen: $chosen)
                        Chart {
                            ForEach(parts) { p in
                                BarMark(x: .value("日", p.day, unit: .day), y: .value("量", p.amount))
                                    .foregroundStyle(by: .value("中身", p.name))
                            }
                            ForEach(days.filter { d in dishes.contains { When.same($0.at, d) && $0.calcium } }, id: \.self) { d in
                                PointMark(x: .value("日", d, unit: .day), y: .value("量", -1))
                                    .symbol { Image(systemName: "c.circle.fill").font(.caption2).foregroundStyle(Ink.moon) }
                            }
                        }
                        .chartForegroundStyleScale(["果物": Ink.berry, "野菜": Ink.sprout, "たんぱく質": Ink.bug, "ネクター": Ink.glow])
                        .chartYScale(domain: -1.6...Double(max(10, parts.map(\.amount).max() ?? 0) + 1))
                        .chartYAxis { AxisMarks(values: [0, 5, 10]) }
                        .chartXAxis { AxisMarks(values: .stride(by: .day, count: 2)) { _ in AxisValueLabel(format: .dateTime.day()) } }
                        .frame(height: 200)
                        if let m = Diet.mix(dishes, now: Date()) {
                            HStack {
                                Metric(value: Say.pct(m.fruit * 100), label: "果物", color: Ink.berry)
                                Metric(value: Say.pct(m.veggie * 100), label: "野菜", color: Ink.sprout)
                                Metric(value: Say.pct(m.protein * 100), label: "たんぱく質", color: Ink.bug)
                                Metric(value: Say.pct(m.nectar * 100), label: "ネクター", color: Ink.glow)
                            }
                        }
                    } header: {
                        Text("\(g.name)の夜ごはん（2週）")
                    } footer: {
                        Text("下の数字はこの1週間の割合。Ⓒはカルシウムをかけた日です。果物とネクターで半分をこえないように。")
                    }
                    .listRowBackground(Ink.sheet)

                    let rows = (g.plates ?? []).sorted { $0.at > $1.at }.prefix(60)
                    Section("ごはんの記録") {
                        ForEach(Array(rows)) { p in
                            HStack {
                                Text(Say.day(p.at)).foregroundStyle(Ink.text)
                                Spacer()
                                Text("果\(p.fruit) 野\(p.veggie) た\(p.protein) ネ\(p.nectar)").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                                if p.calcium { Image(systemName: "c.circle.fill").foregroundStyle(Ink.moon).font(.caption) }
                                if p.left != .none { Text(p.left.label).font(.caption).foregroundStyle(Ink.glow) }
                            }
                        }
                        .onDelete { idx in let a = Array(rows); idx.map { a[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Ink.sheet)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Ink.dusk.ignoresSafeArea())
            .navigationTitle("ごはん")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// 「ようす」：2週 × 鳴き声・動き・毛 → ふれあいの時間 → 室温の記録。
struct NightView: View {
    @Query(sort: \Glider.order) private var all: [Glider]
    @AppStorage(Chosen.key) private var chosen = ""
    var beat = Beat()

    var body: some View {
        let _ = beat.marks
        NavigationStack {
            List {
                if let g = Chosen.of(all, chosen) {
                    let today = When.start(Date())
                    let days = (0..<14).reversed().map { When.add(-$0, today) }
                    Section {
                        GliderSwitch(all: all, chosen: $chosen)
                        EveningGrid(days: days, evenings: g.evenings)
                    } header: {
                        Text("\(g.name)の夜のようす（2週）")
                    } footer: {
                        Text("藍色はふだんどおり、黄色は気にかけたい、赤は急いだほうがいいようす。毛をかじる（自咬）は早めの相談を。")
                    }
                    .listRowBackground(Ink.sheet)

                    Section {
                        Chart {
                            ForEach(days, id: \.self) { d in
                                BarMark(x: .value("日", d, unit: .day), y: .value("分", g.hugs.filter { When.same($0.at, d) }.map(\.minutes).reduce(0, +)))
                                    .foregroundStyle(Ink.berry.gradient).cornerRadius(3)
                            }
                        }
                        .chartXAxis { AxisMarks(values: .stride(by: .day, count: 2)) { _ in AxisValueLabel(format: .dateTime.day()) } }
                        .frame(height: 130)
                    } header: {
                        Text("ふれあい（2週）")
                    }
                    .listRowBackground(Ink.sheet)

                    let rooms = (g.rooms ?? []).sorted { $0.at > $1.at }.prefix(30)
                    Section("室温の記録") {
                        ForEach(Array(rooms)) { r in
                            LabeledContent("\(Say.day(r.at)) \(Say.clock(r.at))") {
                                Text(Say.c(r.celsius)).monospacedDigit().foregroundStyle(Room.comfy.contains(r.celsius) ? .secondary : Ink.glow)
                            }
                        }
                        .onDelete { idx in let a = Array(rooms); idx.map { a[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Ink.sheet)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Ink.dusk.ignoresSafeArea())
            .navigationTitle("夜のようす")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct EveningGrid: View {
    let days: [Date]
    let evenings: [Evening]

    var body: some View {
        let rows: [(String, (Evening) -> Int?)] = [("鳴き声", { $0.voice?.level }), ("動き", { $0.pace?.level }), ("毛", { $0.fur?.level })]
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 3) {
                Text("").frame(width: 44)
                ForEach(days, id: \.self) { d in
                    Text("\(When.cal.component(.day, from: d))").font(.system(size: 9).monospacedDigit()).foregroundStyle(.secondary).frame(maxWidth: .infinity)
                }
            }
            ForEach(rows, id: \.0) { title, f in
                HStack(spacing: 3) {
                    Text(title).font(.caption).foregroundStyle(Ink.text).frame(width: 44, alignment: .leading)
                    ForEach(days, id: \.self) { d in
                        let e = evenings.first { When.same($0.day, d) }
                        Circle().fill(Ink.level(e.flatMap(f))).frame(maxWidth: .infinity).frame(height: 18)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}
