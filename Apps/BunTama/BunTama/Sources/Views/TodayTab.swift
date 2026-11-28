import SwiftData
import SwiftUI

/// 「きょう」：気づき → 明るい時間 → 発情のサイン → たまご → 換羽 → 体重。
struct TodayTab: View {
    @Query(sort: \Bird.order) private var birds: [Bird]
    @Query(sort: \LightLog.day) private var lights: [LightLog]
    @AppStorage(Current.key) private var current = ""
    var changes = Changes()

    var body: some View {
        NavigationStack {
            ScrollView {
                let _ = changes.stamp
                if let bird = Current.pick(birds, current) {
                    VStack(spacing: 14) {
                        BirdSwitch(all: birds, current: $current)
                        Headline(bird: bird)
                        let notes = Lookout.all(input(bird), now: Date())
                        if !notes.isEmpty {
                            VStack(spacing: 8) { ForEach(notes) { NoticeRow(notice: $0) } }
                        }
                        LightPanel(logs: lights)
                        SignPanel(bird: bird)
                        if bird.mayLay { EggPanel(bird: bird) }
                        MoultPanel(bird: bird)
                        WeightPanel(bird: bird)
                    }
                    .padding(16)
                }
            }
            .background(Palette.shell.ignoresSafeArea())
            .navigationTitle("きょう")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func input(_ b: Bird) -> Lookout.Input {
        Lookout.Input(sex: b.sex, hasNest: b.hasNest, marks: b.signHistory, eggs: b.layings, sits: b.sits,
                      moults: b.moultSpans, grams: b.grams, lights: lights.map(\.entry), plan: Schedule.plan)
    }
}

private struct Headline: View {
    let bird: Bird

    var body: some View {
        HStack(spacing: 12) {
            BirdIcon(bird: bird, size: 52)
            VStack(alignment: .leading, spacing: 2) {
                Text(bird.name).font(.title2.bold()).foregroundStyle(Palette.ink)
                Text(bird.caption).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            Text(Date().formatted(.dateTime.month().day().weekday(.abbreviated)))
                .font(.subheadline).foregroundStyle(.secondary)
        }
    }
}

// MARK: - 明るい時間

struct LightPanel: View {
    @Environment(\.modelContext) private var context
    let logs: [LightLog]
    @State private var editing: LightLog?

    private var today: LightLog? { logs.first { Calendar.current.isDateInToday($0.day) } }

    var body: some View {
        let plan = Schedule.plan
        let now = Date()
        let avg = Daylight.weekAverage(logs.map(\.entry), plan: plan, now: now)
        let lv = Daylight.level(avg)
        Panel(title: "明るい時間", symbol: "sun.max") {
            HStack(spacing: 10) {
                stamp(label: "おはよう", sub: "明るくした", time: today?.onAt, icon: "sunrise.fill", tint: Palette.sun, id: "light-on") { log in
                    log.onAt = Date()
                }
                stamp(label: "おやすみ", sub: "カバーをかけた", time: today?.offAt, icon: "moon.fill", tint: Palette.night, id: "light-off") { log in
                    log.offAt = Date()
                }
            }
            if let t = today, let h = Daylight.hours(t.entry, plan: plan), t.onAt != nil, t.offAt != nil {
                Text("きょうは \(Daylight.text(h))（\(Daylight.label(Daylight.level(h)))）")
                    .font(.subheadline).foregroundStyle(Palette.of(Daylight.level(h)))
            } else if let so = Daylight.soFar(today?.entry, now: now), let on = today?.onAt {
                let goal = on.addingTimeInterval(Daylight.goal * 3600)
                Text("明るくなって \(Daylight.text(so))。12時間になるのは \(Fmt.time(goal))")
                    .font(.subheadline).foregroundStyle(Palette.ink)
            }
            HStack {
                Figure(value: Daylight.text(avg), caption: "7日の平均", tint: Palette.of(lv))
                Figure(value: "12時間まで", caption: "発情をおさえる目安")
            }
            if today != nil {
                Button("きょうの時刻を直す") { editing = today }.font(.footnote)
            }
        }
        .sheet(item: $editing) { LightSheet(log: $0) }
    }

    private func stamp(label: String, sub: String, time: Date?, icon: String, tint: Color, id: String, set: @escaping (LightLog) -> Void) -> some View {
        Button {
            let log = today ?? {
                let l = LightLog(day: Date())
                context.insert(l)
                return l
            }()
            set(log)
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.title2).foregroundStyle(tint)
                Text(label).font(.subheadline.bold()).foregroundStyle(Palette.ink)
                Text(time.map(Fmt.time) ?? sub).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(tint.opacity(time == nil ? 0.12 : 0.24), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }
}

// MARK: - 発情のサイン

struct SignPanel: View {
    @Environment(\.modelContext) private var context
    let bird: Bird

    var changes = Changes()

    private var todayRecord: SignDay? { (bird.signDays ?? []).first { Calendar.current.isDateInToday($0.day) } }

    var body: some View {
        let _ = changes.stamp
        let on = todayRecord?.signs ?? []
        let read = Heat.read(bird.signHistory, now: Date())
        Panel(title: "きょうの発情サイン", symbol: "heart") {
            Text("見えたものをタップ。7日のうちの日数で強さを見ます。")
                .font(.caption).foregroundStyle(.secondary)
            FlowChips(items: HeatSign.shown(for: bird.sex), isOn: { on.contains($0) }, label: \.label, id: { "sign-\($0.rawValue)" }) { s in
                toggle(s, in: on)
            }
            HStack {
                Figure(value: Heat.label(read.level), caption: "このごろ", tint: Palette.of(read.level))
                Figure(value: "\(read.days)日", caption: "7日のうちサインがあった日")
            }
        }
    }

    private func toggle(_ s: HeatSign, in on: Set<HeatSign>) {
        var next = on
        if next.contains(s) { next.remove(s) } else { next.insert(s) }
        if let r = todayRecord {
            if next.isEmpty { context.delete(r) } else { r.signs = next }
        } else {
            context.insert(SignDay(day: Date(), signs: next, bird: bird))
        }
    }
}

/// 折り返して並ぶチップ。
struct FlowChips<Item: Hashable>: View {
    let items: [Item]
    let isOn: (Item) -> Bool
    let label: KeyPath<Item, String>
    let id: (Item) -> String
    let tap: (Item) -> Void

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
            ForEach(items, id: \.self) { item in
                let on = isOn(item)
                Button { tap(item) } label: {
                    HStack(spacing: 6) {
                        Image(systemName: on ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(on ? Palette.beak : Palette.slate)
                        Text(item[keyPath: label]).font(.footnote).foregroundStyle(Palette.ink)
                            .lineLimit(2).multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 10).padding(.vertical, 9)
                    .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                    .background(on ? Palette.beak.opacity(0.12) : Palette.shell, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(id(item))
            }
        }
    }
}

// MARK: - たまご

struct EggPanel: View {
    @Environment(\.modelContext) private var context
    let bird: Bird
    @State private var adding = false
    var changes = Changes()

    var body: some View {
        let _ = changes.stamp
        let now = Date()
        let run = Clutch.current(bird.layings, now: now)
        let sit = Clutch.sitting(bird.sits, now: now)
        Panel(title: "たまご", symbol: "oval.portrait") {
            if let run {
                Text("いま \(run.eggs.count)個目（\(Fmt.ago(run.last))）・\(Fmt.day(run.first))から")
                    .font(.subheadline).foregroundStyle(Palette.ink)
            } else if let last = bird.layings.last {
                Text("最後の卵は \(Fmt.day(last.at))（\(Days.between(last.at, now))日前）")
                    .font(.subheadline).foregroundStyle(.secondary)
            } else {
                Text("まだ卵の記録はありません").font(.subheadline).foregroundStyle(.secondary)
            }
            HStack(spacing: 10) {
                Button { adding = true } label: {
                    Label("卵を産んだ", systemImage: "plus").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("egg-add")
                Button {
                    if let open = (bird.sittings ?? []).first(where: { $0.until == nil }) {
                        open.until = Date()
                    } else {
                        context.insert(Sitting(from: Date(), bird: bird))
                    }
                } label: {
                    Text(sit == nil ? "抱卵をはじめた" : "卵を下げた").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("sit-toggle")
            }
            if let sit { Text("抱卵 \(sit)日目").font(.footnote).foregroundStyle(.secondary) }
        }
        .sheet(isPresented: $adding) { EggSheet(bird: bird, egg: nil) }
    }
}

// MARK: - 換羽

struct MoultPanel: View {
    @Environment(\.modelContext) private var context
    let bird: Bird
    var changes = Changes()

    var body: some View {
        let _ = changes.stamp
        let days = Moulting.openDays(bird.moultSpans, now: Date())
        Panel(title: "換羽", symbol: "leaf") {
            HStack {
                if let days {
                    Figure(value: "\(days)日目", caption: "換羽中", tint: days > Moulting.longDays ? Palette.sun : Palette.ink)
                } else if let last = bird.moultSpans.last {
                    Figure(value: Fmt.day(last.until ?? last.from), caption: "前の換羽が終わった日")
                } else {
                    Figure(value: "—", caption: "記録なし")
                }
                if let u = Moulting.usualLength(bird.moultSpans) { Figure(value: "\(u)日", caption: "ふだんの長さ") }
            }
            Button {
                if let open = (bird.moults ?? []).first(where: { $0.until == nil }) {
                    open.until = Date()
                } else {
                    context.insert(Moult(from: Date(), bird: bird))
                }
            } label: {
                Text(days == nil ? "羽が抜けはじめた" : "換羽が終わった").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("moult-toggle")
        }
    }
}

// MARK: - 体重

struct WeightPanel: View {
    @Environment(\.modelContext) private var context
    let bird: Bird
    @State private var text = ""
    @FocusState private var focused: Bool
    var changes = Changes()

    var body: some View {
        let _ = changes.stamp
        let read = Mass.read(bird.grams)
        Panel(title: "体重", symbol: "scalemass") {
            HStack {
                if let read {
                    Figure(value: Grams.text(read.latest.g), caption: Fmt.ago(read.latest.at))
                    if let usual = read.usual, let r = read.ratio {
                        Figure(value: Grams.pct(r), caption: "ふだん \(Grams.text(usual))", tint: r <= Mass.watchDrop ? Palette.beak : Palette.ink)
                    }
                } else {
                    Figure(value: "—", caption: "まだ記録がありません")
                }
            }
            HStack {
                TextField("きょうの体重（g）", text: $text)
                    .keyboardType(.decimalPad)
                    .focused($focused)
                    .padding(10)
                    .background(Palette.shell, in: RoundedRectangle(cornerRadius: 10))
                    .accessibilityIdentifier("grams")
                Button("記録") {
                    guard let g = Grams.parse(text) else { return }
                    context.insert(Scale(grams: g, bird: bird))
                    text = ""
                    focused = false
                }
                .buttonStyle(.borderedProminent)
                .disabled(Grams.parse(text) == nil)
                .accessibilityIdentifier("save-grams")
            }
        }
    }
}
