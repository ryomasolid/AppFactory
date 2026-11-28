import Charts
import SwiftData
import SwiftUI

/// 「治療」：治療中 → これまでの治療 → 病気ごとのふりかえり。
struct CareListView: View {
    @Query(sort: \Treatment.startedOn, order: .reverse) private var cures: [Treatment]
    var watch = Watch()
    @State private var starting = false

    var body: some View {
        let _ = watch.tick
        let open = cures.filter { $0.endedOn == nil }
        let done = cures.filter { $0.endedOn != nil }
        NavigationStack {
            List {
                Section("治療中") {
                    if open.isEmpty { Text("いまはありません").foregroundStyle(.secondary) }
                    ForEach(open) { c in NavigationLink { CareDetail(cure: c) } label: { CareRow(cure: c) } }
                    Button { starting = true } label: { Label("治療をはじめる", systemImage: "plus.circle") }
                }
                .listRowBackground(Ink.sheet)

                if !done.isEmpty {
                    Section("これまでの治療") {
                        ForEach(done) { c in NavigationLink { CareDetail(cure: c) } label: { CareRow(cure: c) } }
                            .onDelete { idx in idx.map { done[$0] }.forEach { $0.modelContext?.delete($0) } }
                    }
                    .listRowBackground(Ink.sheet)

                    Section {
                        ForEach(History.rows(cures.map { ($0.plan, $0.result) }), id: \.illness) { r in
                            HStack {
                                Text(r.illness.label).foregroundStyle(Ink.text)
                                Spacer()
                                Text("\(r.count)回・よくなった\(r.cured)回\(r.meanDays.map { "・平均\($0)日" } ?? "")")
                                    .font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                    } header: {
                        Text("病気ごとのふりかえり")
                    } footer: {
                        Text("同じ病気をくり返すときは、水換えの間隔・水温・数の多さを見直してみましょう。")
                    }
                    .listRowBackground(Ink.sheet)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Ink.pond.ignoresSafeArea())
            .navigationTitle("治療")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $starting) { StartCareSheet(fish: nil, illness: nil) }
        }
    }
}

struct CareRow: View {
    let cure: Treatment

    var body: some View {
        HStack(spacing: 12) {
            if let f = cure.fish { FishFace(fish: f, size: 38) }
            VStack(alignment: .leading, spacing: 2) {
                Text("\(cure.fish?.name ?? "")・\(cure.illness.label)").foregroundStyle(Ink.text)
                Text("\(Show.date(cure.startedOn))から\(cure.endedOn.map { "・\(Cal.gap(cure.startedOn, $0) + 1)日" } ?? "・\(Course.day(cure.plan, now: Date()))日目")")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if let r = cure.result { Pill(text: r.label, color: r == .cured || r == .eased ? Ink.leaf : .secondary) }
        }
    }
}

/// 1回の治療の中身：やり方 → 水温のグラフ → 毎日の記録。
struct CareDetail: View {
    let cure: Treatment
    var watch = Watch()
    @State private var ending = false

    var body: some View {
        let _ = watch.tick
        let p = cure.plan
        let log = (cure.days ?? []).sorted { $0.day > $1.day }
        List {
            Section("やり方") {
                LabeledContent("病気（見立て）", value: p.illness.label)
                LabeledContent("治療の水", value: Dosing.amount(p.liters, "L"))
                if p.salt > 0 { LabeledContent("塩水浴", value: "\(Dosing.pct(p.salt))・\(Dosing.g(Dosing.salt(liters: p.liters, percent: p.salt)))") }
                if p.dose > 0 { LabeledContent(p.medicine.isEmpty ? "薬" : p.medicine, value: Dosing.amount(Dosing.medicine(liters: p.liters, per10L: p.dose), p.unit)) }
                if let h = p.heat { LabeledContent("加温", value: Temp.text(h)) }
                LabeledContent("絶食", value: p.fasting ? "する" : "しない")
            }
            .listRowBackground(Ink.sheet)

            let temps = cure.log.compactMap { e in e.temp.map { (e.day, $0) } }
            if temps.count >= 2 {
                Section("水温") {
                    Chart {
                        ForEach(temps, id: \.0) { d, t in
                            LineMark(x: .value("日", d, unit: .day), y: .value("℃", t)).foregroundStyle(Ink.water)
                            PointMark(x: .value("日", d, unit: .day), y: .value("℃", t)).foregroundStyle(Ink.water)
                        }
                        if let h = p.heat {
                            RuleMark(y: .value("目標", h)).lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4])).foregroundStyle(Ink.red)
                        }
                    }
                    .chartYScale(domain: .automatic(includesZero: false))
                    .frame(height: 150)
                }
                .listRowBackground(Ink.sheet)
            }

            Section("毎日の記録") {
                if log.isEmpty { Text("「きょう」のチェックから記録できます").foregroundStyle(.secondary) }
                ForEach(log) { d in
                    HStack {
                        Text("\(Cal.gap(cure.startedOn, d.day) + 1)日目").font(.subheadline.bold()).foregroundStyle(Ink.text).frame(width: 52, alignment: .leading)
                        if let t = d.temp { Text(Temp.text(t)).font(.subheadline.monospacedDigit()) }
                        if d.changedWater { Image(systemName: "drop.fill").foregroundStyle(Ink.water) }
                        if d.ate == true { Image(systemName: "fork.knife").foregroundStyle(Ink.amber) }
                        Spacer()
                        if let m = d.mood { Text(m.label).font(.caption.bold()).foregroundStyle(Ink.of(m)) }
                    }
                }
                .onDelete { idx in idx.map { log[$0] }.forEach { $0.modelContext?.delete($0) } }
            }
            .listRowBackground(Ink.sheet)

            if cure.endedOn == nil {
                Section {
                    Button("治療を終える") { ending = true }.accessibilityIdentifier("end-care")
                }
                .listRowBackground(Ink.sheet)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Ink.pond.ignoresSafeArea())
        .navigationTitle("\(cure.fish?.name ?? "")の治療")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $ending) { EndCareSheet(cure: cure) }
    }
}
