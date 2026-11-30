import Charts
import SwiftData
import SwiftUI

/// 「湿度」：2週の湿度と温度のグラフ → 記録。
struct ClimateView: View {
    @Query(sort: \Habitat.rank) private var homes: [Habitat]
    @AppStorage(Current.key) private var current = ""
    var pulse = Pulse()

    var body: some View {
        let _ = pulse.sum
        NavigationStack {
            List {
                if let h = Current.of(homes, current) {
                    let from = Days.plus(-13, Days.floor(Date()))
                    let end = Days.plus(1, Days.floor(Date()))
                    let marks = h.airMarks.filter { $0.at >= from }
                    Section {
                        HabitatSwitch(homes: homes, current: $current)
                        if marks.count >= 2 {
                            Chart {
                                RectangleMark(xStart: .value("から", from), xEnd: .value("まで", end),
                                              yStart: .value("下", Air.humids.lowerBound), yEnd: .value("上", Air.humids.upperBound))
                                    .foregroundStyle(Palette.mist.opacity(0.14))
                                ForEach(marks, id: \.at) { m in
                                    LineMark(x: .value("日", m.at), y: .value("%", m.humid)).foregroundStyle(Palette.mist).interpolationMethod(.monotone)
                                    PointMark(x: .value("日", m.at), y: .value("%", m.humid))
                                        .foregroundStyle(m.humid < 60 ? Palette.danger : Palette.mist).symbolSize(18)
                                }
                            }
                            .chartYScale(domain: 40...100)
                            .chartXAxis { AxisMarks(values: .stride(by: .day, count: 2)) { _ in AxisValueLabel(format: .dateTime.day()) } }
                            .frame(height: 160)
                        } else {
                            Text("2回以上記録するとグラフになります").font(.footnote).foregroundStyle(.secondary)
                        }
                    } header: {
                        Text("湿度（2週）")
                    } footer: {
                        Text("帯が目安の 70〜80%。60% を下まわると、エラが乾いて息がしにくくなります。")
                    }
                    .listRowBackground(Palette.card)

                    if marks.count >= 2 {
                        Section {
                            Chart {
                                RectangleMark(xStart: .value("から", from), xEnd: .value("まで", end),
                                              yStart: .value("下", Air.temps.lowerBound), yEnd: .value("上", Air.temps.upperBound))
                                    .foregroundStyle(Palette.coral.opacity(0.12))
                                ForEach(marks, id: \.at) { m in
                                    LineMark(x: .value("日", m.at), y: .value("℃", m.temp)).foregroundStyle(Palette.coral).interpolationMethod(.monotone)
                                }
                            }
                            .chartYScale(domain: 16...34)
                            .chartXAxis { AxisMarks(values: .stride(by: .day, count: 2)) { _ in AxisValueLabel(format: .dateTime.day()) } }
                            .frame(height: 130)
                        } header: {
                            Text("温度（2週）")
                        } footer: {
                            Text("帯が目安の 24〜28℃。")
                        }
                        .listRowBackground(Palette.card)
                    }

                    let rows = (h.airs ?? []).sorted { $0.at > $1.at }.prefix(60)
                    Section("記録") {
                        ForEach(Array(rows)) { a in
                            LabeledContent("\(Fmt.day(a.at)) \(Fmt.hm(a.at))") {
                                Text("\(Fmt.deg(a.temp))・\(Fmt.pct(a.humid))").monospacedDigit()
                                    .foregroundStyle(a.humid < 60 ? Palette.danger : .secondary)
                            }
                        }
                        .onDelete { idx in let list = Array(rows); idx.map { list[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Palette.card)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.sand.ignoresSafeArea())
            .navigationTitle("湿度・温度")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// 「脱皮」：半年の脱皮の帯（1匹1行）→ 1匹ずつの記録。
struct MoltView: View {
    @Query(sort: \Habitat.rank) private var homes: [Habitat]
    @AppStorage(Current.key) private var current = ""
    var pulse = Pulse()

    var body: some View {
        let _ = pulse.sum
        NavigationStack {
            List {
                if let h = Current.of(homes, current) {
                    let now = Date()
                    let from = Days.plus(-179, Days.floor(now))
                    Section {
                        HabitatSwitch(homes: homes, current: $current)
                        Chart {
                            ForEach(h.members) { y in
                                ForEach(y.digMarks.filter { ($0.up ?? now) >= from }, id: \.down) { d in
                                    BarMark(xStart: .value("潜った", max(d.down, from)), xEnd: .value("出た", d.up ?? now), y: .value("名前", y.name))
                                        .foregroundStyle(d.up == nil ? Palette.ochre : Palette.sea.opacity(0.7))
                                        .cornerRadius(4)
                                }
                                ForEach(y.shellDays.filter { $0 >= from }, id: \.self) { s in
                                    PointMark(x: .value("引っ越し", s), y: .value("名前", y.name))
                                        .symbol(.diamond).symbolSize(40).foregroundStyle(Palette.coral)
                                }
                            }
                        }
                        .chartXScale(domain: from...Days.plus(1, Days.floor(now)))
                        .chartXAxis { AxisMarks(values: .stride(by: .month)) { _ in AxisValueLabel(format: .dateTime.month(.defaultDigits)) } }
                        .frame(height: CGFloat(max(2, h.members.count)) * 44 + 30)
                    } header: {
                        Text("脱皮と引っ越し（半年）")
                    } footer: {
                        Text("青い帯が潜っていた期間、黄色はいま潜っている子。◆は貝殻の引っ越しです。")
                    }
                    .listRowBackground(Palette.card)

                    ForEach(h.members) { y in
                        let spans = Crab.spans(y.digMarks)
                        Section {
                            HStack {
                                YadoFace(yado: y, size: 34)
                                Num(value: Crab.buried(y.digMarks, now: now).map { "\($0)日目" } ?? "—", note: "いまの脱皮", color: Palette.ochre)
                                Num(value: spans.isEmpty ? "—" : "\(spans.reduce(0, +) / spans.count)日", note: "これまでの平均")
                                Num(value: "\(y.shellDays.count)回", note: "引っ越し")
                            }
                            let digs = (y.digs ?? []).sorted { $0.down > $1.down }
                            ForEach(digs) { d in
                                LabeledContent(Fmt.day(d.down)) {
                                    Text(d.up.map { "〜 \(Fmt.day($0))（\(Days.count(d.down, $0))日）" } ?? "潜っている").font(.subheadline)
                                }
                            }
                            .onDelete { idx in idx.map { digs[$0] }.forEach { $0.modelContext?.delete($0) } }
                        } header: {
                            Text(y.name)
                        }
                        .listRowBackground(Palette.card)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.sand.ignoresSafeArea())
            .navigationTitle("脱皮")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// 「ごはん」：3週 × 種類の表 → ごはんと水皿の記録。
struct FoodLogView: View {
    @Query(sort: \Habitat.rank) private var homes: [Habitat]
    @AppStorage(Current.key) private var current = ""
    var pulse = Pulse()

    var body: some View {
        let _ = pulse.sum
        NavigationStack {
            List {
                if let h = Current.of(homes, current) {
                    Section {
                        HabitatSwitch(homes: homes, current: $current)
                        MenuGrid(marks: h.snackMarks)
                    } header: {
                        Text("ごはん（3週）")
                    } footer: {
                        Text("いろいろな色が並んでいるほど、かたよりのないごはんです。")
                    }
                    .listRowBackground(Palette.card)

                    let snacks = (h.snacks ?? []).sorted { $0.at > $1.at }.prefix(60)
                    Section("ごはんの記録") {
                        ForEach(Array(snacks)) { s in
                            HStack {
                                Text("\(Fmt.day(s.at)) \(Fmt.hm(s.at))").foregroundStyle(Palette.ink)
                                Spacer()
                                Text(s.menu.label).font(.caption.bold()).foregroundStyle(Palette.of(s.menu))
                                    .padding(.horizontal, 8).padding(.vertical, 3)
                                    .background(Palette.of(s.menu).opacity(0.13), in: Capsule())
                            }
                        }
                        .onDelete { idx in let list = Array(snacks); idx.map { list[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Palette.card)

                    let dishes = (h.dishes ?? []).sorted { $0.at > $1.at }.prefix(40)
                    Section("水皿の記録") {
                        ForEach(Array(dishes)) { d in
                            LabeledContent("\(Fmt.day(d.at)) \(Fmt.hm(d.at))", value: d.which.label)
                        }
                        .onDelete { idx in let list = Array(dishes); idx.map { list[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Palette.card)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.sand.ignoresSafeArea())
            .navigationTitle("ごはん・水皿")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// 種類（行）× 3週（列）の点。
struct MenuGrid: View {
    let marks: [SnackMark]

    var body: some View {
        let today = Days.floor(Date())
        let days = (0..<21).reversed().map { Days.plus(-$0, today) }
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Bite.allCases) { b in
                HStack(spacing: 2) {
                    Text(b.label).font(.caption2).foregroundStyle(Palette.ink).frame(width: 66, alignment: .leading).lineLimit(1).minimumScaleFactor(0.7)
                    ForEach(days, id: \.self) { d in
                        let hit = marks.contains { $0.menu == b && Days.same($0.at, d) }
                        Circle().fill(hit ? Palette.of(b) : Color.secondary.opacity(0.1)).frame(maxWidth: .infinity).frame(height: 10)
                    }
                }
            }
            HStack(spacing: 2) {
                Text("").frame(width: 66)
                ForEach(Array(days.enumerated()), id: \.offset) { i, d in
                    Text(i % 3 == 2 ? "\(Days.cal.component(.day, from: d))" : "").font(.system(size: 8).monospacedDigit())
                        .foregroundStyle(.secondary).frame(maxWidth: .infinity)
                }
            }
        }
        .padding(.vertical, 4)
    }
}
