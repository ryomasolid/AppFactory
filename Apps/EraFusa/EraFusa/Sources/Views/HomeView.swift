import SwiftData
import SwiftUI

/// 「きょう」：気づき → 水温 → ごはん → 水換え・フン取り → エラチェック。
struct HomeView: View {
    @Query(sort: \Upa.position) private var all: [Upa]
    @AppStorage(Pick.key) private var chosen = ""
    var tick = Tick()

    var body: some View {
        let _ = tick.value
        NavigationStack {
            ScrollView {
                if let u = Pick.of(all, chosen) {
                    VStack(spacing: 14) {
                        UpaSwitcher(all: all, chosen: $chosen)
                        HStack(spacing: 12) {
                            UpaFace(upa: u, size: 56)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(u.name).font(.title2.bold()).foregroundStyle(Tone.ink)
                                Text(u.line).font(.subheadline).foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        let hints = Summary.hints(u, now: Date())
                        if !hints.isEmpty { VStack(spacing: 8) { ForEach(hints) { HintRow(hint: $0) } } }
                        TempPanel(upa: u)
                        FoodPanel(upa: u)
                        TankPanel(upa: u)
                        CheckPanel(upa: u)
                    }
                    .padding(16)
                }
            }
            .background(Tone.paper.ignoresSafeArea())
            .navigationTitle("きょう")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// 水温：いまの水温を入れる。
struct TempPanel: View {
    @Environment(\.modelContext) private var context
    let upa: Upa
    var tick = Tick()
    @State private var text = ""
    @FocusState private var typing: Bool

    var body: some View {
        let _ = tick.value
        let now = Date()
        let pts = upa.tempPoints
        let todays = pts.filter { Day.same($0.at, now) }
        Panel(title: "水温", symbol: "thermometer.snowflake", accent: Tone.cool) {
            HStack {
                Stat(big: pts.last.map { Show.c($0.celsius) } ?? "—",
                     small: pts.last.map { "いま・\(Show.ago($0.at, now: now)) \(Show.time($0.at))" } ?? "まだ記録がありません",
                     color: pts.last.map { Temp.comfy.contains($0.celsius) ? Tone.ink : $0.celsius > Temp.hot ? Tone.red : Tone.amber } ?? Tone.ink)
                Stat(big: todays.map(\.celsius).max().map { Show.c($0) } ?? "—", small: "きょうの最高")
            }
            HStack(spacing: 10) {
                TextField("水温（℃）", text: $text)
                    .keyboardType(.decimalPad)
                    .focused($typing)
                    .padding(9)
                    .background(Tone.paper, in: RoundedRectangle(cornerRadius: 10))
                    .accessibilityIdentifier("temp-field")
                Button("記録") {
                    guard let v = Show.number(text), v > -2, v < 40 else { return }
                    context.insert(Reading(celsius: v, upa: upa))
                    text = ""
                    typing = false
                }
                .buttonStyle(.borderedProminent)
                .tint(Tone.cool)
                .accessibilityIdentifier("temp-save")
            }
            Text("目安は 15〜20℃。22℃をこえたら夏の対策を。\(upa.cooler ? "" : "冷却ファンなしの設定です。")")
                .font(.caption).foregroundStyle(.secondary)
        }
    }
}

/// ごはん：次の日・食べた／食べなかった。
struct FoodPanel: View {
    @Environment(\.modelContext) private var context
    let upa: Upa
    var tick = Tick()
    @State private var food = Food.pellet

    var body: some View {
        let _ = tick.value
        let now = Date()
        let pts = upa.feedPoints
        let next = Meals.next(pts, stage: upa.stage, now: now)
        Panel(title: "ごはん", symbol: "fork.knife", accent: Tone.gill) {
            HStack {
                Stat(big: Show.ahead(next, now: now), small: "次のごはん（\(upa.stage.every == 1 ? "毎日" : "\(upa.stage.every)日に1回")）",
                     color: Day.between(now, next) == 0 ? Tone.gill : Tone.ink)
                Stat(big: Meals.daysSinceAte(pts, now: now).map { $0 == 0 ? "きょう" : "\($0)日前" } ?? "—", small: "最後に食べた日")
            }
            Pills(items: Food.allCases, name: \.label, chosen: food, tag: "food", color: Tone.gill) { food = $0 }
            HStack(spacing: 10) {
                Button {
                    context.insert(Feeding(food: food, ate: true, upa: upa))
                } label: {
                    Label("食べた", systemImage: "checkmark").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Tone.gill)
                .accessibilityIdentifier("ate")
                Button {
                    context.insert(Feeding(food: food, ate: false, upa: upa))
                } label: {
                    Label("食べなかった", systemImage: "xmark").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(Tone.gill)
                .accessibilityIdentifier("refused")
            }
            if let last = (upa.feedings ?? []).max(by: { $0.at < $1.at }) {
                Text("前回：\(Show.ago(last.at, now: now)) \(Show.time(last.at))・\(last.food.short)・\(last.ate ? "食べた" : "食べなかった")")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
    }
}

/// 水換え（週1）とフン取り（毎日）。
struct TankPanel: View {
    @Environment(\.modelContext) private var context
    let upa: Upa
    var tick = Tick()
    @State private var share = Share.third

    var body: some View {
        let _ = tick.value
        let now = Date()
        let refills = upa.refillPoints
        let next = Water.next(refills, now: now)
        let scooped = upa.scoopDays.contains { Day.same($0, now) }
        Panel(title: "水換え・フン取り", symbol: "drop.triangle", accent: Tone.pond) {
            HStack {
                Stat(big: Show.ahead(next, now: now), small: "次の水換え（週1回）", color: Day.between(next, now) > 0 ? Tone.amber : Tone.ink)
                Stat(big: upa.scoopDays.last.map { Show.ago($0, now: now) } ?? "—", small: "フン取り")
            }
            Pills(items: Share.allCases, name: \.label, chosen: share, tag: "share", across: 4) { share = $0 }
            HStack(spacing: 10) {
                Button {
                    context.insert(Refill(share: share, upa: upa))
                } label: {
                    Label("水をかえた", systemImage: "arrow.triangle.2.circlepath").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("refill")
                Button {
                    if !scooped { context.insert(Scoop(upa: upa)) }
                } label: {
                    Label(scooped ? "取った" : "フンを取った", systemImage: scooped ? "checkmark.circle.fill" : "eyedropper").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("scoop")
            }
            Text("1/3ずつ、くみ置きか同じ温度の水で。フンと食べ残しはスポイトで毎日。").font(.caption).foregroundStyle(.secondary)
        }
    }
}

/// エラ・からだ・ようす（1日1件）と全長。
struct CheckPanel: View {
    @Environment(\.modelContext) private var context
    let upa: Upa
    var tick = Tick()
    @State private var length = ""
    @FocusState private var typing: Bool

    private var today: GillCheck? { (upa.checks ?? []).first { Day.same($0.day, Date()) } }

    private func entry() -> GillCheck {
        if let t = today { return t }
        let c = GillCheck(day: Date(), upa: upa)
        context.insert(c)
        return c
    }

    var body: some View {
        let _ = tick.value
        let t = today
        Panel(title: "エラ・からだ", symbol: "eye", accent: Tone.gill) {
            Text("エラ").font(.caption).foregroundStyle(.secondary)
            Pills(items: Gill.allCases, name: \.label, chosen: t?.gill, tag: "gill", across: 4, color: Tone.gill) { v in
                let e = entry()
                e.gill = e.gill == v ? nil : v
            }
            Text("からだ").font(.caption).foregroundStyle(.secondary)
            Pills(items: Hide.allCases, name: \.label, chosen: t?.hide, tag: "hide", across: 3, color: Tone.gill) { v in
                let e = entry()
                e.hide = e.hide == v ? nil : v
            }
            Text("ようす").font(.caption).foregroundStyle(.secondary)
            Pills(items: Move.allCases, name: \.label, chosen: t?.move, tag: "move", across: 4, color: Tone.gill) { v in
                let e = entry()
                e.move = e.move == v ? nil : v
            }
            Divider()
            HStack(spacing: 10) {
                TextField("全長（cm）", text: $length)
                    .keyboardType(.decimalPad)
                    .focused($typing)
                    .padding(9)
                    .background(Tone.paper, in: RoundedRectangle(cornerRadius: 10))
                    .accessibilityIdentifier("length-field")
                Button("全長を記録") {
                    guard let v = Show.number(length), v >= 1, v <= 40 else { return }
                    context.insert(Measure(cm: v, upa: upa))
                    length = ""
                    typing = false
                }
                .buttonStyle(.bordered)
                .tint(Tone.gill)
                .accessibilityIdentifier("length-save")
            }
            Text("いま \(Show.cm(upa.length))・\(upa.stage.label)（\(upa.stage.range)）。全長でごはんの間隔が変わります。")
                .font(.caption).foregroundStyle(.secondary)
        }
    }
}
