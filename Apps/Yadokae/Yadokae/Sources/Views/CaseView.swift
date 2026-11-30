import SwiftData
import SwiftUI

/// 「きょう」：気づき → 温度・湿度 → 水皿 → ごはん → 1匹ずつ（脱皮・引っ越し・ようす）。
struct CaseView: View {
    @Query(sort: \Habitat.rank) private var homes: [Habitat]
    @AppStorage(Current.key) private var current = ""
    var pulse = Pulse()

    var body: some View {
        let _ = pulse.sum
        NavigationStack {
            ScrollView {
                if let h = Current.of(homes, current) {
                    VStack(spacing: 14) {
                        HabitatSwitch(homes: homes, current: $current)
                        let signs = Digest.signs(h, now: Date())
                        if !signs.isEmpty { VStack(spacing: 8) { ForEach(signs) { SignRow(sign: $0) } } }
                        AirBox(home: h)
                        DishBox(home: h)
                        SnackBox(home: h)
                        ForEach(h.members) { YadoBox(yado: $0) }
                    }
                    .padding(16)
                }
            }
            .background(Palette.sand.ignoresSafeArea())
            .navigationTitle(Current.of(homes, current)?.title ?? "きょう")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// 温度と湿度をいっしょに入れる。
struct AirBox: View {
    @Environment(\.modelContext) private var context
    let home: Habitat
    var pulse = Pulse()
    @State private var temp = ""
    @State private var humid = ""
    @FocusState private var typing: Bool

    var body: some View {
        let _ = pulse.sum
        let now = Date()
        let last = home.airMarks.last
        Box(head: "温度・湿度", icon: "humidity.fill", color: Palette.mist) {
            HStack {
                Num(value: last.map { Fmt.deg($0.temp) } ?? "—", note: "温度（24〜28℃）",
                    color: last.map { Air.temps.contains($0.temp) ? Palette.ink : Palette.ochre } ?? Palette.ink)
                Num(value: last.map { Fmt.pct($0.humid) } ?? "—", note: "湿度（70〜80%）",
                    color: last.map { $0.humid < 60 ? Palette.danger : Air.humids.contains($0.humid) ? Palette.ink : Palette.ochre } ?? Palette.ink)
                Num(value: last.map { Fmt.ago($0.at, now: now) } ?? "—", note: last.map { "\(Fmt.hm($0.at)) に記録" } ?? "記録なし")
            }
            HStack(spacing: 8) {
                TextField("温度 ℃", text: $temp).keyboardType(.decimalPad).focused($typing)
                    .padding(9).background(Palette.sand, in: RoundedRectangle(cornerRadius: 10))
                    .accessibilityIdentifier("air-temp")
                TextField("湿度 %", text: $humid).keyboardType(.decimalPad).focused($typing)
                    .padding(9).background(Palette.sand, in: RoundedRectangle(cornerRadius: 10))
                    .accessibilityIdentifier("air-humid")
                Button("記録") {
                    guard let t = Fmt.number(temp), t > 0, t < 45, let w = Fmt.number(humid), w > 0, w <= 100 else { return }
                    context.insert(AirLog(temp: t, humid: w, home: home))
                    temp = ""
                    humid = ""
                    typing = false
                }
                .buttonStyle(.borderedProminent)
                .tint(Palette.mist)
                .accessibilityIdentifier("air-save")
            }
        }
    }
}

/// 水皿：真水と海水。
struct DishBox: View {
    @Environment(\.modelContext) private var context
    let home: Habitat
    var pulse = Pulse()

    var body: some View {
        let _ = pulse.sum
        let now = Date()
        let marks = home.dishMarks
        Box(head: "水皿", icon: "drop.fill", color: Palette.sea) {
            HStack {
                Num(value: Water.since(marks, salt: false, now: now).map { $0 == 0 ? "きょう" : "\($0)日前" } ?? "—", note: "真水をかえた")
                Num(value: Water.since(marks, salt: true, now: now).map { $0 == 0 ? "きょう" : "\($0)日前" } ?? "—", note: "海水をかえた")
            }
            HStack(spacing: 8) {
                ForEach(Dish.allCases) { d in
                    Button {
                        context.insert(DishLog(which: d, home: home))
                    } label: {
                        Text(d == .both ? "両方かえた" : d.label.replacingOccurrences(of: "だけ", with: "")).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(d == .both ? Palette.sea : Palette.mist)
                    .accessibilityIdentifier("dish-\(d.rawValue)")
                }
            }
            Text("真水はカルキ抜き、海水は人工海水を規定の濃さで。どちらも毎日が目安です。").font(.caption).foregroundStyle(.secondary)
        }
    }
}

/// ごはん：入れたものをタップ。
struct SnackBox: View {
    @Environment(\.modelContext) private var context
    let home: Habitat
    var pulse = Pulse()

    var body: some View {
        let _ = pulse.sum
        let now = Date()
        let today = home.snackMarks.filter { Days.same($0.at, now) }
        Box(head: "ごはん", icon: "leaf.fill", color: Palette.coral) {
            Tiles(values: Bite.allCases, text: \.label, picked: nil, tag: "bite", color: Palette.coral) { b in
                context.insert(SnackLog(menu: b, home: home))
            }
            Text(today.isEmpty ? "きょうはまだ。夕方に少し入れて、翌朝に残りを片づけましょう。" : "きょう：" + today.map(\.menu.label).joined(separator: "・"))
                .font(.caption).foregroundStyle(.secondary)
        }
    }
}

/// 1匹：脱皮（潜った・出てきた）・引っ越し・ようす。
struct YadoBox: View {
    @Environment(\.modelContext) private var context
    let yado: Yado
    var pulse = Pulse()

    private var today: PeekLog? { (yado.peeks ?? []).first { Days.same($0.day, Date()) } }

    private func entry() -> PeekLog {
        if let t = today { return t }
        let p = PeekLog(day: Date(), yado: yado)
        context.insert(p)
        return p
    }

    var body: some View {
        let _ = pulse.sum
        let now = Date()
        let open = yado.openDig
        let spans = Crab.spans(yado.digMarks)
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                YadoFace(yado: yado, size: 48)
                VStack(alignment: .leading, spacing: 2) {
                    Text(yado.name).font(.headline).foregroundStyle(Palette.ink)
                    Text("\(yado.kind.short)・\(yado.size.short)").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if let open {
                    Text("脱皮中 \(Days.count(open.down, now))日目").font(.caption.bold())
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Palette.ochre.opacity(0.16), in: Capsule()).foregroundStyle(Palette.ochre)
                }
            }
            HStack {
                Num(value: spans.last.map { "\($0)日" } ?? "—", note: "前回の脱皮")
                Num(value: yado.shellDays.last.map { Fmt.ago($0, now: now) } ?? "—", note: "貝殻の引っ越し")
            }
            HStack(spacing: 8) {
                Button {
                    if let open { open.up = Date() } else { context.insert(DigLog(yado: yado)) }
                } label: {
                    Label(open == nil ? "潜った" : "出てきた", systemImage: open == nil ? "arrow.down.to.line" : "arrow.up.to.line").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Palette.ochre)
                .accessibilityIdentifier("dig-\(yado.name)")
                Button {
                    context.insert(ShellLog(yado: yado))
                } label: {
                    Label("引っ越した", systemImage: "arrow.triangle.swap").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(Palette.coral)
                .accessibilityIdentifier("shell-\(yado.name)")
            }
            if open == nil {
                let t = today
                Tiles(values: Feeler.allCases, text: \.label, picked: t?.feeler, tag: "feeler-\(yado.name)", columns: 2, color: Palette.mist) { v in
                    let e = entry()
                    e.feeler = e.feeler == v ? nil : v
                }
                Tiles(values: Leg.allCases, text: \.label, picked: t?.leg, tag: "leg-\(yado.name)", color: Palette.mist) { v in
                    let e = entry()
                    e.leg = e.leg == v ? nil : v
                }
                Tiles(values: Mood.allCases, text: \.label, picked: t?.mood, tag: "mood-\(yado.name)", color: Palette.mist) { v in
                    let e = entry()
                    e.mood = e.mood == v ? nil : v
                }
            } else {
                Text("潜っているあいだは掘り起こさないで。出てきたら「出てきた」を押してください。").font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Palette.ink.opacity(0.06)))
    }
}
