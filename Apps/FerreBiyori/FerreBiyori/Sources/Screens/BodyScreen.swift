import Charts
import SwiftData
import SwiftUI

/// からだ：季節つきの体重グラフ → 毛の地図の移り変わり → ふらつきの一覧。
struct BodyScreen: View {
    let ferret: Ferret
    @Environment(\.modelContext) private var ctx
    @Query private var pages: [DiaryPage]
    @Query private var wobbles: [Wobble]
    @State private var span = 365
    @State private var adding = false

    init(ferret: Ferret) {
        self.ferret = ferret
        let id = ferret.id
        _pages = Query(filter: #Predicate<DiaryPage> { $0.ferretID == id }, sort: \.day)
        _wobbles = Query(filter: #Predicate<Wobble> { $0.ferretID == id }, sort: \.at, order: .reverse)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    weightCard
                    furCard
                    wobbleCard
                    Text("目安は飼い主さん向けの一般的なもので、診断ではありません。気になるときは、フェレットを診られる動物病院に相談してください。")
                        .font(.caption).foregroundStyle(.secondary)
                }
                .padding(16)
            }
            .desk()
            .navigationTitle("\(ferret.name)のからだ")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $adding) { WobbleEditor(ferret: ferret) }
        }
    }

    /// 表示する期間にかかる「ふえやすい季節（9〜2月）」の帯。
    private func coldBands(from: Date, to: Date) -> [(Date, Date)] {
        let cal = Calendar.current
        let year = cal.component(.year, from: from)
        return (year - 1...cal.component(.year, from: to)).compactMap { y in
            let a = cal.date(from: DateComponents(year: y, month: 9, day: 1))!, b = cal.date(from: DateComponents(year: y + 1, month: 3, day: 1))!
            return a < to && b > from ? (max(a, from), min(b, to)) : nil
        }
    }

    private var weightCard: some View {
        let all = pages.weights
        let now = Date()
        let from = now.adding(days: -span)
        let shown = all.filter { $0.day >= from.midnight }
        let values = shown.map(\.grams)
        let average = SeasonalWeight.yearAverage(all, now: now)
        let low = (values.min() ?? 0) * 0.94, high = (values.max() ?? 1) * 1.06
        let phase = SeasonalWeight.Phase(on: now)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Heading(text: "体重", symbol: "scalemass.fill")
                Spacer()
                Label(phase.label, systemImage: phase.symbol).font(.caption.bold()).foregroundStyle(phase == .gaining ? Ink.mint : Ink.honey)
            }
            if let last = all.last {
                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    Text(Phrase.grams(last.grams)).font(.title.bold().monospacedDigit()).foregroundStyle(Ink.text)
                    if let m = SeasonalWeight.monthly(all) {
                        Text("1か月で \(m >= 0 ? "+" : "−")\(Phrase.percent(m))").font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                Picker("期間", selection: $span) {
                    Text("3か月").tag(90)
                    Text("1年").tag(365)
                    Text("3年").tag(1095)
                }
                .pickerStyle(.segmented)
                if shown.isEmpty {
                    Text("この期間の記録はありません。").font(.subheadline).foregroundStyle(.secondary)
                } else {
                    Chart {
                        ForEach(coldBands(from: from, to: now), id: \.0) { b in
                            RectangleMark(xStart: .value("から", b.0), xEnd: .value("まで", b.1), yStart: .value("下", low), yEnd: .value("上", high))
                                .foregroundStyle(Ink.mint.opacity(0.12))
                        }
                        if let average, (low...high).contains(average) {
                            RuleMark(y: .value("平均", average)).lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4])).foregroundStyle(.secondary)
                                .annotation(position: .top, alignment: .leading) { Text("1年の平均").font(.caption2).foregroundStyle(.secondary) }
                        }
                        ForEach(shown, id: \.day) { p in
                            LineMark(x: .value("日", p.day), y: .value("体重", p.grams)).foregroundStyle(Ink.plum).interpolationMethod(.monotone)
                            PointMark(x: .value("日", p.day), y: .value("体重", p.grams)).foregroundStyle(Ink.plum).symbolSize(18)
                        }
                    }
                    .chartXScale(domain: from...now)
                    .chartYScale(domain: low...high)
                    .frame(height: 210)
                }
                Text("緑の帯は、体重がふえやすい9〜2月。フェレットは冬に重く、夏に軽くなります。").font(.caption).foregroundStyle(.secondary)
            } else {
                Text("日記に体重を入れると、ここにグラフが出ます。").font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .slip()
    }

    private var furCard: some View {
        let checks = pages.filter { $0.fur != nil }.suffix(3).reversed()
        return VStack(alignment: .leading, spacing: 12) {
            Heading(text: "毛の地図", symbol: "sparkles")
            if checks.isEmpty {
                Text("日記の「毛の地図」をつけると、うすい所の広がりを前とくらべられます。").font(.subheadline).foregroundStyle(.secondary)
            }
            ForEach(Array(checks)) { p in
                let map = p.fur ?? FurMap()
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(p.day.short).font(.caption.bold()).foregroundStyle(Ink.text)
                        Spacer()
                        Text(map.summary).font(.caption).foregroundStyle(.secondary)
                    }
                    FurCanvas(map: .constant(map), editable: false).padding(.horizontal, 30)
                }
            }
        }
        .slip()
    }

    private var wobbleCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Heading(text: "ふらつき", symbol: "waveform.path.ecg")
                Spacer()
                Button("記録する", systemImage: "plus") { adding = true }.font(.subheadline)
            }
            if wobbles.isEmpty { Text("記録はありません。").font(.subheadline).foregroundStyle(.secondary) }
            ForEach(wobbles) { w in
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(w.at.long) \(w.at.formatted(date: .omitted, time: .shortened))").font(.caption.bold()).foregroundStyle(Ink.text)
                        Text(WobbleSign.allCases.filter(w.signs.contains).map(\.label).joined(separator: "・")).font(.subheadline)
                            .foregroundStyle(w.signs.contains(.seizure) ? Ink.red : Ink.text)
                        Text([WobbleEditor.length(w.seconds), w.hoursSinceMeal.map { "ごはんから約\($0)時間" }].compactMap { $0 }.joined(separator: "・"))
                            .font(.caption).foregroundStyle(.secondary)
                        if !w.note.isEmpty { Text(w.note).font(.caption).foregroundStyle(.secondary) }
                    }
                    Spacer()
                    Menu {
                        Button("この記録を消す", systemImage: "trash", role: .destructive) {
                            ctx.delete(w)
                            try? ctx.save()
                        }
                    } label: { Image(systemName: "ellipsis").frame(width: 44, height: 28).contentShape(Rectangle()) }
                        .accessibilityLabel("ふらつきの記録の操作")
                }
            }
        }
        .slip()
    }
}
