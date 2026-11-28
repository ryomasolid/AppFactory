import SwiftData
import SwiftUI

/// 「きょう」：気づき → 治療中の子のチェック → 水槽の水換え。
struct TodayView: View {
    @Query(sort: \Treatment.startedOn) private var cures: [Treatment]
    @Query(sort: \Tank.rank) private var tanks: [Tank]
    var watch = Watch()
    @State private var noting = Demo.symptomSheet
    @State private var starting = false

    var body: some View {
        let _ = watch.tick
        let now = Date()
        let open = cures.filter { $0.endedOn == nil }
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    let alerts = open.flatMap { Course.alerts($0.plan, $0.log, fishName: $0.fish?.name ?? "", now: now) }
                        + tanks.filter { !$0.forCare }.compactMap { Water.alert(title: $0.title, last: $0.lastChange, every: $0.everyDays, now: now) }
                    let sorted = alerts.enumerated().sorted { $0.element.tone != $1.element.tone ? $0.element.tone > $1.element.tone : $0.offset < $1.offset }.map(\.element)
                    if !sorted.isEmpty {
                        VStack(spacing: 8) { ForEach(sorted) { AlertRow(alert: $0) } }
                    }

                    if open.isEmpty {
                        Card(head: "治療中の子はいません", icon: "checkmark.seal", accent: Ink.leaf) {
                            Text("いつもと様子がちがうときは、見えたことを記録すると、考えられる病気と治療の目安が出ます。")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                    ForEach(open) { CareCard(cure: $0) }

                    HStack(spacing: 10) {
                        Button { noting = true } label: {
                            Label("ようすを記録", systemImage: "eye").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .accessibilityIdentifier("note-symptom")
                        Button { starting = true } label: {
                            Label("治療をはじめる", systemImage: "cross.case").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .accessibilityIdentifier("start-care")
                    }

                    ForEach(tanks.filter { !$0.forCare }) { TankCard(tank: $0) }
                }
                .padding(16)
            }
            .background(Ink.pond.ignoresSafeArea())
            .navigationTitle("きょう")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $noting) { SymptomSheet(fish: nil) }
            .sheet(isPresented: $starting) { StartCareSheet(fish: nil, illness: nil) }
        }
    }
}

/// 治療中の1匹。きょうの水温・水換え・様子・えさをその場で残す。
struct CareCard: View {
    @Environment(\.modelContext) private var context
    let cure: Treatment
    var watch = Watch()
    @State private var tempText = ""

    private var today: CareDay? { (cure.days ?? []).first { Cal.same($0.day, Date()) } }

    private func todayRecord() -> CareDay {
        if let t = today { return t }
        let d = CareDay(day: Date(), treatment: cure)
        context.insert(d)
        return d
    }

