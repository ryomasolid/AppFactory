import StoreKit
import SwiftUI

/// ホーム。きょうのたまごと、きょうのひとこと。
struct EggRoom: View {
    @Environment(CoopBook.self) private var coop
    @Environment(\.requestReview) private var requestReview
    @AppStorage("review.step") private var step = 0
    @State private var chosen: Egg?
    @State private var writing = false
    @State private var lighting = false
    @State private var prefs = false

    var body: some View {
        let today = Date(), r = Reckon(data: coop.data), eggs = coop.eggs(on: today), note = coop.note(today)
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    HStack(alignment: .bottom) {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(today.say("M月d日 EEEE")).font(.subheadline.weight(.semibold)).foregroundStyle(Straw.quiet)
                            HStack(alignment: .firstTextBaseline, spacing: 4) { Text("\(eggs.count)").font(.system(size: 72, weight: .black)).contentTransition(.numericText()).accessibilityIdentifier("count"); Text("こ").font(.title.bold()) }
                            Text(eggs.isEmpty ? "きょうのたまごは まだ" : "きょうのたまご").font(.headline)
                        }
                        Spacer()
                        HStack(alignment: .bottom, spacing: -26) { ForEach(coop.data.quails.prefix(3)) { QuailArt(coat: $0.coat).frame(width: 92, height: 92) } }
                    }
                    Tray(eggs: eggs, add: gather, tap: { chosen = $0 })
                    Button("たまごをひろった") { gather() }.buttonStyle(YolkButton()).accessibilityIdentifier("gather")
                    ForEach(r.advice) { AdviceCard(a: $0) }
                    Button { writing = true } label: { NoteFace(note: note, empty: "きょうのようすを書く") }.buttonStyle(.plain).accessibilityIdentifier("write")
                    HStack(spacing: 10) {
                        fact("この7日間", "\(r.recent(7).count)こ")
                        fact("メス1羽あたり", r.perHen.map { String(format: "週%.1fこ", $0) } ?? "—")
                        fact("つづけて", "\(r.streak)日")
                    }
                    Button { lighting = true } label: { LightFace(r: r) }.buttonStyle(.plain).accessibilityIdentifier("light")
                }
                .padding(16)
            }
            .background(Straw.mist).navigationTitle("ころたま").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("設定", systemImage: "gearshape") { prefs = true }.accessibilityIdentifier("prefs") }
        }
        .sheet(item: $chosen) { ShellSheet(egg: $0) }
        .sheet(isPresented: $writing) { NoteSheet(day: Date()) }
        .sheet(isPresented: $lighting) { LightSheet() }
        .sheet(isPresented: $prefs) { PrefsRoom() }
        .sensoryFeedback(.impact, trigger: eggs.count)
    }

    private func gather() {
        withAnimation(.bouncy) { coop.pick(on: Date()) }
        // 10こ・100こをひろった、うれしい時だけ
        let n = coop.data.eggs.count
        if (step == 0 && n >= 10) || (step == 1 && n >= 100), Reckon(data: coop.data).advice.allSatisfy({ !$0.grave }) { step += 1; requestReview() }
    }

    private func fact(_ t: String, _ v: String) -> some View {
        VStack(alignment: .leading, spacing: 4) { Text(t).font(.caption).foregroundStyle(Straw.quiet); Text(v).font(.headline.weight(.heavy)).minimumScaleFactor(0.7).lineLimit(1) }
            .padding(12).frame(maxWidth: .infinity, alignment: .leading).background(.white, in: RoundedRectangle(cornerRadius: 14)).accessibilityElement(children: .combine)
    }
}

struct NoteFace: View {
    @Environment(CoopBook.self) private var coop
    var note: Note
    var empty: String
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let p = note.photo, let ui = coop.image(p) { Color.clear.frame(height: 190).overlay { Image(uiImage: ui).resizable().scaledToFill() }.clipShape(RoundedRectangle(cornerRadius: 10)).accessibilityLabel("写真") }
            HStack(alignment: .top) {
                Text(note.words.isEmpty ? (note.blank ? empty : "ひとことを足す") : note.words).font(.body.weight(.semibold)).foregroundStyle(note.words.isEmpty ? Straw.indigo : Straw.ink).multilineTextAlignment(.leading)
                Spacer()
                Image(systemName: "pencil.line").foregroundStyle(Straw.indigo)
            }
            if !note.troubles.isEmpty { Text(note.troubles.map(\.label).joined(separator: "・")).font(.caption.bold()).foregroundStyle(Straw.red) }
            if !note.weights.isEmpty { Text(coop.data.quails.compactMap { q in note.weights[q.id].map { "\(q.name) \($0.trim)g" } }.joined(separator: "　")).font(.caption).foregroundStyle(Straw.quiet) }
        }
        .sheetlet().contentShape(Rectangle())
    }
}

