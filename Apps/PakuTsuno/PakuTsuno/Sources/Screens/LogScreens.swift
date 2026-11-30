import Charts
import SwiftData
import SwiftUI

/// 「体重」：体重のグラフ（15g・100g の区切り）→ 記録。
struct WeightScreen: View {
    @Query(sort: \Frog.slot) private var frogs: [Frog]
    @AppStorage(Focus.key) private var focus = ""
    var watch = Watch()

    var body: some View {
        let _ = watch.counts
        NavigationStack {
            List {
                if let f = Focus.of(frogs, focus) {
                    let pts = f.grams
                    Section {
                        FrogBar(frogs: frogs, focus: $focus)
                        if pts.count >= 2 {
                            let top = max(30, (pts.map(\.g).max() ?? 0) * 1.15)
                            Chart {
                                ForEach([15.0, 100.0].filter { $0 < top }, id: \.self) { y in
                                    RuleMark(y: .value("区切り", y))
                                        .foregroundStyle(Swatch.belly.opacity(0.5))
                                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                                        .annotation(position: .top, alignment: .leading) {
                                            Text(y == 15 ? "ヤング 15g" : "アダルト 100g").font(.caption2).foregroundStyle(.secondary)
                                        }
                                }
                                ForEach(pts, id: \.at) { p in
                                    AreaMark(x: .value("日", p.at), y: .value("g", p.g)).foregroundStyle(Swatch.leaf.opacity(0.12))
                                    LineMark(x: .value("日", p.at), y: .value("g", p.g)).foregroundStyle(Swatch.leaf)
                                    PointMark(x: .value("日", p.at), y: .value("g", p.g)).foregroundStyle(Swatch.leaf)
                                }
                                ForEach(f.napSpans, id: \.from) { n in
                                    RectangleMark(xStart: .value("休眠", n.from), xEnd: .value("起きた", n.to ?? Date()))
                                        .foregroundStyle(Swatch.mud.opacity(0.12))
                                }
                            }
                            .chartYScale(domain: 0...top)
                            .chartXAxis { AxisMarks(values: .stride(by: .month)) { _ in AxisValueLabel(format: .dateTime.month(.defaultDigits)) } }
                            .frame(height: 200)
                        } else {
                            Text("体重を2回以上記録するとグラフになります").font(.footnote).foregroundStyle(.secondary)
                        }
                        HStack {
                            Big(text: f.lastGrams.map { Fmt.g($0) } ?? "—", sub: "いま")
                            Big(text: Weight.change(pts, now: Date()).map { ($0 >= 0 ? "+" : "−") + Fmt.pct(abs($0)) } ?? "—", sub: "1か月の変化", color: Swatch.leaf)
                            Big(text: f.phase.label, sub: f.phase.range)
                        }
                    } header: {
                        Text("\(f.name)の体重")
                    } footer: {
                        Text("点線は育ちの区切り。茶色の帯は休眠していた期間です。休眠中でも1割をこえて減るときは気をつけて。")
                    }
                    .listRowBackground(Swatch.panel)

                    let rows = (f.weighs ?? []).sorted { $0.at > $1.at }
                    Section("体重の記録") {
                        ForEach(rows) { w in
                            LabeledContent(Fmt.date(w.at), value: Fmt.g(w.grams))
                        }
                        .onDelete { idx in idx.map { rows[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Swatch.panel)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Swatch.ground.ignoresSafeArea())
            .navigationTitle("体重")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// 「ごはん」：8週の週ごとの回数（食べた・食べない・吐き戻し）→ 記録。
struct MealScreen: View {
    @Query(sort: \Frog.slot) private var frogs: [Frog]
    @AppStorage(Focus.key) private var focus = ""
    var watch = Watch()

    var body: some View {
        let _ = watch.counts
        NavigationStack {
            List {
                if let f = Focus.of(frogs, focus) {
                    let bites = f.bites
                    let today = Cal.dawn(Date())
                    Section {
                        FrogBar(frogs: frogs, focus: $focus)
                        Chart {
                            ForEach(0..<8, id: \.self) { w in
                                let start = Cal.move(-(7 * (7 - w) + 6), today)
                                let end = Cal.move(-(7 * (7 - w)) + 1, today)
                                let inWeek = bites.filter { $0.at >= start && $0.at < end }
                                ForEach(End.allCases) { e in
                                    BarMark(x: .value("週", start, unit: .weekOfYear), y: .value("回", inWeek.filter { $0.end == e }.count))
                                        .foregroundStyle(by: .value("結果", e.label))
                                }
                            }
                        }
                        .chartForegroundStyleScale(["食べた": Swatch.leaf, "食べない": Swatch.belly, "吐き戻した": Swatch.red])
                        .chartXAxis { AxisMarks(values: .stride(by: .weekOfYear, count: 2)) { _ in AxisValueLabel(format: .dateTime.month(.defaultDigits).day()) } }
                        .frame(height: 180)
                        HStack {
                            Big(text: Fmt.until(Feeding.next(bites, phase: f.phase, now: Date())), sub: "次のごはん", color: Swatch.belly)
                            Big(text: "\(f.phase.every)日", sub: "\(f.phase.label)の間隔")
                            Big(text: "\(bites.filter { $0.end == .vomit && Cal.diff($0.at, today) < 56 }.count)回", sub: "8週の吐き戻し")
                        }
                    } header: {
                        Text("\(f.name)のごはん（8週）")
                    } footer: {
                        Text("1本が1週間。吐き戻しが続くときは、エサを小さくして温度を確かめましょう。")
                    }
                    .listRowBackground(Swatch.panel)

                    let rows = (f.meals ?? []).sorted { $0.at > $1.at }.prefix(80)
                    Section("ごはんの記録") {
                        ForEach(Array(rows)) { m in
                            HStack {
                                Text("\(Fmt.date(m.at)) \(Fmt.time(m.at))").foregroundStyle(Swatch.ink)
                                Spacer()
                                Text(m.prey.label).font(.caption).foregroundStyle(.secondary)
                                Text(m.end.label).font(.caption.bold()).foregroundStyle(Swatch.of(m.end))
                                    .padding(.horizontal, 8).padding(.vertical, 3)
                                    .background(Swatch.of(m.end).opacity(0.13), in: Capsule())
                            }
                        }
                        .onDelete { idx in let a = Array(rows); idx.map { a[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Swatch.panel)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Swatch.ground.ignoresSafeArea())
            .navigationTitle("ごはん")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// 「床・温度」：2週の温度と床材の水換え → 脱皮・休眠 → 記録。
struct HomeScreen: View {
    @Query(sort: \Frog.slot) private var frogs: [Frog]
    @AppStorage(Focus.key) private var focus = ""
    var watch = Watch()

    var body: some View {
        let _ = watch.counts
        NavigationStack {
            List {
                if let f = Focus.of(frogs, focus) {
                    let from = Cal.move(-13, Cal.dawn(Date()))
                    let temps = f.temps.filter { $0.at >= from }
                    let wets = f.wetDays.filter { $0 >= from }
                    Section {
                        FrogBar(frogs: frogs, focus: $focus)
                        if temps.count >= 2 {
                            Chart {
                                RectangleMark(xStart: .value("から", from), xEnd: .value("まで", Cal.move(1, Cal.dawn(Date()))),
                                              yStart: .value("下", Warmth.comfy.lowerBound), yEnd: .value("上", Warmth.comfy.upperBound))
                                    .foregroundStyle(Swatch.belly.opacity(0.13))
                                ForEach(temps, id: \.at) { t in
                                    LineMark(x: .value("日", t.at), y: .value("℃", t.c)).foregroundStyle(Swatch.leaf).interpolationMethod(.monotone)
                                }
                                ForEach(wets, id: \.self) { d in
                                    PointMark(x: .value("水換え", d), y: .value("℃", 19.5))
                                        .symbol { Image(systemName: "drop.fill").font(.caption2).foregroundStyle(Swatch.water) }
                                }
                            }
                            .chartYScale(domain: 18...32)
                            .chartXAxis { AxisMarks(values: .stride(by: .day, count: 2)) { _ in AxisValueLabel(format: .dateTime.day()) } }
                            .frame(height: 180)
                        } else {
                            Text("温度を2回以上記録するとグラフになります").font(.footnote).foregroundStyle(.secondary)
                        }
                    } header: {
                        Text("温度と床材（2週）")
                    } footer: {
                        Text("黄色の帯が目安の 25〜28℃。しずくは床材の水をかえた日（\(f.bedding.label)は\(f.bedding.every == 1 ? "毎日" : "\(f.bedding.every)日ごと")）。")
                    }
                    .listRowBackground(Swatch.panel)

                    Section("脱皮・休眠") {
                        ForEach((f.sheds ?? []).sorted { $0.at > $1.at }.prefix(10)) { s in
                            LabeledContent(Fmt.date(s.at), value: "脱皮")
                        }
                        ForEach((f.naps ?? []).sorted { $0.from > $1.from }) { n in
                            LabeledContent(Fmt.date(n.from)) {
                                Text(n.to.map { "休眠 〜 \(Fmt.date($0))（\(Cal.diff(n.from, $0))日）" } ?? "休眠中").font(.subheadline)
                            }
                        }
                    }
                    .listRowBackground(Swatch.panel)

                    let rows = (f.heats ?? []).sorted { $0.at > $1.at }.prefix(40)
                    Section("温度の記録") {
                        ForEach(Array(rows)) { h in
                            LabeledContent("\(Fmt.date(h.at)) \(Fmt.time(h.at))") {
                                Text(Fmt.c(h.celsius)).monospacedDigit().foregroundStyle(Warmth.comfy.contains(h.celsius) ? .secondary : Swatch.belly)
                            }
                        }
                        .onDelete { idx in let a = Array(rows); idx.map { a[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Swatch.panel)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Swatch.ground.ignoresSafeArea())
            .navigationTitle("床・温度")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
