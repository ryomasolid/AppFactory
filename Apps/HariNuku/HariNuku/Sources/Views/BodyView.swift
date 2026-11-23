import Charts
import SwiftData
import SwiftUI

/// 「体重・ごはん」タブ：体重の60日グラフと、14晩の食べた量。
struct BodyView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Hedgehog.position) private var hogs: [Hedgehog]
    @AppStorage(Current.key) private var current = ""
    @State private var editingNight: Date?

    private var hog: Hedgehog? { Current.pick(hogs, current) }

    var body: some View {
        NavigationStack {
            List {
                if let hog {
                    Section {
                        HogSwitcher(hogs: hogs, current: $current)
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets())
                    }
                    Section("体重（60日）") { weightChart(hog) }
                    Section("食べた量（14晩）") { foodChart(hog) }
                    Section("ゆうべまでの記録") { nightRows(hog) }
                    Section("体重の記録") { weightRows(hog) }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.cream.ignoresSafeArea())
            .navigationTitle("体重・ごはん")
            .sheet(item: Binding(get: { editingNight.map(NightKey.init) }, set: { editingNight = $0?.night })) { k in
                if let hog { NightSheet(hog: hog, night: k.night) }
            }
        }
    }

    private struct NightKey: Identifiable {
        let night: Date
        var id: Date { night }
    }

    private func weightChart(_ hog: Hedgehog) -> some View {
        let start = Calendar.current.date(byAdding: .day, value: -60, to: Date())!
        let pts = hog.grams.filter { $0.on >= start }
        let lo = (pts.map(\.g).min() ?? 300) - 15, hi = (pts.map(\.g).max() ?? 400) + 15
        return VStack(alignment: .leading, spacing: 6) {
            if pts.isEmpty {
                Text("きょうの画面で体重を記録すると、ここに出ます。").font(.footnote).foregroundStyle(.secondary)
            } else {
                Chart(Array(pts.enumerated()), id: \.offset) { _, p in
                    AreaMark(x: .value("日", p.on), yStart: .value("下", lo), yEnd: .value("g", p.g))
                        .foregroundStyle(LinearGradient(colors: [Palette.acorn.opacity(0.3), Palette.acorn.opacity(0.02)], startPoint: .top, endPoint: .bottom))
                        .interpolationMethod(.monotone)
                    LineMark(x: .value("日", p.on), y: .value("g", p.g))
                        .foregroundStyle(Palette.acorn)
                        .interpolationMethod(.monotone)
                }
                .chartYScale(domain: lo...hi)
                .frame(height: 190)
                if let w = Weight.weekChange(hog.grams) {
                    Text("1週間前の平均 \(Fmt.g(w.from)) → いま \(Fmt.g(w.to))（\(Weight.pct(w.ratio))）")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func foodChart(_ hog: Hedgehog) -> some View {
        let start = Calendar.current.date(byAdding: .day, value: -14, to: Calendar.current.startOfDay(for: Date()))!
        let facts = hog.nightFacts.filter { $0.night >= start }
        let base = Appetite.usual(hog.nightFacts, before: TodayView.lastNight())
        return VStack(alignment: .leading, spacing: 6) {
            if facts.isEmpty {
                Text("きょうの画面で「ゆうべの様子」をつけると、ここに出ます。").font(.footnote).foregroundStyle(.secondary)
            } else {
                Chart {
                    ForEach(Array(facts.enumerated()), id: \.offset) { _, f in
                        BarMark(x: .value("夜", f.night, unit: .day), y: .value("g", f.ate))
                            .foregroundStyle(base.map { f.ate < $0 * 0.5 } == true ? Palette.amber : Palette.acorn.opacity(0.75))
                            .cornerRadius(4)
                    }
                    if let base {
                        RuleMark(y: .value("ふだん", base))
                            .foregroundStyle(Palette.ink.opacity(0.5))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                            .annotation(position: .top, alignment: .trailing) { Text("ふだん \(Fmt.g(base))").font(.caption2).foregroundStyle(.secondary) }
                    }
                }
                .frame(height: 170)
            }
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func nightRows(_ hog: Hedgehog) -> some View {
        let list = (hog.nights ?? []).sorted { $0.night > $1.night }.prefix(30)
        if list.isEmpty { Text("まだ記録がありません").foregroundStyle(.secondary) }
        ForEach(Array(list)) { n in
            Button { editingNight = n.night } label: {
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text("\(Fmt.day(n.night))の夜").foregroundStyle(Palette.ink)
                        Spacer()
                        Text("食べた \(Fmt.g(n.fact.ate))").fontWeight(.semibold).foregroundStyle(Palette.ink)
                    }
                    let flags = [n.wobbly ? "ふらつき" : nil, n.chilly ? "つめたい" : nil, n.quillsOut ? "針が抜けた" : nil].compactMap { $0 }
                    Text((["虫\(n.worms)匹", "回し車 \(n.wheel.label)", "うんち \(n.poop.label)"] + flags).joined(separator: "・"))
                        .font(.caption).foregroundStyle(flags.isEmpty ? Color.secondary : Palette.ember)
                }
                .font(.subheadline)
            }
            .swipeActions {
                Button("削除", role: .destructive) { context.delete(n) }
            }
        }
    }

    @ViewBuilder
    private func weightRows(_ hog: Hedgehog) -> some View {
        let list = (hog.weighings ?? []).sorted { $0.on > $1.on }.prefix(30)
        ForEach(Array(list)) { w in
            HStack {
                Text(Fmt.day(w.on)).foregroundStyle(.secondary)
                Spacer()
                Text(Fmt.g(w.grams)).fontWeight(.semibold).foregroundStyle(Palette.ink).monospacedDigit()
            }
            .font(.subheadline)
            .swipeActions {
                Button("削除", role: .destructive) { context.delete(w) }
            }
        }
    }
}
