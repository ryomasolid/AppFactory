import SwiftData
import SwiftUI

/// 「きょう」：気づき → ビタミンC → 体重・部屋 → ようす。
struct TodayView: View {
    @Query(sort: \Cavy.order) private var herd: [Cavy]
    @AppStorage(Focus.key) private var focus = ""
    @AppStorage(Pellet.openedKey) private var opened = 0.0
    var pulse = Pulse()

    var body: some View {
        let _ = pulse.counts
        NavigationStack {
            ScrollView {
                if let c = Focus.pick(herd, focus) {
                    VStack(spacing: 14) {
                        HerdPicker(herd: herd, focus: $focus)
                        HStack(spacing: 12) {
                            CavyFace(cavy: c, size: 58)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(c.name).font(.title2.bold()).foregroundStyle(Tone.ink)
                                Text("\(c.breed.short)・\(c.sex.label)\(c.grams.last.map { "・\(Fmt.g($0.value))" } ?? "")")
                                    .font(.subheadline).foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        let list = Digest.notices(c, pelletOpened: opened > 0 ? Date(timeIntervalSince1970: opened) : nil, now: Date())
                        if !list.isEmpty { VStack(spacing: 8) { ForEach(list) { NoticeRow(notice: $0) } } }
                        VitaminCard(cavy: c)
                        BodyCard(cavy: c)
                        LookCard(cavy: c)
                    }
                    .padding(16)
                }
            }
            .background(Tone.straw.ignoresSafeArea())
            .navigationTitle("きょう")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// ビタミンC：野菜を選んで g、ペレットを g、サプリを mg で。
struct VitaminCard: View {
    @Environment(\.modelContext) private var context
    @AppStorage(Pellet.mgKey) private var pelletMg = 0.0
    let cavy: Cavy
    var pulse = Pulse()
    @State private var source = Source.veggie
    @State private var food = Food.redPepper
    @State private var grams = 15.0
    @State private var tabletMg = 25.0

    private var mg: Double {
        switch source {
        case .veggie: food.mg(grams)
        case .pellet: pelletMg * grams / 100
        case .tablet: tabletMg
        }
    }

    var body: some View {
        let _ = pulse.counts
        let now = Date()
        let got = Vita.total(cavy.doses, on: now)
        let need = cavy.need
        let todays = (cavy.servings ?? []).filter { Day.same($0.at, now) }.sorted { $0.at < $1.at }
        Card(title: "ビタミンC", icon: "leaf.fill", accent: Tone.citrus) {
            HStack(alignment: .firstTextBaseline) {
                Text(Fmt.mg(got)).font(.title.bold().monospacedDigit()).foregroundStyle(got >= need ? Tone.leaf : Tone.citrus)
                Text("／ 目安 \(Fmt.mg(need))").font(.subheadline).foregroundStyle(.secondary)
                Spacer()
                if got >= need { Label("たりた", systemImage: "checkmark.circle.fill").font(.caption.bold()).foregroundStyle(Tone.leaf) }
            }
            NeedBar(value: got, need: need)
            if !todays.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(todays) { s in
                        HStack {
                            Circle().fill(Tone.of(s.source)).frame(width: 8, height: 8)
                            Text(s.caption).font(.caption).foregroundStyle(Tone.ink)
                            Spacer()
                            Text(Fmt.mg(s.mg)).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            Divider()
            Picker("もと", selection: $source) {
                ForEach(Source.allCases) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("source")
            switch source {
            case .veggie:
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 6) {
                    ForEach(Food.allCases) { f in
                        Button { food = f } label: {
                            Text(f.label).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.6)
                                .frame(maxWidth: .infinity).padding(.vertical, 8)
                                .background(food == f ? Tone.leaf : Tone.straw, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                                .foregroundStyle(food == f ? .white : Tone.ink)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("food-\(f.rawValue)")
                    }
                }
                Stepper("\(Fmt.num(grams))g（\(Fmt.mg(mg))）", value: $grams, in: 5...200, step: 5).font(.subheadline).accessibilityIdentifier("grams-step")
            case .pellet:
                Stepper("\(Fmt.num(grams))g（\(Fmt.mg(mg))）", value: $grams, in: 5...200, step: 5).font(.subheadline)
                if pelletMg <= 0 {
                    Text("「設定」でペレットの袋に書かれたビタミンCの量を入れると、mg が計算されます。").font(.caption).foregroundStyle(Tone.citrus)
                }
            case .tablet:
                Stepper("\(Fmt.mg(tabletMg))", value: $tabletMg, in: 5...200, step: 5).font(.subheadline)
            }
            Button {
                context.insert(Serving(source: source, food: source == .veggie ? food : nil, amount: source == .tablet ? 0 : grams, mg: mg, cavy: cavy))
            } label: {
                Label("あげた", systemImage: "plus").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(Tone.citrus)
            .accessibilityIdentifier("serve")
            Text("目安は体重1kgあたり1日\(Int(cavy.boost ? Vita.boostPerKg : Vita.perKg))mg。野菜の mg は 100g あたりの量から計算しています。")
                .font(.caption).foregroundStyle(.secondary)
        }
    }
}

/// 体重と部屋（温度・湿度）。
struct BodyCard: View {
    @Environment(\.modelContext) private var context
    let cavy: Cavy
    var pulse = Pulse()
    @State private var grams = ""
    @State private var temp = ""
    @State private var humidity = ""
    @FocusState private var typing: Bool

    private func field(_ hint: String, _ text: Binding<String>, _ id: String) -> some View {
        TextField(hint, text: text).keyboardType(.decimalPad).focused($typing)
            .padding(9).background(Tone.straw, in: RoundedRectangle(cornerRadius: 10))
            .accessibilityIdentifier(id)
    }

    var body: some View {
        let _ = pulse.counts
        let now = Date()
        let ch = Heft.change(cavy.grams)
        let air = cavy.airs.last
        Card(title: "体重・部屋", icon: "scalemass", accent: Tone.leaf) {
            HStack {
                Stat(value: cavy.grams.last.map { Fmt.g($0.value) } ?? "—", caption: cavy.grams.last.map { "体重・\(Fmt.since($0.at, now: now))" } ?? "体重")
                Stat(value: ch.map { ($0 >= 0 ? "+" : "−") + Fmt.pct(abs($0)) } ?? "—", caption: "2週間の変化", color: (ch ?? 0) <= -5 ? Tone.danger : Tone.ink)
                Stat(value: air.map { Fmt.c($0.temp) } ?? "—", caption: air?.humidity.map { "湿度 \(Fmt.num($0))%" } ?? "室温",
                     color: air.map { Room.comfy.contains($0.temp) ? Tone.ink : Tone.caution } ?? Tone.ink)
            }
            HStack(spacing: 8) {
                field("体重 g", $grams, "grams")
                field("室温 ℃", $temp, "temp")
                field("湿度 %", $humidity, "humidity")
            }
            Button {
                if let v = Fmt.read(grams), v > 50, v < 3000 { context.insert(BodyCheck(grams: v, cavy: cavy)) }
                if let v = Fmt.read(temp), v > -5, v < 45 {
                    let h = Fmt.read(humidity).flatMap { $0 >= 0 && $0 <= 100 ? $0 : nil }
                    context.insert(Climate(celsius: v, humidity: h, cavy: cavy))
                }
                grams = ""
                temp = ""
                humidity = ""
                typing = false
            } label: {
                Text("記録").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("body-save")
            Text("おとなは 700〜1200g くらい。部屋は 18〜26℃・湿度 40〜60% が目安です。").font(.caption).foregroundStyle(.secondary)
        }
    }
}

/// その日のようす（1日1件）：牧草・食べ方・毛と皮膚・歩き方。
struct LookCard: View {
    @Environment(\.modelContext) private var context
    let cavy: Cavy
    var pulse = Pulse()

    private var today: Daily? { (cavy.dailies ?? []).first { Day.same($0.day, Date()) } }

    private func entry() -> Daily {
        if let t = today { return t }
        let d = Daily(day: Date(), cavy: cavy)
        context.insert(d)
        return d
    }

    var body: some View {
        let _ = pulse.counts
        let t = today
        Card(title: "きょうのようす", icon: "pawprint.fill", accent: Tone.pellet) {
            Text("牧草の減り").font(.caption).foregroundStyle(.secondary)
            Choice(options: Hay.allCases, title: \.label, picked: t?.hay, tag: "hay") { v in
                let e = entry()
                e.hay = e.hay == v ? nil : v
            }
            Text("食べ方").font(.caption).foregroundStyle(.secondary)
            Choice(options: Mouth.allCases, title: \.label, picked: t?.mouth, tag: "mouth") { v in
                let e = entry()
                e.mouth = e.mouth == v ? nil : v
            }
            Text("毛と皮膚").font(.caption).foregroundStyle(.secondary)
            Choice(options: Skin.allCases, title: \.label, picked: t?.skin, tag: "skin") { v in
                let e = entry()
                e.skin = e.skin == v ? nil : v
            }
            Text("動き").font(.caption).foregroundStyle(.secondary)
            Choice(options: Gait.allCases, title: \.label, picked: t?.gait, tag: "gait") { v in
                let e = entry()
                e.gait = e.gait == v ? nil : v
            }
        }
    }
}
