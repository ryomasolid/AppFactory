import SwiftUI

/// ホーム。いまのケージと、きょうやること。
struct SunScreen: View {
    var dragon: Dragon
    @State private var sheet: Sheet?

    enum Sheet: String, Identifiable { case record, lamp, prefs; var id: Self { self } }

    private var today: Day? { dragon.day(Stamp.of(.now)) }
    private var facts: [Fact] { dragon.days.map(\.fact) }
    private var lamp: Lamp? { Lamp(since: dragon.lampSince, months: dragon.lampMonths) }

    var body: some View {
        let last = dragon.sorted.first
        let heat = dragon.sorted.first { $0.hot != nil }
        let shade = dragon.sorted.first { $0.cool != nil }
        ScrollView {
            VStack(spacing: 16) {
                ZStack(alignment: .topLeading) {
                    Terrarium(morph: dragon.morph, mood: last?.mood ?? .calm, hot: heat?.hot).frame(height: 390)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(dragon.name).font(.system(size: 34, weight: .black))
                        Text(age).font(.subheadline.weight(.bold)).opacity(0.75)
                    }
                    .padding(.leading, 22).padding(.top, 62)
                    Button { sheet = .prefs } label: { Image(systemName: "gearshape.fill").font(.title3).padding(12).background(.white.opacity(0.7), in: Circle()) }
                        .foregroundStyle(Desert.ink).accessibilityLabel("設定").accessibilityIdentifier("prefs").frame(maxWidth: .infinity, alignment: .trailing).padding(.trailing, 16).padding(.top, 60)
                }
                HStack(spacing: 10) {
                    gauge("バスキング", heat?.hot, heat.flatMap { $0.hot.map(Heat.basking) }, heat?.stamp)
                    gauge("すずしい側", shade?.cool, shade.flatMap { $0.cool.map(Heat.shade) }, shade?.stamp)
                }
                .padding(.horizontal, 16).padding(.top, -54)
                Button(today == nil ? "きょうを記録する" : "きょうの記録をなおす") { sheet = .record }.buttonStyle(ClayButton()).accessibilityIdentifier("record").padding(.horizontal, 16)
                VStack(spacing: 12) {
                    ForEach(Lookout.scan(facts, months: dragon.months(), lamp: lamp, resting: dragon.resting)) { NoticeRow(notice: $0) }
                    Slab(tag: "UVB ライト") {
                        Button { sheet = .lamp } label: { LampBar(lamp: lamp).contentShape(Rectangle()) }.buttonStyle(.plain).accessibilityIdentifier("lamp")
                    }
                    if let memory { Slab(tag: "あの日のひなた") { NavigationMemory(day: memory) } }
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Desert.sand).ignoresSafeArea(edges: .top)
        .sheet(item: $sheet) {
            switch $0 {
            case .record: RecordSheet(dragon: dragon, stamp: Stamp.of(.now))
            case .lamp: LampSheet(dragon: dragon)
            case .prefs: PrefsSheet()
            }
        }
    }

    private var age: String {
        if dragon.resting { return "冬の休み中" }
        guard let m = dragon.months() else { return dragon.morph.name }
        return m < 12 ? "\(m)か月" : "\(m / 12)歳\(m % 12 == 0 ? "" : "\(m % 12)か月")"
    }

    /// 写真かことばのある過去の1日。日によってかわる。
    private var memory: Day? {
        let old = dragon.sorted.filter { $0.stamp < Stamp.of(.now) && ($0.photo != nil || !$0.words.isEmpty) }
        let shots = old.filter { $0.photo != nil }
        let pool = shots.isEmpty ? old : shots
        return pool.isEmpty ? nil : pool[(Calendar.jp.ordinality(of: .day, in: .era, for: .now) ?? 0) % pool.count]
    }

    private func gauge(_ title: String, _ t: Double?, _ heat: Heat?, _ stamp: Int?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption.weight(.bold)).foregroundStyle(Desert.faint)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(t.map(\.short) ?? "--").font(.system(size: 32, weight: .black)).monospacedDigit()
                Text("℃").font(.headline)
            }
            Text(heat?.word ?? "まだ記録なし").font(.subheadline.weight(.heavy)).foregroundStyle(heat?.color ?? Desert.faint)
            Text(stamp.map { $0 == Stamp.of(.now) ? "きょう" : Stamp.text($0, "M/d") } ?? " ").font(.caption2).foregroundStyle(Desert.faint)
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).background(.white, in: RoundedRectangle(cornerRadius: 22)).shadow(color: Desert.bug.opacity(0.18), radius: 8, y: 4)
        .accessibilityElement(children: .combine)
    }
}

