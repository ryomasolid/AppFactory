import SwiftData
import SwiftUI

/// 「きょう」：気づき → ごはん → 体重 → 床材・温度 → 脱皮・休眠。
struct TodayScreen: View {
    @Query(sort: \Frog.slot) private var frogs: [Frog]
    @AppStorage(Focus.key) private var focus = ""
    var watch = Watch()

    var body: some View {
        let _ = watch.counts
        NavigationStack {
            ScrollView {
                if let f = Focus.of(frogs, focus) {
                    VStack(spacing: 14) {
                        FrogBar(frogs: frogs, focus: $focus)
                        HStack(spacing: 12) {
                            FrogFace(frog: f, size: 58)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(f.name).font(.title2.bold()).foregroundStyle(Swatch.ink)
                                Text("\(f.line.short)・\(f.lastGrams.map { Fmt.g($0) } ?? "体重未記録")・\(f.phase.label)・\(f.bedding.label)")
                                    .font(.subheadline).foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        let notes = Overview.notes(f, now: Date())
                        if !notes.isEmpty { VStack(spacing: 8) { ForEach(notes) { NoteRow(note: $0) } } }
                        if f.openNap == nil { FeedTile(frog: f) }
                        WeighTile(frog: f)
                        BedTile(frog: f)
                        RestTile(frog: f)
                    }
                    .padding(16)
                }
            }
            .background(Swatch.ground.ignoresSafeArea())
            .navigationTitle("きょう")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// ごはん：エサと結果を選んで記録。
struct FeedTile: View {
    @Environment(\.modelContext) private var context
    let frog: Frog
    var watch = Watch()
    @State private var prey = Prey.pellet

    var body: some View {
        let _ = watch.counts
        let now = Date()
        let next = Feeding.next(frog.bites, phase: frog.phase, now: now)
        Tile(title: "ごはん", glyph: "fork.knife", tint: Swatch.belly) {
            HStack {
                Big(text: Fmt.until(next, now: now), sub: "次のごはん（\(frog.phase.every)日に1回）", color: Cal.diff(now, next) == 0 ? Swatch.belly : Swatch.ink)
                Big(text: frog.bites.last(where: { $0.end == .ate }).map { Fmt.when($0.at, now: now) } ?? "—", sub: "最後に食べた")
            }
            Choice(all: Prey.allCases, title: \.label, picked: $prey, id: "prey", tint: Swatch.belly)
            HStack(spacing: 8) {
                ForEach(End.allCases) { e in
                    Button {
                        context.insert(MealRec(prey: prey, end: e, frog: frog))
                    } label: {
                        Text(e.label).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(Swatch.of(e))
                    .accessibilityIdentifier("end-\(e.rawValue)")
                }
            }
            Text("エサは目と目のあいだの幅くらいまで。食べたらピンセットはすぐ離して。").font(.caption).foregroundStyle(.secondary)
        }
    }
}

/// 体重：g で入れる。
struct WeighTile: View {
    @Environment(\.modelContext) private var context
    let frog: Frog
    var watch = Watch()
    @State private var text = ""
    @FocusState private var typing: Bool

    var body: some View {
        let _ = watch.counts
        let now = Date()
        Tile(title: "体重", glyph: "scalemass", tint: Swatch.leaf) {
            HStack {
                Big(text: frog.lastGrams.map { Fmt.g($0) } ?? "—", sub: frog.grams.last.map { "\(Fmt.when($0.at, now: now))に計測" } ?? "まだ記録がありません")
                Big(text: Weight.change(frog.grams, now: now).map { ($0 >= 0 ? "+" : "−") + Fmt.pct(abs($0)) } ?? "—", sub: "1か月の変化",
                    color: (Weight.change(frog.grams, now: now) ?? 0) <= -10 ? Swatch.red : Swatch.ink)
            }
            HStack(spacing: 10) {
                TextField("体重（g）", text: $text).keyboardType(.decimalPad).focused($typing)
                    .padding(9).background(Swatch.ground, in: RoundedRectangle(cornerRadius: 10))
                    .accessibilityIdentifier("grams")
                Button("記録") {
                    guard let v = Fmt.read(text), v > 0, v < 2000 else { return }
                    context.insert(WeighRec(grams: v, frog: frog))
                    text = ""
                    typing = false
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("grams-save")
            }
            Text("\(frog.phase.label)（\(frog.phase.range)）。体重でごはんの間隔の目安が変わります。").font(.caption).foregroundStyle(.secondary)
        }
    }
}

/// 床材の水換えと温度。
struct BedTile: View {
    @Environment(\.modelContext) private var context
    let frog: Frog
    var watch = Watch()
    @State private var text = ""
    @FocusState private var typing: Bool

    var body: some View {
        let _ = watch.counts
        let now = Date()
        let due = Bed.due(frog.wetDays, bedding: frog.bedding, now: now)
        let t = frog.temps.last
        Tile(title: "床材・温度", glyph: "drop.circle", tint: Swatch.water) {
            HStack {
                Big(text: Fmt.until(due, now: now), sub: "次の水換え（\(frog.bedding.label)）", color: Cal.diff(due, now) > 0 ? Swatch.belly : Swatch.ink)
                Big(text: t.map { Fmt.c($0.c) } ?? "—", sub: t.map { "温度・\(Fmt.when($0.at, now: now))" } ?? "温度",
                    color: t.map { Warmth.comfy.contains($0.c) ? Swatch.ink : Swatch.belly } ?? Swatch.ink)
            }
            HStack(spacing: 10) {
                Button {
                    context.insert(WetRec(frog: frog))
                } label: {
                    Label("水をかえた", systemImage: "arrow.triangle.2.circlepath").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Swatch.water)
                .accessibilityIdentifier("wet")
                TextField("温度 ℃", text: $text).keyboardType(.decimalPad).focused($typing)
                    .padding(9).background(Swatch.ground, in: RoundedRectangle(cornerRadius: 10))
                    .frame(width: 92)
                    .accessibilityIdentifier("heat")
                Button("記録") {
                    guard let v = Fmt.read(text), v > 0, v < 45 else { return }
                    context.insert(HeatRec(celsius: v, frog: frog))
                    text = ""
                    typing = false
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("heat-save")
            }
            Text("目安は 25〜28℃。床材の水はカルキを抜いて、温度を合わせて。").font(.caption).foregroundStyle(.secondary)
        }
    }
}

/// 脱皮と休眠。
struct RestTile: View {
    @Environment(\.modelContext) private var context
    let frog: Frog
    var watch = Watch()

    var body: some View {
        let _ = watch.counts
        let now = Date()
        let nap = frog.openNap
        Tile(title: "脱皮・休眠", glyph: "moon.zzz", tint: Swatch.mud) {
            HStack {
                Big(text: frog.shedDays.last.map { Fmt.when($0, now: now) } ?? "—", sub: "前の脱皮")
                Big(text: nap.map { "\(Cal.diff($0.from, now))日目" } ?? "起きている", sub: "休眠", color: nap == nil ? Swatch.ink : Swatch.mud)
            }
            HStack(spacing: 10) {
                Button {
                    if !frog.shedDays.contains(where: { Cal.same($0, now) }) { context.insert(ShedRec(frog: frog)) }
                } label: {
                    Label("脱皮した", systemImage: "sparkles").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(Swatch.mud)
                .accessibilityIdentifier("shed")
                Button {
                    if let nap { nap.to = Date() } else { context.insert(NapRec(frog: frog)) }
                } label: {
                    Label(nap == nil ? "休眠に入った" : "起きた", systemImage: nap == nil ? "moon" : "sun.max").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(Swatch.mud)
                .accessibilityIdentifier("nap")
            }
            Text("脱皮した皮は自分で食べます。休眠中はごはんの記録とお知らせを止めます。").font(.caption).foregroundStyle(.secondary)
        }
    }
}
