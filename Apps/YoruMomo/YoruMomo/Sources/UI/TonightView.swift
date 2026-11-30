import SwiftData
import SwiftUI

/// 「こんや」：気づき → 夜ごはん → 体重・室温 → 夜のようす → ふれあい。
struct TonightView: View {
    @Query(sort: \Glider.order) private var all: [Glider]
    @AppStorage(Chosen.key) private var chosen = ""
    var beat = Beat()

    var body: some View {
        let _ = beat.marks
        NavigationStack {
            ScrollView {
                if let g = Chosen.of(all, chosen) {
                    VStack(spacing: 14) {
                        GliderSwitch(all: all, chosen: $chosen)
                        HStack(spacing: 12) {
                            GliderFace(glider: g, size: 58)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(g.name).font(.title2.bold()).foregroundStyle(Ink.text)
                                Text("\(g.coat.label)・\(g.sex.label)\(g.weights.last.map { "・\(Say.g($0.g))" } ?? "")")
                                    .font(.subheadline).foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        let flags = Board.alerts(g, now: Date())
                        if !flags.isEmpty { VStack(spacing: 8) { ForEach(flags) { FlagRow(flag: $0) } } }
                        SupperSheet(glider: g)
                        BodySheet(glider: g)
                        MoodSheet(glider: g)
                        BondSheet(glider: g)
                    }
                    .padding(16)
                }
            }
            .background(Ink.dusk.ignoresSafeArea())
            .navigationTitle("こんや")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// 夜ごはん：皿の中身を 0〜5 で。カルシウムと食べ残しも。
struct SupperSheet: View {
    @Environment(\.modelContext) private var context
    let glider: Glider
    var beat = Beat()
    @State private var fruit = 3
    @State private var veggie = 3
    @State private var protein = 3
    @State private var nectar = 1
    @State private var calcium = true

    private func row(_ title: String, _ color: Color, _ value: Binding<Int>, _ id: String) -> some View {
        HStack {
            Circle().fill(color).frame(width: 10, height: 10)
            Text(title).font(.subheadline).foregroundStyle(Ink.text)
            Spacer()
            Stepper("\(value.wrappedValue)", value: value, in: 0...5).fixedSize().accessibilityIdentifier(id)
        }
    }

    var body: some View {
        let _ = beat.marks
        let now = Date()
        let tonight = (glider.plates ?? []).filter { When.same($0.at, now) }.max { $0.at < $1.at }
        Sheet(title: "夜ごはん", symbol: "fork.knife", color: Ink.berry) {
            row("果物", Ink.berry, $fruit, "fruit")
            row("野菜", Ink.sprout, $veggie, "veggie")
            row("たんぱく質（虫・ペレット）", Ink.bug, $protein, "protein")
            row("ネクター・ゼリー", Ink.glow, $nectar, "nectar")
            Toggle("カルシウムをかけた", isOn: $calcium).font(.subheadline).accessibilityIdentifier("calcium")
            Button {
                context.insert(Plate(fruit: fruit, veggie: veggie, protein: protein, nectar: nectar, calcium: calcium, glider: glider))
            } label: {
                Label("ごはんを入れた", systemImage: "checkmark").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(Ink.berry)
            .disabled(fruit + veggie + protein + nectar == 0)
            .accessibilityIdentifier("plate-add")
            if let tonight {
                Text("朝に残りを見て").font(.caption).foregroundStyle(.secondary)
                Toggles(items: Leftover.allCases, name: \.label, on: tonight.left, key: "left", color: Ink.berry) { tonight.left = $0 }
            }
            Text("皿を10とすると、果物3・野菜3・たんぱく質3・ネクター1くらいが目安です。").font(.caption).foregroundStyle(.secondary)
        }
    }
}

/// 体重と室温。
struct BodySheet: View {
    @Environment(\.modelContext) private var context
    let glider: Glider
    var beat = Beat()
    @State private var grams = ""
    @State private var temp = ""
    @FocusState private var typing: Bool

    var body: some View {
        let _ = beat.marks
        let now = Date()
        let drift = Scale.drift(glider.weights)
        let room = glider.temps.last
        Sheet(title: "体重・室温", symbol: "scalemass", color: Ink.moon) {
            HStack {
                Metric(value: glider.weights.last.map { Say.g($0.g) } ?? "—", label: glider.weights.last.map { "体重・\(Say.ago($0.at, now: now))" } ?? "体重")
                Metric(value: drift.map { ($0 >= 0 ? "+" : "−") + Say.pct(abs($0)) } ?? "—", label: "2週間の変化", color: (drift ?? 0) <= -5 ? Ink.alarm : Ink.text)
                Metric(value: room.map { Say.c($0.c) } ?? "—", label: "室温", color: room.map { Room.comfy.contains($0.c) ? Ink.text : Ink.glow } ?? Ink.text)
            }
            HStack(spacing: 8) {
                TextField("体重 g", text: $grams).keyboardType(.decimalPad).focused($typing)
                    .padding(9).background(Ink.dusk, in: RoundedRectangle(cornerRadius: 10))
                    .accessibilityIdentifier("grams")
                TextField("室温 ℃", text: $temp).keyboardType(.decimalPad).focused($typing)
                    .padding(9).background(Ink.dusk, in: RoundedRectangle(cornerRadius: 10))
                    .accessibilityIdentifier("room")
                Button("記録") {
                    if let v = Say.parse(grams), v > 10, v < 400 { context.insert(WeighIn(grams: v, glider: glider)) }
                    if let v = Say.parse(temp), v > 0, v < 45 { context.insert(RoomTemp(celsius: v, glider: glider)) }
                    grams = ""
                    temp = ""
                    typing = false
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("body-save")
            }
            Text("おとなは 95〜160g くらい。室温は 24〜28℃ が目安です。").font(.caption).foregroundStyle(.secondary)
        }
    }
}

/// 夜のようす（1日1件）：鳴き声・動き・毛。
struct MoodSheet: View {
    @Environment(\.modelContext) private var context
    let glider: Glider
    var beat = Beat()

    private var today: NightLog? { (glider.nights ?? []).first { When.same($0.day, Date()) } }

    private func entry() -> NightLog {
        if let t = today { return t }
        let n = NightLog(day: Date(), glider: glider)
        context.insert(n)
        return n
    }

    var body: some View {
        let _ = beat.marks
        let t = today
        Sheet(title: "夜のようす", symbol: "moon.zzz", color: Ink.moon) {
            Text("鳴き声").font(.caption).foregroundStyle(.secondary)
            Toggles(items: Voice.allCases, name: \.label, on: t?.voice, key: "voice") { v in
                let e = entry()
                e.voice = e.voice == v ? nil : v
            }
            Text("動き").font(.caption).foregroundStyle(.secondary)
            Toggles(items: Pace.allCases, name: \.label, on: t?.pace, key: "pace") { v in
                let e = entry()
                e.pace = e.pace == v ? nil : v
            }
            Text("毛").font(.caption).foregroundStyle(.secondary)
            Toggles(items: Fur.allCases, name: \.label, on: t?.fur, key: "fur") { v in
                let e = entry()
                e.fur = e.fur == v ? nil : v
            }
        }
    }
}

/// ふれあい：分を選んで記録。
struct BondSheet: View {
    @Environment(\.modelContext) private var context
    let glider: Glider
    var beat = Beat()
    @State private var minutes = 20

    var body: some View {
        let _ = beat.marks
        let now = Date()
        Sheet(title: "ふれあい", symbol: "heart", color: Ink.berry) {
            HStack {
                Metric(value: "\(Bond.week(glider.hugs, now: now))分", label: "この1週間")
                Metric(value: glider.hugs.last.map { Say.ago($0.at, now: now) } ?? "—", label: "前回")
            }
            HStack {
                Stepper("\(minutes)分", value: $minutes, in: 5...120, step: 5).accessibilityIdentifier("minutes")
                Button {
                    context.insert(Cuddle(minutes: minutes, glider: glider))
                } label: {
                    Label("ふれあった", systemImage: "hand.raised").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(Ink.berry)
                .accessibilityIdentifier("cuddle")
            }
            Text("部屋んぽやポーチでの持ち歩き。毎日少しずつが、なつくいちばんの近道です。").font(.caption).foregroundStyle(.secondary)
        }
    }
}