extension Double { var trim: String { self == rounded() ? String(Int(self)) : String(format: "%.1f", self) } }

struct LightFace: View {
    var r: Reckon
    var body: some View {
        let p = r.data.light
        VStack(alignment: .leading, spacing: 10) {
            HStack { Label("明るい時間", systemImage: "sun.horizon.fill").font(.headline); Spacer(); Text(LightFace.hours(p.minutes)).font(.headline.weight(.heavy)) }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Straw.ink.opacity(0.82)
                    let w = g.size.width, a = w * Double(p.on) / 1440, b = w * Double(p.off) / 1440
                    if a <= b { Straw.yolk.frame(width: b - a).offset(x: a) } else { Straw.yolk.frame(width: b); Straw.yolk.frame(width: w - a).offset(x: a) }
                }
                .clipShape(Capsule())
            }
            .frame(height: 16)
            Text(say).font(.subheadline).foregroundStyle(Straw.quiet)
        }
        .sheetlet().contentShape(Rectangle())
    }
    static func hours(_ m: Int) -> String { m % 60 == 0 ? "\(m / 60)時間" : "\(m / 60)時間\(m % 60)分" }
    private var say: String {
        switch (r.data.light.wish, r.light) {
        case (.lay, .short): "産んでほしいなら、14時間くらいまでのばします。"
        case (.lay, .good): "産むのにちょうどいい長さです。"
        case (.lay, .long): "長すぎます。暗くして休む時間も必要です。"
        case (.rest, .short): "すこし短め。ごはんを食べる時間がたりるか見ましょう。"
        case (.rest, .good): "体を休めるのに ちょうどいい長さです。"
        case (.rest, .long): "休ませたいなら、10時間までにちぢめます。"
        }
    }
}

struct LightSheet: View {
    @Environment(CoopBook.self) private var coop
    @Environment(\.dismiss) private var dismiss
    @State private var plan = LightPlan()
    var body: some View {
        NavigationStack {
            Form {
                Section { LightFace(r: Reckon(data: { var d = coop.data; d.light = plan; return d }())).listRowInsets(EdgeInsets()) }
                Section {
                    Picker("いまの気持ち", selection: $plan.wish) { Text("産んでほしい").tag(Wish.lay); Text("体を休ませたい").tag(Wish.rest) }.pickerStyle(.segmented)
                    DatePicker("明るくなる", selection: clock($plan.on), displayedComponents: .hourAndMinute)
                    DatePicker("暗くする", selection: clock($plan.off), displayedComponents: .hourAndMinute)
                } footer: { Text("日の光と照明を合わせた時間です。うずらは明るい時間が長いほどよく産みますが、産みつづけると体に負担がかかります。かえるときは、週に30分くらいずつ。") }
            }
            .navigationTitle("明るい時間").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("保存") { coop.change { $0.light = plan }; Chirp.reset(coop.data); dismiss() }.bold().accessibilityIdentifier("light-save") }
            }
        }
        .onAppear { plan = coop.data.light }
    }
    private func clock(_ m: Binding<Int>) -> Binding<Date> { Binding(get: { Date().dawn.addingTimeInterval(Double(m.wrappedValue) * 60) }, set: { let c = Date.cal.dateComponents([.hour, .minute], from: $0); m.wrappedValue = c.hour! * 60 + c.minute! }) }
}

struct ShellSheet: View {
    var egg: Egg
    @Environment(CoopBook.self) private var coop
    @Environment(\.dismiss) private var dismiss
    @State private var shell = Shell.good
    var body: some View {
        VStack(spacing: 18) {
            Text("どんなたまご？").font(.title2.bold()).padding(.top, 26)
            EggArt({ var e = egg; e.shell = shell; return e }()).frame(width: 110, height: 142)
            VStack(spacing: 8) {
                ForEach(Shell.allCases) { s in
                    Button { shell = s; coop.set(egg, s) } label: { HStack { Text(s.label).font(.headline); Spacer(); if shell == s { Image(systemName: "checkmark").bold() } }.padding(.horizontal, 16).frame(height: 48).background(shell == s ? Straw.yolk.opacity(0.45) : .white, in: RoundedRectangle(cornerRadius: 12)) }
                        .buttonStyle(.plain).accessibilityIdentifier("shell-\(s.rawValue)")
                }
            }
            HStack {
                Button("このたまごを取りけす", role: .destructive) { coop.toss(egg); dismiss() }.accessibilityIdentifier("egg-toss")
                Spacer()
                Button("おわり") { dismiss() }.bold().accessibilityIdentifier("shell-done")
            }
            .padding(.top, 4)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 22).background(Straw.mist).presentationDetents([.height(610), .large]).onAppear { shell = egg.shell }
    }
}
