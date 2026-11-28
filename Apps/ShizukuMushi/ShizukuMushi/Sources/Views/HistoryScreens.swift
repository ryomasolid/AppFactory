import Charts
import SwiftData
import SwiftUI

/// 「しずく」：2週の霧吹きの回数（飲むのを見た日に印）→ 記録。
struct WaterScreen: View {
    @Query(sort: \Chameleon.position) private var all: [Chameleon]
    @AppStorage(Selected.key) private var selected = ""
    var refresh = Refresh()

    var body: some View {
        let _ = refresh.token
        NavigationStack {
            List {
                if let c = Selected.find(all, selected) {
                    let today = Calendar.current.startOfDay(for: Date())
                    let days = (0..<14).reversed().map { Day.shift(-$0, today) }
                    let marks = c.mistTimes
                    Section {
                        ChamSwitch(all: all, selected: $selected)
                        Chart {
                            ForEach(days, id: \.self) { d in
                                BarMark(x: .value("日", d, unit: .day), y: .value("回", Hydration.mistsOn(d, marks)))
                                    .foregroundStyle(Leaf.drop.gradient)
                                    .cornerRadius(3)
                                if marks.contains(where: { $0.sawDrinking && Day.same($0.at, d) }) {
                                    PointMark(x: .value("日", d, unit: .day), y: .value("回", Double(Hydration.mistsOn(d, marks)) + 0.6))
                                        .symbol { Image(systemName: "eye.fill").font(.caption2).foregroundStyle(Leaf.green) }
                                }
                            }
                            RuleMark(y: .value("目安", c.species.mistsPerDay))
                                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                                .foregroundStyle(Leaf.ink.opacity(0.5))
                        }
                        .chartXAxis { AxisMarks(values: .stride(by: .day, count: 2)) { _ in AxisValueLabel(format: .dateTime.day()) } }
                        .chartYAxis { AxisMarks(values: .automatic(desiredCount: 4)) }
                        .frame(height: 180)
                    } header: {
                        Text("\(c.name)の霧吹き（2週）")
                    } footer: {
                        Text("点線が1日の目安（\(c.species.label)は\(c.species.mistsPerDay)回）。目のマークは飲むのを見た日です。")
                    }
                    .listRowBackground(Leaf.panel)

                    let rows = (c.mists ?? []).sorted { $0.at > $1.at }.prefix(80)
                    Section("記録") {
                        ForEach(Array(rows)) { m in
                            HStack {
                                Text(Fmt.day(m.at)).foregroundStyle(Leaf.ink)
                                Text(Fmt.time(m.at)).font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                                Spacer()
                                Text(m.method.label).font(.caption).foregroundStyle(.secondary)
                                if m.sawDrinking { Image(systemName: "eye.fill").foregroundStyle(Leaf.green) }
                            }
                        }
                        .onDelete { idx in let a = Array(rows); idx.map { a[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Leaf.panel)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Leaf.ground.ignoresSafeArea())
            .navigationTitle("しずく")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// 「ごはん」：ダスティングの間隔 → 4週のカレンダー → 記録。
struct FoodScreen: View {
    @Query(sort: \Chameleon.position) private var all: [Chameleon]
    @AppStorage(Selected.key) private var selected = ""
    var refresh = Refresh()

    var body: some View {
        let _ = refresh.token
        NavigationStack {
            List {
                if let c = Selected.find(all, selected) {
                    let now = Date()
                    let feeds = c.feedTimes
                    Section {
                        ChamSwitch(all: all, selected: $selected)
                        HStack {
                            Num(value: Dusting.daysSince(.calciumD3, feeds, now: now).map { "\($0)日前" } ?? "—", label: "D3入り", color: Leaf.amber)
                            Num(value: Dusting.daysSince(.vitamin, feeds, now: now).map { "\($0)日前" } ?? "—", label: "ビタミン", color: Leaf.violet)
                            Num(value: Dusting.next(feeds, now: now).short, label: "次にまぶすもの", color: Leaf.tint(Dusting.next(feeds, now: now)))
                        }
                        DustCalendar(feeds: feeds)
                    } header: {
                        Text("\(c.name)のダスティング（4週）")
                    } footer: {
                        Text("ふだんはカルシウム（D3なし）、D3入りとマルチビタミンは2週に1回ずつが目安です（紫外線ライトがある場合）。")
                    }
                    .listRowBackground(Leaf.panel)

                    let rows = (c.feedings ?? []).sorted { $0.at > $1.at }.prefix(80)
                    Section("ごはんの記録") {
                        ForEach(Array(rows)) { f in
                            HStack {
                                Text(Fmt.day(f.at)).foregroundStyle(Leaf.ink)
                                Text("\(f.insect.label) \(f.count)匹").font(.subheadline).foregroundStyle(.secondary)
                                Spacer()
                                Text(f.dust.short).font(.caption.bold()).foregroundStyle(Leaf.tint(f.dust))
                                    .padding(.horizontal, 8).padding(.vertical, 3)
                                    .background(Leaf.tint(f.dust).opacity(0.13), in: Capsule())
                            }
                        }
                        .onDelete { idx in let a = Array(rows); idx.map { a[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Leaf.panel)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Leaf.ground.ignoresSafeArea())
            .navigationTitle("ごはん")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// 4週ぶん（月曜はじまり）。ごはんの日にまぶしたものを色で。
struct DustCalendar: View {
    let feeds: [FeedMark]

    var body: some View {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let wd = (cal.component(.weekday, from: today) + 5) % 7
        let first = Day.shift(-(21 + wd), today)
        VStack(spacing: 5) {
            HStack(spacing: 5) {
                ForEach(["月", "火", "水", "木", "金", "土", "日"], id: \.self) {
                    Text($0).font(.caption2).foregroundStyle(.secondary).frame(maxWidth: .infinity)
                }
            }
            ForEach(0..<4, id: \.self) { w in
                HStack(spacing: 5) {
                    ForEach(0..<7, id: \.self) { i in
                        let d = Day.shift(w * 7 + i, first)
                        let f = feeds.last { Day.same($0.at, d) }
                        VStack(spacing: 1) {
                            Text("\(cal.component(.day, from: d))").font(.caption2.monospacedDigit())
                                .foregroundStyle(d > today ? Color.secondary.opacity(0.4) : Leaf.ink)
                            Text(f?.dust.short ?? " ").font(.system(size: 9, weight: .bold)).foregroundStyle(.white)
                                .frame(maxWidth: .infinity, minHeight: 14)
                                .background(f.map { Leaf.tint($0.dust) } ?? Color.clear, in: RoundedRectangle(cornerRadius: 4))
                        }
                        .padding(3)
                        .frame(maxWidth: .infinity)
                        .background(Leaf.ground, in: RoundedRectangle(cornerRadius: 7))
                        .overlay {
                            if Day.same(d, today) { RoundedRectangle(cornerRadius: 7).stroke(Leaf.ink, lineWidth: 1.2) }
                        }
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}

/// 「からだ」：体重のグラフ → からだチェック → 温度。
struct BodyScreen: View {
    @Query(sort: \Chameleon.position) private var all: [Chameleon]
    @AppStorage(Selected.key) private var selected = ""
    var refresh = Refresh()

    var body: some View {
        let _ = refresh.token
        NavigationStack {
            List {
                if let c = Selected.find(all, selected) {
                    let w = c.weightMarks.filter { Day.count($0.at, Date()) <= 120 }
                    Section {
                        ChamSwitch(all: all, selected: $selected)
                        if w.count >= 2 {
                            Chart(w, id: \.at) { p in
                                LineMark(x: .value("日", p.at), y: .value("g", p.grams)).foregroundStyle(Leaf.green).interpolationMethod(.monotone)
                                PointMark(x: .value("日", p.at), y: .value("g", p.grams)).foregroundStyle(Leaf.green).symbolSize(18)
                            }
                            .chartYScale(domain: .automatic(includesZero: false))
                            .chartXAxis { AxisMarks(values: .stride(by: .month)) { _ in
                                AxisGridLine()
                                AxisValueLabel(format: .dateTime.month(.defaultDigits))
                            } }
                            .frame(height: 170)
                        } else {
                            Text("体重を2回以上記録するとグラフになります").font(.footnote).foregroundStyle(.secondary)
                        }
                        if let ch = Weight.change(c.weightMarks) {
                            Text("\(ch.days)日で \(Fmt.pct(ch.ratio))").font(.subheadline).foregroundStyle(ch.ratio <= -0.05 ? Leaf.red : Leaf.ink)
                        }
                    } header: {
                        Text("\(c.name)の体重")
                    }
                    .listRowBackground(Leaf.panel)

                    let checks = (c.checks ?? []).sorted { $0.day > $1.day }
                    Section("からだチェック") {
                        if checks.isEmpty { Text("「きょう」のからだチェックから記録できます").font(.footnote).foregroundStyle(.secondary) }
                        ForEach(checks) { k in
                            HStack {
                                Text(Fmt.day(k.day)).foregroundStyle(Leaf.ink)
                                Spacer()
                                Text([k.urate.map { "尿酸 \($0.label)" }, k.eye.map { "目 \($0.label)" }, k.tone.map { $0.label }].compactMap { $0 }.joined(separator: "・"))
                                    .font(.caption).foregroundStyle(k.urate == .orange || k.eye == .sunken ? Leaf.red : .secondary)
                            }
                        }
                        .onDelete { idx in idx.map { checks[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Leaf.panel)

                    let temps = (c.temps ?? []).sorted { $0.at > $1.at }.prefix(40)
                    Section("温度") {
                        ForEach(Array(temps)) { t in
                            HStack {
                                Text(Fmt.day(t.at)).foregroundStyle(Leaf.ink)
                                Spacer()
                                Text([t.basking.map { "ホット \(Fmt.c($0))" }, t.ambient.map { "中 \(Fmt.c($0))" }, t.night.map { "夜 \(Fmt.c($0))" }].compactMap { $0 }.joined(separator: "・"))
                                    .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                            }
                        }
                        .onDelete { idx in let a = Array(temps); idx.map { a[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Leaf.panel)

                    let ws = (c.weights ?? []).sorted { $0.at > $1.at }
                    Section("体重の記録") {
                        ForEach(ws) { x in LabeledContent(Fmt.day(x.at), value: Fmt.g(x.grams)) }
                            .onDelete { idx in idx.map { ws[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Leaf.panel)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Leaf.ground.ignoresSafeArea())
            .navigationTitle("からだ")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