    var body: some View {
        let _ = watch.tick
        let p = cure.plan
        let day = Course.day(p, now: Date())
        Card(head: nil) {
            HStack(spacing: 12) {
                if let f = cure.fish { FishFace(fish: f, size: 48) }
                VStack(alignment: .leading, spacing: 2) {
                    Text(cure.fish?.name ?? "").font(.title3.bold()).foregroundStyle(Ink.text)
                    Text("\(p.illness.label)・\(day)日目（目安\(p.illness.days)日）").font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
            }
            ProgressView(value: Double(min(day, p.illness.days)), total: Double(p.illness.days)).tint(Ink.koi)

            HStack(spacing: 6) {
                if p.salt > 0 { Pill(text: "塩 \(Dosing.pct(p.salt))・\(Dosing.g(Dosing.salt(liters: p.liters, percent: p.salt)))", color: Ink.water) }
                if p.dose > 0 { Pill(text: "\(p.medicine.isEmpty ? "薬" : p.medicine) \(Dosing.amount(Dosing.medicine(liters: p.liters, per10L: p.dose), p.unit))", color: Ink.koi) }
                if let h = p.heat { Pill(text: "加温 \(Temp.text(h))", color: Ink.red) }
                if p.fasting { Pill(text: "絶食", color: Ink.amber) }
            }
            Text("治療の水 \(Dosing.amount(p.liters, "L"))・水換え \(Show.ago(Course.lastChange(p, cure.log)))")
                .font(.caption).foregroundStyle(.secondary)

            Divider()
            Text("きょうのチェック").font(.subheadline.bold()).foregroundStyle(Ink.text)
            HStack {
                TextField("水温（℃）", text: $tempText)
                    .keyboardType(.decimalPad)
                    .padding(9)
                    .background(Ink.pond, in: RoundedRectangle(cornerRadius: 10))
                    .accessibilityIdentifier("temp")
                Button("記録") {
                    guard let v = Dosing.read(tempText), v > 0, v < 40 else { return }
                    todayRecord().temp = v
                    tempText = ""
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("save-temp")
                if let t = today?.temp { Text(Temp.text(t)).font(.headline.monospacedDigit()).foregroundStyle(Ink.water) }
            }
            HStack(spacing: 6) {
                ForEach(Mood.allCases) { m in
                    let on = today?.mood == m
                    Button { todayRecord().mood = on ? nil : m } label: {
                        Text(m.label).font(.footnote.bold())
                            .frame(maxWidth: .infinity).padding(.vertical, 9)
                            .background(on ? Ink.of(m) : Ink.pond, in: RoundedRectangle(cornerRadius: 10))
                            .foregroundStyle(on ? .white : Ink.text)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("mood-\(m.rawValue)")
                }
            }
            HStack(spacing: 6) {
                toggle("水を換えた", on: today?.changedWater == true, id: "changed") { todayRecord().changedWater.toggle() }
                toggle(p.fasting ? "少し食べた" : "えさを食べた", on: today?.ate == true, id: "ate") {
                    let r = todayRecord()
                    r.ate = r.ate == true ? nil : true
                }
            }
            if today?.changedWater == true, p.salt > 0 || p.dose > 0 {
                Text(refill(p)).font(.caption).foregroundStyle(Ink.water)
            }
        }
    }

    private func refill(_ p: CurePlan) -> String {
        let l = p.liters / 3
        var parts: [String] = []
        if p.salt > 0 { parts.append("塩 \(Dosing.g(Dosing.salt(liters: l, percent: p.salt)))") }
        if p.dose > 0 { parts.append("薬 \(Dosing.amount(Dosing.medicine(liters: l, per10L: p.dose), p.unit))") }
        return "1/3（\(Dosing.amount(l, "L"))）換えたら \(parts.joined(separator: "・")) を足します"
    }

    private func toggle(_ title: String, on: Bool, id: String, act: @escaping () -> Void) -> some View {
        Button(action: act) {
            Label(title, systemImage: on ? "checkmark.circle.fill" : "circle")
                .font(.footnote.bold())
                .frame(maxWidth: .infinity).padding(.vertical, 9)
                .background(on ? Ink.water.opacity(0.16) : Ink.pond, in: RoundedRectangle(cornerRadius: 10))
                .foregroundStyle(Ink.text)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }
}

/// ふだんの水槽の水換え。
struct TankCard: View {
    @Environment(\.modelContext) private var context
    let tank: Tank
    var watch = Watch()

    var body: some View {
        let _ = watch.tick
        let last = tank.lastChange
        Card(head: tank.title, icon: "drop.fill", accent: Ink.water) {
            HStack {
                Stat(big: last.map { Show.ago($0) } ?? "—", small: "前の水換え")
                Stat(big: "\(tank.everyDays)日", small: "目安の間隔")
                Stat(big: Dosing.amount(tank.liters, "L"), small: "水の量")
            }
            HStack {
                ForEach([(0.25, "1/4"), (0.33, "1/3"), (0.5, "半分")], id: \.1) { share, label in
                    Button("\(label)換えた") { context.insert(WaterChange(share: share, tank: tank)) }
                        .buttonStyle(.bordered)
                        .font(.footnote)
                        .accessibilityIdentifier("change-\(label)")
                }
            }
        }
    }
}
