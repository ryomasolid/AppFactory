import Charts
import SwiftData
import SwiftUI

/// 「ビタミンC」：2週の1日の量（もとごとに積み上げ・目安の線）→ 1週間のまとめ → よくあげた野菜 → 記録。
struct VitaminView: View {
    @Query(sort: \Cavy.order) private var herd: [Cavy]
    @AppStorage(Focus.key) private var focus = ""
    var pulse = Pulse()

    private struct Bar: Identifiable {
        var day: Date
        var source: Source
        var mg: Double
        var id: String { "\(day.timeIntervalSince1970)-\(source.rawValue)" }
    }

    var body: some View {
        let _ = pulse.counts
        NavigationStack {
            List {
                if let c = Focus.pick(herd, focus) {
                    let now = Date()
                    let days = Day.last(14, now)
                    let doses = c.doses
                    let need = c.need
                    let bars: [Bar] = days.flatMap { d in
                        Source.allCases.map { s in
                            Bar(day: d, source: s, mg: doses.filter { Day.same($0.at, d) && $0.source == s }.map(\.mg).reduce(0, +))
                        }
                    }
                    let top = max(need * 1.6, days.map { Vita.total(doses, on: $0) }.max() ?? 0)
                    Section {
                        HerdPicker(herd: herd, focus: $focus)
                        Chart {
                            ForEach(bars) { b in
                                BarMark(x: .value("日", b.day, unit: .day), y: .value("mg", b.mg))
                                    .foregroundStyle(by: .value("もと", b.source.label))
                            }
                            RuleMark(y: .value("目安", need))
                                .foregroundStyle(Tone.citrus)
                                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                                .annotation(position: .top, alignment: .leading) {
                                    Text("目安 \(Fmt.mg(need))").font(.caption2.bold()).foregroundStyle(Tone.citrus)
                                }
                        }
                        .chartForegroundStyleScale([Source.veggie.label: Tone.leaf, Source.pellet.label: Tone.pellet, Source.tablet.label: Tone.tablet])
                        .chartYScale(domain: 0...top)
                        .chartXAxis { AxisMarks(values: .stride(by: .day, count: 2)) { _ in AxisValueLabel(format: .dateTime.day()) } }
                        .frame(height: 210)
                        HStack {
                            Stat(value: Vita.average(doses, now: now).map(Fmt.mg) ?? "—", caption: "1週間の平均")
                            Stat(value: Fmt.mg(need), caption: c.boost ? "1日の目安（多め）" : "1日の目安", color: Tone.citrus)
                            Stat(value: "\(Vita.metDays(doses, need: need, now: now))/7日", caption: "目安に届いた日")
                        }
                    } header: {
                        Text("\(c.name)のビタミンC（2週）")
                    } footer: {
                        Text("モルモットはビタミンCを体の中で作れず、ためておけません。毎日の野菜とペレットでとりましょう。")
                    }
                    .listRowBackground(Tone.card)

                    let week = doses.filter { Day.between($0.at, now) < 7 && $0.food != nil }
                    let byFood = Dictionary(grouping: week) { $0.food! }.map { (food: $0.key, mg: $0.value.map(\.mg).reduce(0, +)) }.sorted { $0.mg > $1.mg }
                    if !byFood.isEmpty {
                        Section("この1週間の野菜・果物") {
                            ForEach(byFood.prefix(5), id: \.food) { row in
                                LabeledContent(row.food.label) {
                                    Text(Fmt.mg(row.mg)).monospacedDigit().foregroundStyle(row.food.sweet ? Tone.caution : .secondary)
                                }
                            }
                        }
                        .listRowBackground(Tone.card)
                    }

                    let rows = (c.servings ?? []).sorted { $0.at > $1.at }.prefix(80)
                    Section("あげた記録") {
                        ForEach(Array(rows)) { s in
                            HStack {
                                Circle().fill(Tone.of(s.source)).frame(width: 8, height: 8)
                                Text("\(Fmt.date(s.at)) \(Fmt.time(s.at))").font(.subheadline).foregroundStyle(Tone.ink)
                                Text(s.caption).font(.caption).foregroundStyle(.secondary)
                                Spacer()
                                Text(Fmt.mg(s.mg)).font(.subheadline.monospacedDigit())
                            }
                        }
                        .onDelete { idx in let a = Array(rows); idx.map { a[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Tone.card)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Tone.straw.ignoresSafeArea())
            .navigationTitle("ビタミンC")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// 「体重」：3か月のグラフ → 記録。
struct WeighView: View {
    @Query(sort: \Cavy.order) private var herd: [Cavy]
    @AppStorage(Focus.key) private var focus = ""
    var pulse = Pulse()

    var body: some View {
        let _ = pulse.counts
        NavigationStack {
            List {
                if let c = Focus.pick(herd, focus) {
                    let from = Day.shift(-90, Day.top(Date()))
                    let pts = c.grams.filter { $0.at >= from }
                    Section {
                        HerdPicker(herd: herd, focus: $focus)
                        if pts.count >= 2 {
                            let lo = (pts.map(\.value).min() ?? 800) - 60
                            let hi = (pts.map(\.value).max() ?? 1100) + 60
                            Chart {
                                ForEach(pts, id: \.at) { p in
                                    AreaMark(x: .value("日", p.at), yStart: .value("g", lo), yEnd: .value("g", p.value))
                                        .foregroundStyle(Tone.leaf.opacity(0.12)).interpolationMethod(.monotone)
                                    LineMark(x: .value("日", p.at), y: .value("g", p.value)).foregroundStyle(Tone.leaf).interpolationMethod(.monotone)
                                    PointMark(x: .value("日", p.at), y: .value("g", p.value)).foregroundStyle(Tone.leaf).symbolSize(24)
                                }
                            }
                            .chartYScale(domain: lo...hi)
                            .chartXAxis { AxisMarks(values: .stride(by: .month)) { _ in AxisValueLabel(format: .dateTime.month(.defaultDigits)) } }
                            .frame(height: 200)
                        } else {
                            Text("体重を2回以上記録するとグラフになります").font(.footnote).foregroundStyle(.secondary)
                        }
                        HStack {
                            Stat(value: c.grams.last.map { Fmt.g($0.value) } ?? "—", caption: "いま")
                            Stat(value: Heft.change(c.grams).map { ($0 >= 0 ? "+" : "−") + Fmt.pct(abs($0)) } ?? "—", caption: "2週間の変化")
                            Stat(value: pts.isEmpty ? "—" : Fmt.g((pts.map(\.value).reduce(0, +) / Double(pts.count)).rounded()), caption: "3か月の平均")
                        }
                    } header: {
                        Text("\(c.name)の体重（3か月）")
                    } footer: {
                        Text("具合が悪くても隠す動物なので、体重がいちばん早いサインです。2週間で5%へったら注意、10%なら動物病院へ。")
                    }
                    .listRowBackground(Tone.card)

                    let rows = (c.bodyChecks ?? []).sorted { $0.at > $1.at }
                    Section("体重の記録") {
                        ForEach(rows) { w in
                            LabeledContent(Fmt.date(w.at), value: Fmt.g(w.grams))
                        }
                        .onDelete { idx in idx.map { rows[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Tone.card)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Tone.straw.ignoresSafeArea())
            .navigationTitle("体重")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// 「ようす」：2週 × 牧草・食べ方・毛と皮膚・動き → 部屋の温度と湿度。
struct LookView: View {
    @Query(sort: \Cavy.order) private var herd: [Cavy]
    @AppStorage(Focus.key) private var focus = ""
    var pulse = Pulse()

    var body: some View {
        let _ = pulse.counts
        NavigationStack {
            List {
                if let c = Focus.pick(herd, focus) {
                    let days = Day.last(14, Date())
                    Section {
                        HerdPicker(herd: herd, focus: $focus)
                        LookGrid(days: days, looks: c.days)
                    } header: {
                        Text("\(c.name)のようす（2週）")
                    } footer: {
                        Text("緑はふだんどおり、黄色は気にかけたい、赤は急いだほうがいいようす。よだれと足をかばうようすは早めの受診を。")
                    }
                    .listRowBackground(Tone.card)

                    let airs = c.airs.filter { $0.at >= Day.shift(-13, Day.top(Date())) }
                    if airs.count >= 2 {
                        Section {
                            Chart {
                                RectangleMark(yStart: .value("℃", Room.comfy.lowerBound), yEnd: .value("℃", Room.comfy.upperBound))
                                    .foregroundStyle(Tone.leaf.opacity(0.08))
                                ForEach(airs, id: \.at) { a in
                                    LineMark(x: .value("日", a.at), y: .value("℃", a.temp)).foregroundStyle(Tone.citrus)
                                }
                            }
                            .chartYScale(domain: 10...32)
                            .chartXAxis { AxisMarks(values: .stride(by: .day, count: 2)) { _ in AxisValueLabel(format: .dateTime.day()) } }
                            .frame(height: 140)
                        } header: {
                            Text("室温（2週）")
                        } footer: {
                            Text("うすい緑の帯が 18〜26℃ の目安です。")
                        }
                        .listRowBackground(Tone.card)
                    }

                    let rows = (c.climates ?? []).sorted { $0.at > $1.at }.prefix(40)
                    Section("部屋の記録") {
                        ForEach(Array(rows)) { r in
                            LabeledContent("\(Fmt.date(r.at)) \(Fmt.time(r.at))") {
                                HStack(spacing: 8) {
                                    Text(Fmt.c(r.celsius)).foregroundStyle(Room.comfy.contains(r.celsius) ? .secondary : Tone.caution)
                                    if let h = r.humidity { Text("\(Fmt.num(h))%").foregroundStyle(h > 70 ? Tone.caution : Tone.water) }
                                }
                                .monospacedDigit()
                            }
                        }
                        .onDelete { idx in let a = Array(rows); idx.map { a[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Tone.card)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Tone.straw.ignoresSafeArea())
            .navigationTitle("ようす")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct LookGrid: View {
    let days: [Date]
    let looks: [Look]

    var body: some View {
        let lines: [(String, (Look) -> Int?)] = [
            ("牧草", { $0.hay?.weight }), ("食べ方", { $0.mouth?.weight }), ("毛・皮膚", { $0.skin?.weight }), ("動き", { $0.gait?.weight }),
        ]
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 3) {
                Text("").frame(width: 50)
                ForEach(days, id: \.self) { d in
                    Text("\(Day.cal.component(.day, from: d))").font(.system(size: 9).monospacedDigit()).foregroundStyle(.secondary).frame(maxWidth: .infinity)
                }
            }
            ForEach(lines, id: \.0) { name, f in
                HStack(spacing: 3) {
                    Text(name).font(.caption).foregroundStyle(Tone.ink).frame(width: 50, alignment: .leading)
                    ForEach(days, id: \.self) { d in
                        let l = looks.first { Day.same($0.day, d) }
                        RoundedRectangle(cornerRadius: 4).fill(Tone.cell(l.flatMap(f))).frame(maxWidth: .infinity).frame(height: 18)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}
