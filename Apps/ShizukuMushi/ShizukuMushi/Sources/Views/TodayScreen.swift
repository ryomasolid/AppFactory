import SwiftData
import SwiftUI

/// 「きょう」：気づき → しずく（霧吹き・飲んだ）→ ごはん（次のダスティング）→ からだチェック → 温度・体重。
struct TodayScreen: View {
    @Query(sort: \Chameleon.position) private var all: [Chameleon]
    @AppStorage(Selected.key) private var selected = ""
    var refresh = Refresh()

    var body: some View {
        let _ = refresh.token
        NavigationStack {
            ScrollView {
                if let c = Selected.find(all, selected) {
                    VStack(spacing: 14) {
                        ChamSwitch(all: all, selected: $selected)
                        HStack(spacing: 12) {
                            ChamAvatar(cham: c, size: 52)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(c.name).font(.title2.bold()).foregroundStyle(Leaf.ink)
                                Text(c.line).font(.subheadline).foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        let hints = Overview.hints(c, now: Date())
                        if !hints.isEmpty { VStack(spacing: 8) { ForEach(hints) { HintRow(hint: $0) } } }
                        DropTile(cham: c)
                        FeedTile(cham: c)
                        CheckTile(cham: c)
                        MeasureTile(cham: c)
                    }
                    .padding(16)
                }
            }
            .background(Leaf.ground.ignoresSafeArea())
            .navigationTitle("きょう")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// しずく：きょうの霧吹きの回数と、飲むのを見たか。
struct DropTile: View {
    @Environment(\.modelContext) private var context
    let cham: Chameleon
    var refresh = Refresh()
    @State private var method = MistMethod.spray

    var body: some View {
        let _ = refresh.token
        let now = Date()
        let today = (cham.mists ?? []).filter { Day.same($0.at, now) }.sorted { $0.at < $1.at }
        let target = cham.species.mistsPerDay
        let saw = today.contains { $0.sawDrinking }
        Tile(title: "しずく", symbol: "drop.fill", color: Leaf.drop) {
            HStack(spacing: 8) {
                ForEach(0..<max(target, today.count), id: \.self) { i in
                    Image(systemName: i < today.count ? "drop.fill" : "drop")
                        .font(.title2)
                        .foregroundStyle(i < today.count ? Leaf.drop : Color.secondary.opacity(0.4))
                }
                Spacer()
                Text("\(today.count) / \(target)回").font(.headline.monospacedDigit()).foregroundStyle(Leaf.ink)
            }
            if !today.isEmpty {
                Text(today.map { Fmt.time($0.at) }.joined(separator: "・")).font(.caption).foregroundStyle(.secondary)
            }
            ChipRow(items: MistMethod.allCases, label: \.label, selected: method, tag: "method") { method = $0 }
            HStack(spacing: 10) {
                Button {
                    context.insert(Mist(method: method, chameleon: cham))
                } label: {
                    Label("霧吹きした", systemImage: "plus").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Leaf.drop)
                .accessibilityIdentifier("mist-add")
                Button {
                    if let last = today.last {
                        last.sawDrinking.toggle()
                    } else {
                        context.insert(Mist(method: method, sawDrinking: true, chameleon: cham))
                    }
                } label: {
                    Label(saw ? "飲んでいた" : "飲むのを見た", systemImage: saw ? "checkmark.circle.fill" : "eye").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(saw ? Leaf.green : Leaf.drop)
                .accessibilityIdentifier("saw-drink")
            }
            if let d = Hydration.daysSinceDrink(cham.mistTimes, now: now) {
                Text(d == 0 ? "きょう飲むのを見ました" : "最後に飲むのを見たのは\(d)日前").font(.footnote).foregroundStyle(.secondary)
            }
        }
    }
}

/// ごはん：次にまぶすもの・虫・数。
struct FeedTile: View {
    @Environment(\.modelContext) private var context
    let cham: Chameleon
    var refresh = Refresh()
    @State private var insect = Insect.cricket
    @State private var count = 5
    @State private var dust: Dust?

    var body: some View {
        let _ = refresh.token
        let now = Date()
        let suggested = Dusting.next(cham.feedTimes, now: now)
        let chosen = dust ?? suggested
        let next = Meals.nextDay(cham.feedTimes, months: cham.months, now: now)
        Tile(title: "ごはん", symbol: "ant.fill") {
            HStack {
                Num(value: Day.count(now, next) <= 0 ? "きょう" : Fmt.day(next), label: "次のごはん（\(Meals.interval(months: cham.months))日ごと）")
                Num(value: suggested.label, label: "次にまぶすもの", color: Leaf.tint(suggested))
            }
            Picker("虫", selection: $insect) {
                ForEach(Insect.allCases) { Text($0.label).tag($0) }
            }
            .pickerStyle(.menu)
            Stepper("数 \(count)匹", value: $count, in: 1...40)
            ChipRow(items: Dust.allCases, label: \.short, selected: chosen, tag: "dust") { dust = $0 }
            Button {
                context.insert(Feeding(insect: insect, count: count, dust: chosen, chameleon: cham))
                dust = nil
            } label: {
                Label("あげた（\(chosen.short)）", systemImage: "checkmark").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("feed-add")
            if let last = cham.feedTimes.last {
                Text("前回：\(Fmt.ago(last.at, now: now))・\(last.dust.label)").font(.footnote).foregroundStyle(.secondary)
            }
        }
        .onAppear { if cham.feedTimes.isEmpty { count = cham.months.map { $0 < 6 ? 8 : 5 } ?? 5 } }
    }
}

/// からだチェック：尿酸の色・目・体の色。
struct CheckTile: View {
    @Environment(\.modelContext) private var context
    let cham: Chameleon
    var refresh = Refresh()

    private var today: BodyCheck? { (cham.checks ?? []).first { Day.same($0.day, Date()) } }

    private func record() -> BodyCheck {
        if let t = today { return t }
        let c = BodyCheck(day: Date(), chameleon: cham)
        context.insert(c)
        return c
    }

    var body: some View {
        let _ = refresh.token
        let t = today
        Tile(title: "からだチェック", symbol: "eye") {
            Text("尿酸（フンの白いところ）").font(.caption).foregroundStyle(.secondary)
            ChipRow(items: Urate.allCases, label: \.label, selected: t?.urate, tag: "urate") { v in
                let r = record()
                r.urate = r.urate == v ? nil : v
            }
            Text("目").font(.caption).foregroundStyle(.secondary)
            ChipRow(items: EyeState.allCases, label: \.label, selected: t?.eye, tag: "eye") { v in
                let r = record()
                r.eye = r.eye == v ? nil : v
            }
            Text("体の色").font(.caption).foregroundStyle(.secondary)
            ChipRow(items: BodyTone.allCases, label: \.label, selected: t?.tone, tag: "tone") { v in
                let r = record()
                r.tone = r.tone == v ? nil : v
            }
        }
    }
}

/// 温度と体重。
struct MeasureTile: View {
    @Environment(\.modelContext) private var context
    let cham: Chameleon
    var refresh = Refresh()
    @State private var basking = ""
    @State private var ambient = ""
    @State private var night = ""
    @State private var grams = ""
    @FocusState private var focus: Bool

    var body: some View {
        let _ = refresh.token
        let s = cham.species
        Tile(title: "温度・体重", symbol: "thermometer.sun") {
            HStack(spacing: 8) {
                field("ホットスポット", $basking, "basking")
                field("ケージの中", $ambient, "ambient")
                field("夜", $night, "night")
            }
            Text("目安：ホットスポット \(Fmt.c(s.basking.lowerBound))〜\(Fmt.c(s.basking.upperBound))・中 \(Fmt.c(s.ambient.lowerBound))〜\(Fmt.c(s.ambient.upperBound))・夜 \(Fmt.c(s.night.lowerBound))〜\(Fmt.c(s.night.upperBound))")
                .font(.caption).foregroundStyle(.secondary)
            Button("温度を記録") {
                let b = Fmt.num(basking), a = Fmt.num(ambient), n = Fmt.num(night)
                guard b != nil || a != nil || n != nil else { return }
                context.insert(CageTemp(basking: b, ambient: a, night: n, chameleon: cham))
                basking = ""; ambient = ""; night = ""
                focus = false
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("save-temp")
            Divider()
            HStack {
                field("体重（g）", $grams, "grams")
                Button("記録") {
                    guard let g = Fmt.num(grams), g > 0, g < 1000 else { return }
                    context.insert(WeightLog(grams: g, chameleon: cham))
                    grams = ""
                    focus = false
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("save-grams")
                if let w = cham.weightMarks.last { Num(value: Fmt.g(w.grams), label: Fmt.ago(w.at)) }
            }
        }
    }

    private func field(_ title: String, _ text: Binding<String>, _ id: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption2).foregroundStyle(.secondary)
            TextField("—", text: text)
                .keyboardType(.decimalPad)
                .focused($focus)
                .padding(8)
                .background(Leaf.ground, in: RoundedRectangle(cornerRadius: 9))
                .accessibilityIdentifier(id)
        }
    }
}