private struct NavigationMemory: View {
    var day: Day
    @State private var card = false
    var body: some View {
        Button { card = true } label: {
            HStack(spacing: 14) {
                if let p = day.photo, let ui = UIImage(data: p) { Image(uiImage: ui).resizable().scaledToFill().frame(width: 76, height: 76).clipShape(RoundedRectangle(cornerRadius: 18)) }
                VStack(alignment: .leading, spacing: 4) {
                    Text(Stamp.text(day.stamp, "yyyy年M月d日")).font(.caption.weight(.bold)).foregroundStyle(Desert.faint)
                    Text(day.words.isEmpty ? "写真の日" : day.words).font(.body.weight(.semibold)).lineLimit(2).multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: "square.and.arrow.up").foregroundStyle(Desert.clay)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).sheet(isPresented: $card) { if let d = day.dragon { PostcardSheet(dragon: d, day: day) } }
    }
}

struct LampBar: View {
    var lamp: Lamp?
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: lamp == nil ? "lightbulb.slash" : "lightbulb.max.fill").font(.largeTitle).foregroundStyle(lamp.map { $0.left <= 14 ? Desert.clay : Desert.sun } ?? Desert.faint).frame(width: 46)
            VStack(alignment: .leading, spacing: 8) {
                if let lamp {
                    Text(lamp.left > 0 ? "交換まで あと\(lamp.left)日" : "交換の日を \(-lamp.left)日すぎました").font(.headline)
                    GeometryReader { g in
                        Capsule().fill(Desert.sand).overlay(alignment: .leading) { Capsule().fill(lamp.left <= 14 ? Desert.clay : Desert.sun).frame(width: max(12, g.size.width * lamp.ratio)) }
                    }
                    .frame(height: 12)
                    Text("使いはじめて \(lamp.used)日目").font(.caption).foregroundStyle(Desert.faint)
                } else {
                    Text("使いはじめの日を入れる").font(.headline)
                    Text("紫外線は、見えないまま弱くなります。").font(.caption).foregroundStyle(Desert.faint)
                }
            }
            Image(systemName: "chevron.right").foregroundStyle(Desert.faint)
        }
    }
}

struct LampSheet: View {
    var dragon: Dragon
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var since = Date()
    @State private var months = 12

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("使いはじめた日", selection: $since, in: ...Date(), displayedComponents: .date)
                    Picker("交換のめやす", selection: $months) { ForEach([6, 9, 12], id: \.self) { Text("\($0)か月").tag($0) } }.pickerStyle(.segmented)
                } footer: { Text("6か月ごとをすすめる資料と、T5 HO なら約12か月もつとする資料があります。ライトの説明書の期間を選んでください。") }
                Section { Button("きょう新しいライトにかえた") { since = .now; save() }.accessibilityIdentifier("lamp-new") }
            }
            .scrollContentBackground(.hidden).background(Desert.sand).navigationTitle("UVB ライト").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("保存") { save() }.bold().accessibilityIdentifier("lamp-save") }
            }
        }
        .presentationDetents([.medium, .large])
        .onAppear { since = dragon.lampSince ?? .now; months = dragon.lampMonths }
    }

    private func save() {
        (dragon.lampSince, dragon.lampMonths) = (since, months)
        try? context.save()
        Signal.arrange((try? context.fetch(.init())) ?? [])
        dismiss()
    }
}
