import Charts
import SwiftData
import SwiftUI

/// 「みず」：2週の水温（目安の帯・水換えの日に印）→ 水換えの記録 → 水温の記録。
struct WaterView: View {
    @Query(sort: \Betta.order) private var all: [Betta]
    @AppStorage(Focus.key) private var current = ""
    var redraw = Redraw()

    var body: some View {
        let _ = redraw.stamp
        NavigationStack {
            List {
                if let b = Focus.pick(all, current) {
                    let start = Cal.add(-13, Cal.start(Date()))
                    let heats = b.heatNotes.filter { $0.at >= start }
                    let changes = b.changeNotes.filter { $0.at >= start }
                    Section {
                        BettaPicker(all: all, current: $current)
                        if heats.count >= 2 {
                            Chart {
                                RectangleMark(xStart: .value("から", start), xEnd: .value("まで", Cal.add(1, Cal.start(Date()))),
                                              yStart: .value("下", Heat.range.lowerBound), yEnd: .value("上", Heat.range.upperBound))
                                    .foregroundStyle(Pond.bubble.opacity(0.15))
                                ForEach(heats, id: \.at) { h in
                                    LineMark(x: .value("日", h.at), y: .value("℃", h.celsius)).foregroundStyle(Pond.water).interpolationMethod(.monotone)
                                    PointMark(x: .value("日", h.at), y: .value("℃", h.celsius)).foregroundStyle(Pond.water).symbolSize(16)
                                }
                                ForEach(changes, id: \.at) { c in
                                    RuleMark(x: .value("水換え", c.at)).foregroundStyle(Pond.fin.opacity(0.45)).lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                                }
                            }
                            .chartYScale(domain: 20...32)
                            .chartXAxis { AxisMarks(values: .stride(by: .day, count: 2)) { _ in AxisValueLabel(format: .dateTime.day()) } }
                            .frame(height: 180)
                        } else {
                            Text("水温を2回以上記録するとグラフになります").font(.footnote).foregroundStyle(.secondary)
                        }
                    } header: {
                        Text("\(b.name)の水温（2週）")
                    } footer: {
                        Text("帯が目安の 25〜28℃。赤い点線は水をかえた日です。")
                    }
                    .listRowBackground(Pond.card)

                    let rows = (b.changes ?? []).sorted { $0.at > $1.at }
                    Section("水換え（\(Fmt.liters(b.liters))・\(Exchange.interval(liters: b.liters))日ごと）") {
                        if rows.isEmpty { Text("「きょう」の「水をかえた」から記録できます").font(.footnote).foregroundStyle(.secondary) }
                        ForEach(rows) { c in
                            HStack {
                                Text(Fmt.date(c.at)).foregroundStyle(Pond.text)
                                Spacer()
                                Text(c.portion.label).font(.subheadline).foregroundStyle(.secondary)
                                if !c.conditioner { Text("カルキ抜きなし").font(.caption).foregroundStyle(Pond.warn) }
                            }
                        }
                        .onDelete { idx in idx.map { rows[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Pond.card)

                    let temps = (b.heats ?? []).sorted { $0.at > $1.at }.prefix(60)
                    Section("水温") {
                        ForEach(Array(temps)) { h in
                            LabeledContent("\(Fmt.date(h.at)) \(Fmt.clock(h.at))") {
                                Text(Fmt.c(h.celsius)).monospacedDigit().foregroundStyle(Heat.range.contains(h.celsius) ? .secondary : Pond.gold)
                            }
                        }
                        .onDelete { idx in let a = Array(temps); idx.map { a[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Pond.card)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Pond.backdrop.ignoresSafeArea())
            .navigationTitle("みず")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// 「ごはん」：2週の粒の数（絶食日に印）→ 記録。
struct MealView: View {
    @Query(sort: \Betta.order) private var all: [Betta]
    @AppStorage(Focus.key) private var current = ""
    var redraw = Redraw()

    var body: some View {
        let _ = redraw.stamp
        NavigationStack {
            List {
                if let b = Focus.pick(all, current) {
                    let today = Cal.start(Date())
                    let days = (0..<14).reversed().map { Cal.add(-$0, today) }
                    let notes = b.mealNotes
                    Section {
                        BettaPicker(all: all, current: $current)
                        Chart {
                            ForEach(days, id: \.self) { d in
                                let fast = notes.contains { $0.food == .fast && Cal.sameDay($0.at, d) }
                                BarMark(x: .value("日", d, unit: .day), y: .value("粒", Feeding.pieces(on: d, notes)))
                                    .foregroundStyle(Pond.fin.gradient)
                                    .cornerRadius(3)
                                if fast {
                                    PointMark(x: .value("日", d, unit: .day), y: .value("粒", 0.8))
                                        .symbol { Image(systemName: "moon.zzz.fill").font(.caption2).foregroundStyle(Pond.water) }
                                }
                            }
                            RuleMark(y: .value("目安", Feeding.perDay))
                                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                                .foregroundStyle(Pond.text.opacity(0.45))
                        }
                        .chartXAxis { AxisMarks(values: .stride(by: .day, count: 2)) { _ in AxisValueLabel(format: .dateTime.day()) } }
                        .frame(height: 180)
                        HStack {
                            let fasts = notes.filter { $0.food == .fast && Cal.gap($0.at, today) < 28 }.count
                            let left = notes.filter { $0.leftover && Cal.gap($0.at, today) < 14 }.count
                            Figure(value: "\(fasts)日", caption: "4週の絶食日")
                            Figure(value: "\(left)回", caption: "2週の食べ残し", tint: left >= 2 ? Pond.gold : Pond.text)
                            Figure(value: Feeding.nextFast(notes, now: Date()).map { Fmt.until($0) } ?? "—", caption: "次の絶食日", tint: Pond.fin)
                        }
                    } header: {
                        Text("\(b.name)のごはん（2週）")
                    } footer: {
                        Text("点線が1日の目安（\(Feeding.perDay)粒）。月のマークは絶食日です。アカムシなどは数をそのまま足しています。")
                    }
                    .listRowBackground(Pond.card)

                    let rows = (b.meals ?? []).sorted { $0.at > $1.at }.prefix(90)
                    Section("ごはんの記録") {
                        ForEach(Array(rows)) { m in
                            HStack {
                                Text(Fmt.date(m.at)).foregroundStyle(Pond.text)
                                if m.food != .fast { Text(Fmt.clock(m.at)).font(.subheadline.monospacedDigit()).foregroundStyle(.secondary) }
                                Spacer()
                                if m.leftover { Text("残した").font(.caption).foregroundStyle(Pond.gold) }
                                Text(m.food == .fast ? "絶食日" : "\(m.food.label) \(m.pieces)\(m.food.unit)")
                                    .font(.caption.bold()).foregroundStyle(Pond.of(m.food))
                                    .padding(.horizontal, 8).padding(.vertical, 3)
                                    .background(Pond.of(m.food).opacity(0.13), in: Capsule())
                            }
                        }
                        .onDelete { idx in let a = Array(rows); idx.map { a[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Pond.card)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Pond.backdrop.ignoresSafeArea())
            .navigationTitle("ごはん")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// 「ひれ」：2週のチェック表 → フレアリング・泡巣 → チェックの記録。
struct FinView: View {
    @Query(sort: \Betta.order) private var all: [Betta]
    @AppStorage(Focus.key) private var current = ""
    var redraw = Redraw()

    var body: some View {
        let _ = redraw.stamp
        NavigationStack {
            List {
                if let b = Focus.pick(all, current) {
                    Section {
                        BettaPicker(all: all, current: $current)
                        LookGrid(notes: b.lookNotes)
                    } header: {
                        Text("\(b.name)のひれチェック（2週）")
                    } footer: {
                        Text("青はふだんどおり、黄色は気をつけたい、赤は急いだほうがいいようす。ヒレのふちが白くなったら尾ぐされ病のはじまりかもしれません。")
                    }
                    .listRowBackground(Pond.card)

                    let flares = (b.flares ?? []).sorted { $0.at > $1.at }
                    let nests = (b.nests ?? []).sorted { $0.at > $1.at }
                    Section("フレアリング・泡巣") {
                        if flares.isEmpty && nests.isEmpty { Text("「きょう」から記録できます").font(.footnote).foregroundStyle(.secondary) }
                        ForEach(flares.prefix(30)) { f in
                            LabeledContent(Fmt.date(f.at), value: "フレアリング \(f.minutes)分")
                        }
                        .onDelete { idx in let a = Array(flares.prefix(30)); idx.map { a[$0] }.forEach { $0.modelContext?.delete($0) } }
                        ForEach(nests.prefix(30)) { n in
                            LabeledContent(Fmt.date(n.at)) { Label("泡巣", systemImage: "circle.hexagongrid").foregroundStyle(Pond.bubble) }
                        }
                        .onDelete { idx in let a = Array(nests.prefix(30)); idx.map { a[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Pond.card)

                    let looks = (b.looks ?? []).sorted { $0.day > $1.day }
                    Section("チェックの記録") {
                        ForEach(looks) { l in
                            HStack {
                                Text(Fmt.date(l.day)).foregroundStyle(Pond.text)
                                Spacer()
                                Text([l.fin?.label, l.skin?.label, l.swim?.label].compactMap { $0 }.joined(separator: "・"))
                                    .font(.caption).foregroundStyle(LookGrid.level(l.note) == 2 ? Pond.warn : .secondary)
                            }
                        }
                        .onDelete { idx in idx.map { looks[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Pond.card)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Pond.backdrop.ignoresSafeArea())
            .navigationTitle("ひれ")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// 2週 × ヒレ・からだ・泳ぎ の表。
struct LookGrid: View {
    let notes: [LookNote]

    static func level(_ f: Fin?) -> Int? {
        switch f {
        case nil: nil
        case .fine: 0
        case .clamped, .bitten, .frayed: 1
        case .melting: 2
        }
    }

    static func level(_ s: Skin?) -> Int? {
        switch s {
        case nil: nil
        case .clear: 0
        case .spots, .bloated, .pale: 1
        case .pinecone: 2
        }
    }

    static func level(_ w: Swim?) -> Int? {
        switch w {
        case nil: nil
        case .lively: 0
        case .bottom, .gasping: 1
        }
    }

    static func level(_ n: LookNote) -> Int {
        [level(n.fin), level(n.skin), level(n.swim)].compactMap { $0 }.max() ?? 0
    }

    private func color(_ v: Int?) -> Color {
        switch v {
        case 0: Pond.bubble
        case 1: Pond.gold
        case 2: Pond.warn
        default: Color.secondary.opacity(0.12)
        }
    }

    var body: some View {
        let today = Cal.start(Date())
        let days = (0..<14).reversed().map { Cal.add(-$0, today) }
        let rows: [(String, (LookNote) -> Int?)] = [("ヒレ", { Self.level($0.fin) }), ("からだ", { Self.level($0.skin) }), ("泳ぎ", { Self.level($0.swim) })]
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 3) {
                Text("").frame(width: 44)
                ForEach(days, id: \.self) { d in
                    Text("\(Cal.cal.component(.day, from: d))").font(.system(size: 9).monospacedDigit()).foregroundStyle(.secondary).frame(maxWidth: .infinity)
                }
            }
            ForEach(rows, id: \.0) { title, f in
                HStack(spacing: 3) {
                    Text(title).font(.caption).foregroundStyle(Pond.text).frame(width: 44, alignment: .leading)
                    ForEach(days, id: \.self) { d in
                        let n = notes.first { Cal.sameDay($0.day, d) }
                        RoundedRectangle(cornerRadius: 4).fill(color(n.flatMap(f))).frame(height: 20).frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}
