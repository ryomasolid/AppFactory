import SwiftData
import SwiftUI

/// 「きょう」：気づき → みず（水換え・水温）→ ごはん → ひれチェック → フレアリング・泡巣。
struct TodayView: View {
    @Query(sort: \Betta.order) private var all: [Betta]
    @AppStorage(Focus.key) private var current = ""
    var redraw = Redraw()

    var body: some View {
        let _ = redraw.stamp
        NavigationStack {
            ScrollView {
                if let b = Focus.pick(all, current) {
                    VStack(spacing: 14) {
                        BettaPicker(all: all, current: $current)
                        HStack(spacing: 12) {
                            BettaFace(betta: b, size: 54)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(b.name).font(.title2.bold()).foregroundStyle(Pond.text)
                                Text(b.summary).font(.subheadline).foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        let list = Digest.notices(b, now: Date())
                        if !list.isEmpty { VStack(spacing: 8) { ForEach(list) { NoticeRow(notice: $0) } } }
                        WaterCard(betta: b)
                        MealCard(betta: b)
                        LookCard(betta: b)
                        PlayCard(betta: b)
                    }
                    .padding(16)
                }
            }
            .background(Pond.backdrop.ignoresSafeArea())
            .navigationTitle("きょう")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// みず：次の水換えの日・かえた量・カルキ抜き、と水温。
struct WaterCard: View {
    @Environment(\.modelContext) private var context
    let betta: Betta
    var redraw = Redraw()
    @State private var portion: Portion?
    @State private var conditioner = true
    @State private var temp = ""
    @FocusState private var typing: Bool

    var body: some View {
        let _ = redraw.stamp
        let now = Date()
        let notes = betta.changeNotes
        let due = Exchange.due(notes, liters: betta.liters, now: now)
        let pick = portion ?? (betta.liters <= 1 ? .all : .half)
        Card(title: "みず", icon: "drop.fill") {
            HStack {
                Figure(value: Fmt.until(due, now: now), caption: "次の水換え（\(Exchange.interval(liters: betta.liters))日ごと）",
                       tint: Cal.gap(due, now) > 0 ? Pond.gold : Pond.text)
                Figure(value: betta.heatNotes.last.map { Fmt.c($0.celsius) } ?? "—",
                       caption: betta.heatNotes.last.map { "水温・\(Fmt.since($0.at, now: now))" } ?? "水温",
                       tint: betta.heatNotes.last.map { Heat.range.contains($0.celsius) ? Pond.text : Pond.gold } ?? Pond.text)
            }
            Text("かえた量").font(.caption).foregroundStyle(.secondary)
            Chips(options: Portion.allCases, title: \.label, current: pick, key: "portion", columns: 4) { portion = $0 }
            Toggle("カルキ抜きを入れた", isOn: $conditioner).font(.subheadline).accessibilityIdentifier("conditioner")
            Button {
                context.insert(WaterChange(portion: pick, conditioner: conditioner, betta: betta))
                portion = nil
                conditioner = true
            } label: {
                Label("水をかえた（\(pick.label)）", systemImage: "arrow.triangle.2.circlepath").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("change-add")
            if let last = notes.last {
                Text("前回：\(Fmt.since(last.at, now: now))・\(last.portion.label)\(last.conditioner ? "" : "・カルキ抜きなし")")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Divider()
            HStack(spacing: 10) {
                TextField("水温（℃）", text: $temp)
                    .keyboardType(.decimalPad)
                    .focused($typing)
                    .padding(9)
                    .background(Pond.backdrop, in: RoundedRectangle(cornerRadius: 10))
                    .accessibilityIdentifier("temp")
                Button("水温を記録") {
                    guard let v = Fmt.num(temp), v > 5, v < 40 else { return }
                    context.insert(HeatLog(celsius: v, betta: betta))
                    temp = ""
                    typing = false
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("temp-save")
            }
            Text("目安は 25〜28℃。\(betta.heater ? "" : "ヒーターなしの設定です。冬はヒーターを入れましょう。")")
                .font(.caption).foregroundStyle(.secondary)
        }
    }
}

/// ごはん：きょうの粒の数・種類・残した。
struct MealCard: View {
    @Environment(\.modelContext) private var context
    let betta: Betta
    var redraw = Redraw()
    @State private var food = Food.pellet
    @State private var pieces = 3

    var body: some View {
        let _ = redraw.stamp
        let now = Date()
        let notes = betta.mealNotes
        let todayMeals = (betta.meals ?? []).filter { Cal.sameDay($0.at, now) }.sorted { $0.at < $1.at }
        let fasting = todayMeals.contains { $0.food == .fast }
        Card(title: "ごはん", icon: "circle.grid.2x2.fill", accent: Pond.fin) {
            HStack {
                Figure(value: fasting ? "絶食日" : "\(Feeding.pieces(on: now, notes))粒", caption: "きょう（目安 \(Feeding.perDay)粒まで）")
                Figure(value: Feeding.nextFast(notes, now: now).map { Fmt.until($0, now: now) } ?? "—", caption: "次の絶食日（週1）", tint: Pond.fin)
            }
            Chips(options: Food.feeds, title: \.label, current: food, key: "food", columns: 2) { food = $0 }
            Stepper("\(pieces)\(food.unit)", value: $pieces, in: 1...12).accessibilityIdentifier("pieces")
            HStack(spacing: 10) {
                Button {
                    context.insert(Meal(food: food, pieces: pieces, betta: betta))
                } label: {
                    Label("あげた", systemImage: "checkmark").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Pond.fin)
                .disabled(fasting)
                .accessibilityIdentifier("meal-add")
                Button {
                    if !fasting { context.insert(Meal(food: .fast, pieces: 0, betta: betta)) }
                } label: {
                    Label(fasting ? "きょうは絶食日" : "絶食日にする", systemImage: "moon.zzz").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(Pond.fin)
                .accessibilityIdentifier("fast-add")
            }
            if let last = todayMeals.last(where: { $0.food != .fast }) {
                Toggle(isOn: Binding(get: { last.leftover }, set: { last.leftover = $0 })) {
                    Text("\(Fmt.clock(last.at))のごはんを残した").font(.subheadline)
                }
                .accessibilityIdentifier("leftover")
            }
            if !todayMeals.isEmpty {
                Text(todayMeals.map { $0.food == .fast ? "絶食" : "\(Fmt.clock($0.at)) \($0.food.short)\($0.pieces)" }.joined(separator: "・"))
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

/// ひれチェック（1日1件）：ヒレ・からだ・泳ぎかた。
struct LookCard: View {
    @Environment(\.modelContext) private var context
    let betta: Betta
    var redraw = Redraw()

    private var today: Look? { (betta.looks ?? []).first { Cal.sameDay($0.day, Date()) } }

    private func entry() -> Look {
        if let t = today { return t }
        let l = Look(day: Date(), betta: betta)
        context.insert(l)
        return l
    }

    var body: some View {
        let _ = redraw.stamp
        let t = today
        Card(title: "ひれチェック", icon: "eye", accent: Pond.bubble) {
            Text("ヒレ").font(.caption).foregroundStyle(.secondary)
            Chips(options: Fin.allCases, title: \.label, current: t?.fin, key: "fin") { v in
                let e = entry()
                e.fin = e.fin == v ? nil : v
            }
            Text("からだ").font(.caption).foregroundStyle(.secondary)
            Chips(options: Skin.allCases, title: \.label, current: t?.skin, key: "skin") { v in
                let e = entry()
                e.skin = e.skin == v ? nil : v
            }
            Text("泳ぎかた").font(.caption).foregroundStyle(.secondary)
            Chips(options: Swim.allCases, title: \.label, current: t?.swim, key: "swim") { v in
                let e = entry()
                e.swim = e.swim == v ? nil : v
            }
        }
    }
}

/// フレアリングと泡巣。
struct PlayCard: View {
    @Environment(\.modelContext) private var context
    let betta: Betta
    var redraw = Redraw()
    @State private var minutes = 3

    var body: some View {
        let _ = redraw.stamp
        let now = Date()
        let nests = betta.nestDays
        let nestToday = nests.contains { Cal.sameDay($0, now) }
        Card(title: "フレアリング・泡巣", icon: "bubbles.and.sparkles", accent: Pond.bubble) {
            HStack {
                Figure(value: Flaring.daysSince(betta.flareNotes, now: now).map { $0 == 0 ? "きょう" : "\($0)日前" } ?? "—", caption: "前回のフレアリング")
                Figure(value: nests.last.map { Fmt.since($0, now: now) } ?? "—", caption: "泡巣（30日で\(nests.filter { Cal.gap($0, now) < 30 }.count)回）", tint: Pond.bubble)
            }
            Stepper("鏡を見せた \(minutes)分", value: $minutes, in: 1...10).accessibilityIdentifier("minutes")
            HStack(spacing: 10) {
                Button {
                    context.insert(FlareLog(minutes: minutes, betta: betta))
                } label: {
                    Label("フレアリングした", systemImage: "rectangle.portrait.on.rectangle.portrait").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("flare-add")
                Button {
                    if !nestToday { context.insert(NestLog(betta: betta)) }
                } label: {
                    Label(nestToday ? "泡巣あり" : "泡巣を見つけた", systemImage: nestToday ? "checkmark.circle.fill" : "circle.hexagongrid").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(Pond.bubble)
                .accessibilityIdentifier("nest-add")
            }
            Text("鏡は1回5分まで。泡巣はオスが元気なときに作る、水面の泡のかたまりです。").font(.caption).foregroundStyle(.secondary)
        }
    }
}
