import Charts
import SwiftData
import SwiftUI

/// 「体重・換羽」：3か月の体重（卵を産んだ日に印）→ 体重の記録 → 換羽の記録。
struct BodyTab: View {
    @Query(sort: \Bird.order) private var birds: [Bird]
    @AppStorage(Current.key) private var current = ""
    @State private var moultEdit: Moult?
    var changes = Changes()

    var body: some View {
        let _ = changes.stamp
        NavigationStack {
            List {
                if let bird = Current.pick(birds, current) {
                    Section {
                        BirdSwitch(all: birds, current: $current)
                        WeightChart(points: bird.grams, eggs: bird.mayLay ? bird.layings.map(\.at) : [], moults: bird.moultSpans)
                            .frame(height: 210)
                    } header: {
                        Text("\(bird.name)の体重（3か月）")
                    } footer: {
                        Text(bird.mayLay ? "● は卵を産んだ日、うすい帯は換羽のあいだ。産卵の前は体重がふえます。" : "うすい帯は換羽のあいだです。")
                    }
                    .listRowBackground(Palette.paper)

                    let scales = (bird.scales ?? []).sorted { $0.at > $1.at }
                    Section("体重の記録") {
                        if scales.isEmpty {
                            Text("「きょう」の体重の欄から記録できます。").font(.footnote).foregroundStyle(.secondary)
                        }
                        ForEach(scales.prefix(90)) { s in
                            HStack {
                                Text(Fmt.day(s.at)).foregroundStyle(Palette.ink)
                                Spacer()
                                Text(Grams.text(s.grams)).font(.body.monospacedDigit()).foregroundStyle(Palette.ink)
                            }
                        }
                        .onDelete { idx in
                            let rows = Array(scales.prefix(90))
                            idx.map { rows[$0] }.forEach { $0.modelContext?.delete($0) }
                        }
                    }
                    .listRowBackground(Palette.paper)

                    let moults = (bird.moults ?? []).sorted { $0.from > $1.from }
                    Section {
                        if moults.isEmpty {
                            Text("「きょう」の「羽が抜けはじめた」から記録できます。").font(.footnote).foregroundStyle(.secondary)
                        }
                        ForEach(moults) { m in
                            Button { moultEdit = m } label: {
                                HStack {
                                    Text(Fmt.day(m.from)).foregroundStyle(Palette.ink)
                                    Text("〜 \(m.until.map(Fmt.day) ?? "いま")").foregroundStyle(.secondary)
                                    Spacer()
                                    Text("\(Days.between(m.from, m.until ?? Date()) + 1)日").font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                                }
                            }
                        }
                        .onDelete { idx in idx.map { moults[$0] }.forEach { $0.modelContext?.delete($0) } }
                    } header: {
                        Text("換羽")
                    } footer: {
                        if let u = Moulting.usualLength(bird.moultSpans) { Text("ふだんの換羽は \(u)日ほど。") }
                    }
                    .listRowBackground(Palette.paper)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.shell.ignoresSafeArea())
            .navigationTitle("体重・換羽")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $moultEdit) { m in
                SpanSheet(title: "換羽", from: Binding(get: { m.from }, set: { m.from = $0 }),
                          until: Binding(get: { m.until }, set: { m.until = $0 }),
                          remove: { m.modelContext?.delete(m) })
            }
        }
    }
}

struct WeightChart: View {
    let points: [GramPoint]
    let eggs: [Date]
    let moults: [MoultSpan]

    var body: some View {
        let now = Date()
        let from = Days.add(-90, to: Calendar.current.startOfDay(for: now))
        let shown = points.filter { $0.at >= from }
        let lo = (shown.map(\.g).min() ?? 24) - 1.5
        let hi = (shown.map(\.g).max() ?? 28) + 1.5
        let eggDays = eggs.filter { $0 >= from }
        Chart {
            ForEach(Array(moults.enumerated()), id: \.offset) { _, m in
                if (m.until ?? now) >= from {
                    RectangleMark(xStart: .value("から", max(m.from, from)), xEnd: .value("まで", m.until ?? now))
                        .foregroundStyle(Palette.leaf.opacity(0.12))
                }
            }
            ForEach(shown, id: \.at) { p in
                LineMark(x: .value("日", p.at), y: .value("g", p.g))
                    .foregroundStyle(Palette.slate)
                    .interpolationMethod(.monotone)
            }
            ForEach(eggDays, id: \.self) { d in
                PointMark(x: .value("日", d), y: .value("g", lo + 0.4))
                    .symbolSize(40)
                    .foregroundStyle(Palette.beak)
            }
        }
        .chartXScale(domain: from...now)
        .chartYScale(domain: lo...hi)
        .chartYAxis { AxisMarks { v in
            AxisGridLine()
            AxisValueLabel { Text("\(v.as(Double.self).map { Int($0) } ?? 0)g") }
        } }
        .chartXAxis { AxisMarks(values: .stride(by: .month)) { _ in
            AxisGridLine()
            AxisValueLabel(format: .dateTime.month(.defaultDigits))
        } }
        .overlay {
            if shown.isEmpty { Text("まだ記録がありません").font(.footnote).foregroundStyle(.secondary) }
        }
    }
}
