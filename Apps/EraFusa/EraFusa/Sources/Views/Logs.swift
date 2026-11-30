import Charts
import SwiftData
import SwiftUI

/// 「水温」：2週の水温（15〜20℃の帯・22℃の線）→ 水換え・フン取り → 水温の記録。
struct TempView: View {
    @Query(sort: \Upa.position) private var all: [Upa]
    @AppStorage(Pick.key) private var chosen = ""
    var tick = Tick()

    var body: some View {
        let _ = tick.value
        NavigationStack {
            List {
                if let u = Pick.of(all, chosen) {
                    let from = Day.shift(-13, Day.top(Date()))
                    let pts = u.tempPoints.filter { $0.at >= from }
                    Section {
                        UpaSwitcher(all: all, chosen: $chosen)
                        if pts.count >= 2 {
                            let lo = min(10, (pts.map(\.celsius).min() ?? 10) - 1)
                            let hi = max(26, (pts.map(\.celsius).max() ?? 26) + 1)
                            Chart {
                                RectangleMark(xStart: .value("から", from), xEnd: .value("まで", Day.shift(1, Day.top(Date()))),
                                              yStart: .value("下", Temp.comfy.lowerBound), yEnd: .value("上", Temp.comfy.upperBound))
                                    .foregroundStyle(Tone.cool.opacity(0.13))
                                RuleMark(y: .value("暑い", Temp.hot))
                                    .foregroundStyle(Tone.red.opacity(0.5))
                                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                                ForEach(pts, id: \.at) { p in
                                    LineMark(x: .value("日", p.at), y: .value("℃", p.celsius)).foregroundStyle(Tone.cool).interpolationMethod(.monotone)
                                    PointMark(x: .value("日", p.at), y: .value("℃", p.celsius))
                                        .foregroundStyle(p.celsius > Temp.hot ? Tone.red : Tone.cool).symbolSize(16)
                                }
                            }
                            .chartYScale(domain: lo...hi)
                            .chartXAxis { AxisMarks(values: .stride(by: .day, count: 2)) { _ in AxisValueLabel(format: .dateTime.day()) } }
                            .frame(height: 190)
                        } else {
                            Text("水温を2回以上記録するとグラフになります").font(.footnote).foregroundStyle(.secondary)
                        }
                    } header: {
                        Text("\(u.name)の水温（2週）")
                    } footer: {
                        Text("青い帯が目安の 15〜20℃、赤い点線が 22℃。夏はこの線をこえない工夫を。")
                    }
                    .listRowBackground(Tone.sheet)

                    let refills = (u.refills ?? []).sorted { $0.at > $1.at }
                    Section("水換え（週1回）") {
                        if refills.isEmpty { Text("「きょう」の「水をかえた」から記録できます").font(.footnote).foregroundStyle(.secondary) }
                        ForEach(refills) { r in
                            LabeledContent(Show.day(r.at), value: r.share.label)
                        }
                        .onDelete { idx in idx.map { refills[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Tone.sheet)

                    let scoops = (u.scoops ?? []).sorted { $0.at > $1.at }.prefix(30)
                    Section("フン取り（30日で\(u.scoopDays.filter { Day.between($0, Date()) < 30 }.count)回）") {
                        ForEach(Array(scoops)) { s in
                            Text(Show.day(s.at)).foregroundStyle(Tone.ink)
                        }
                        .onDelete { idx in let a = Array(scoops); idx.map { a[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Tone.sheet)

                    let rows = (u.readings ?? []).sorted { $0.at > $1.at }.prefix(60)
                    Section("水温の記録") {
                        ForEach(Array(rows)) { r in
                            LabeledContent("\(Show.day(r.at)) \(Show.time(r.at))") {
                                Text(Show.c(r.celsius)).monospacedDigit()
                                    .foregroundStyle(r.celsius > Temp.hot ? Tone.red : Temp.comfy.contains(r.celsius) ? .secondary : Tone.amber)
                            }
                        }
                        .onDelete { idx in let a = Array(rows); idx.map { a[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Tone.sheet)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Tone.paper.ignoresSafeArea())
            .navigationTitle("水温")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// 「ごはん」：4週のごはんカレンダー（食べた／食べなかった）→ 記録。
struct FoodView: View {
    @Query(sort: \Upa.position) private var all: [Upa]
    @AppStorage(Pick.key) private var chosen = ""
    var tick = Tick()

    var body: some View {
        let _ = tick.value
        NavigationStack {
            List {
                if let u = Pick.of(all, chosen) {
                    let pts = u.feedPoints
                    let now = Date()
                    Section {
                        UpaSwitcher(all: all, chosen: $chosen)
                        FeedCalendar(points: pts)
                        HStack {
                            let month = pts.filter { Day.between($0.at, now) < 28 }
                            Stat(big: "\(month.filter(\.ate).count)回", small: "4週で食べた")
                            Stat(big: "\(month.filter { !$0.ate }.count)回", small: "食べなかった", color: month.contains { !$0.ate } ? Tone.amber : Tone.ink)
                            Stat(big: Show.ahead(Meals.next(pts, stage: u.stage, now: now), now: now), small: "次のごはん", color: Tone.gill)
                        }
                    } header: {
                        Text("\(u.name)のごはん（4週）")
                    } footer: {
                        Text("桃色は食べた日、黄色の×は食べなかった日。\(u.stage.label)（\(u.stage.range)）は\(u.stage.every == 1 ? "毎日" : "\(u.stage.every)日に1回")が目安です。")
                    }
                    .listRowBackground(Tone.sheet)

                    let rows = (u.feedings ?? []).sorted { $0.at > $1.at }.prefix(90)
                    Section("ごはんの記録") {
                        ForEach(Array(rows)) { f in
                            HStack {
                                Text(Show.day(f.at)).foregroundStyle(Tone.ink)
                                Text(Show.time(f.at)).font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                                Spacer()
                                Text(f.food.label).font(.caption).foregroundStyle(.secondary)
                                Text(f.ate ? "食べた" : "食べなかった")
                                    .font(.caption.bold()).foregroundStyle(f.ate ? Tone.gill : Tone.amber)
                                    .padding(.horizontal, 8).padding(.vertical, 3)
                                    .background((f.ate ? Tone.gill : Tone.amber).opacity(0.13), in: Capsule())
                            }
                        }
                        .onDelete { idx in let a = Array(rows); idx.map { a[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Tone.sheet)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Tone.paper.ignoresSafeArea())
            .navigationTitle("ごはん")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// 4週 × 7日のマス。食べた日は桃色、食べなかった日は ×。
struct FeedCalendar: View {
    let points: [FeedPoint]

    var body: some View {
        let today = Day.top(Date())
        let days = (0..<28).reversed().map { Day.shift(-$0, today) }
        let marks = ["日", "月", "火", "水", "木", "金", "土"]
        let firstWeekday = Day.cal.component(.weekday, from: days[0]) - 1
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                ForEach(0..<7, id: \.self) { i in
                    Text(marks[(firstWeekday + i) % 7]).font(.caption2).foregroundStyle(.secondary).frame(maxWidth: .infinity)
                }
            }
            ForEach(0..<4, id: \.self) { w in
                HStack(spacing: 4) {
                    ForEach(0..<7, id: \.self) { i in
                        let d = days[w * 7 + i]
                        let that = points.filter { Day.same($0.at, d) }
                        let ate = that.contains(where: \.ate)
                        let refused = !that.isEmpty && !ate
                        ZStack {
                            RoundedRectangle(cornerRadius: 7)
                                .fill(ate ? Tone.gill.opacity(0.85) : refused ? Tone.amber.opacity(0.2) : Color.secondary.opacity(0.08))
                            if refused {
                                Image(systemName: "xmark").font(.caption2.bold()).foregroundStyle(Tone.amber)
                            } else {
                                Text("\(Day.cal.component(.day, from: d))").font(.caption2.monospacedDigit())
                                    .foregroundStyle(ate ? .white : .secondary)
                            }
                        }
                        .frame(height: 30)
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(Day.same(d, today) ? Tone.ink.opacity(0.5) : .clear, lineWidth: 1.5))
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}

/// 「エラ・体」：2週のチェック表 → 全長のグラフ → 記録。
struct BodyView: View {
    @Query(sort: \Upa.position) private var all: [Upa]
    @AppStorage(Pick.key) private var chosen = ""
    var tick = Tick()

    var body: some View {
        let _ = tick.value
        NavigationStack {
            List {
                if let u = Pick.of(all, chosen) {
                    Section {
                        UpaSwitcher(all: all, chosen: $chosen)
                        CheckTable(points: u.checkPoints)
                    } header: {
                        Text("\(u.name)のエラ・からだ（2週）")
                    } footer: {
                        Text("青緑はふだんどおり、黄色は気をつけたい、赤は急いだほうがいいようす。エラが細く縮むのは、水の汚れや暑さのサインです。")
                    }
                    .listRowBackground(Tone.sheet)

                    let lens = u.lengthPoints
                    Section {
                        if lens.count >= 2 {
                            Chart {
                                RuleMark(y: .value("おとな", 18))
                                    .foregroundStyle(Tone.gill.opacity(0.4))
                                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                                    .annotation(position: .top, alignment: .leading) { Text("おとな 18cm").font(.caption2).foregroundStyle(.secondary) }
                                ForEach(lens, id: \.at) { p in
                                    LineMark(x: .value("日", p.at), y: .value("cm", p.cm)).foregroundStyle(Tone.gill)
                                    PointMark(x: .value("日", p.at), y: .value("cm", p.cm)).foregroundStyle(Tone.gill)
                                }
                            }
                            .chartYScale(domain: 0...max(25, (lens.map(\.cm).max() ?? 0) + 2))
                            .chartXAxis { AxisMarks(values: .stride(by: .month)) { _ in AxisValueLabel(format: .dateTime.month(.defaultDigits)) } }
                            .frame(height: 170)
                        } else {
                            Text("全長を2回以上記録するとグラフになります").font(.footnote).foregroundStyle(.secondary)
                        }
                        HStack {
                            Stat(big: Show.cm(u.length), small: "いまの全長")
                            Stat(big: Growth.pace(lens).map { "+\(Show.cm($0))" } ?? "—", small: "30日あたり", color: Tone.gill)
                            Stat(big: u.stage.label, small: u.stage.range)
                        }
                    } header: {
                        Text("全長")
                    }
                    .listRowBackground(Tone.sheet)

                    let ms = (u.measures ?? []).sorted { $0.at > $1.at }
                    if !ms.isEmpty {
                        Section("全長の記録") {
                            ForEach(ms) { m in
                                LabeledContent(Show.day(m.at), value: Show.cm(m.cm))
                            }
                            .onDelete { idx in idx.map { ms[$0] }.forEach { $0.modelContext?.delete($0) } }
                        }
                        .listRowBackground(Tone.sheet)
                    }

                    let checks = (u.checks ?? []).sorted { $0.day > $1.day }
                    Section("チェックの記録") {
                        if checks.isEmpty { Text("「きょう」の「エラ・からだ」から記録できます").font(.footnote).foregroundStyle(.secondary) }
                        ForEach(checks) { c in
                            HStack {
                                Text(Show.day(c.day)).foregroundStyle(Tone.ink)
                                Spacer()
                                Text([c.gill?.label, c.hide?.label, c.move?.label].compactMap { $0 }.joined(separator: "・"))
                                    .font(.caption).foregroundStyle(c.point.level == 2 ? Tone.red : .secondary)
                            }
                        }
                        .onDelete { idx in idx.map { checks[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Tone.sheet)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Tone.paper.ignoresSafeArea())
            .navigationTitle("エラ・からだ")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// 2週 × エラ・からだ・ようす の表。
struct CheckTable: View {
    let points: [CheckPoint]

    var body: some View {
        let today = Day.top(Date())
        let days = (0..<14).reversed().map { Day.shift(-$0, today) }
        let rows: [(String, (CheckPoint) -> Int?)] = [("エラ", { $0.gill?.level }), ("からだ", { $0.hide?.level }), ("ようす", { $0.move?.level })]
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 3) {
                Text("").frame(width: 46)
                ForEach(days, id: \.self) { d in
                    Text("\(Day.cal.component(.day, from: d))").font(.system(size: 9).monospacedDigit()).foregroundStyle(.secondary).frame(maxWidth: .infinity)
                }
            }
            ForEach(rows, id: \.0) { title, f in
                HStack(spacing: 3) {
                    Text(title).font(.caption).foregroundStyle(Tone.ink).frame(width: 46, alignment: .leading)
                    ForEach(days, id: \.self) { d in
                        let p = points.first { Day.same($0.day, d) }
                        Capsule().fill(Tone.of(level: p.flatMap(f))).frame(height: 20).frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}
