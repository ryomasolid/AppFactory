import Charts
import SwiftData
import SwiftUI

/// 「体重」タブ：週1回の体重、品種のおとなの目安の帯、1か月の増減。
struct WeightScreen: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Bunny.order) private var bunnies: [Bunny]
    @AppStorage(Current.key) private var currentID = ""
    @State private var span = Span.half
    @State private var gramsText = ""
    @FocusState private var typing: Bool

    enum Span: String, CaseIterable, Identifiable {
        case quarter, half, all
        var id: String { rawValue }
        var label: String {
            switch self {
            case .quarter: "3か月"
            case .half: "半年"
            case .all: "すべて"
            }
        }
        var months: Int? {
            switch self {
            case .quarter: 3
            case .half: 6
            case .all: nil
            }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                if let bunny = Current.bunny(in: bunnies, id: currentID) {
                    VStack(alignment: .leading, spacing: 14) {
                        BunnyBar(bunnies: bunnies, currentID: $currentID)
                        entry(bunny)
                        let months = Age.months(from: bunny.birthBase, to: Date())
                        let points = bunny.weightLine.map { WeightWatch.Point(on: $0.on, grams: $0.grams) }
                        ForEach(WeightWatch.signals(points, breed: bunny.breed, ageMonths: months)) { SignalRow(signal: $0) }
                        summary(points)
                        chart(bunny, points: points, months: months)
                        log(bunny)
                    }
                    .padding(16)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Tone.cream.ignoresSafeArea())
            .navigationTitle("体重")
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("閉じる") { typing = false }
                }
            }
        }
    }

    private func entry(_ bunny: Bunny) -> some View {
        Box(heading: "きょうの体重", icon: "scalemass.fill") {
            HStack(spacing: 8) {
                TextField("1620", text: $gramsText)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
                    .focused($typing)
                    .accessibilityIdentifier("weigh-grams")
                Text("g")
                Button("記録") {
                    guard let g = Num.read(gramsText), g > 0 else { return }
                    context.insert(Weighing(on: Date(), grams: g, bunny: bunny))
                    gramsText = ""
                    typing = false
                }
                .buttonStyle(.borderedProminent)
                .disabled((Num.read(gramsText) ?? 0) <= 0)
                .accessibilityIdentifier("save-weight")
            }
            Text("週に1回、ごはんの前の同じ時間に。キャリーごとはかって、あとでキャリーの重さを引いてもOK。")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private func summary(_ points: [WeightWatch.Point]) -> some View {
        HStack(spacing: 12) {
            tile("前回から", WeightWatch.lastChange(points).map(Num.signedGrams) ?? "—")
            tile("1か月で", WeightWatch.monthChangePercent(points).map { ($0 >= 0 ? "+" : "−") + Num.text(abs($0)) + "%" } ?? "—")
        }
    }

    private func tile(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title3.bold().monospacedDigit()).foregroundStyle(Tone.cocoa)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Tone.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func chart(_ bunny: Bunny, points: [WeightWatch.Point], months: Int) -> some View {
        let from = span.months.flatMap { Calendar.current.date(byAdding: .month, value: -$0, to: Date()) } ?? .distantPast
        let shown = points.filter { $0.on >= from }
        let band = bunny.breed.adultGrams
        let showBand = months >= 10
        let values = shown.map(\.grams) + (showBand ? [band.lowerBound, band.upperBound] : [])
        let lo = (values.min() ?? 0) * 0.95, hi = (values.max() ?? 1) * 1.04
        return Box(heading: "体重の変化", icon: "chart.xyaxis.line") {
            Picker("期間", selection: $span) {
                ForEach(Span.allCases) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented)
            if shown.count < 2 {
                Text("2回以上はかるとグラフになります。").font(.subheadline).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 120)
            } else {
                Chart {
                    if showBand, let first = shown.first?.on, let last = shown.last?.on {
                        RectangleMark(xStart: .value("から", first), xEnd: .value("まで", last), yStart: .value("下", band.lowerBound), yEnd: .value("上", band.upperBound))
                            .foregroundStyle(Tone.hay.opacity(0.12))
                    }
                    ForEach(shown, id: \.on) { p in
                        LineMark(x: .value("日", p.on), y: .value("g", p.grams))
                            .foregroundStyle(Tone.carrot)
                            .interpolationMethod(.monotone)
                        PointMark(x: .value("日", p.on), y: .value("g", p.grams))
                            .foregroundStyle(Tone.carrot)
                            .symbolSize(18)
                    }
                }
                .chartYScale(domain: lo...hi)
                .frame(height: 220)
                if showBand {
                    Text("緑の帯は\(bunny.breed.label)のおとなの目安（\(Num.grams(band.lowerBound))〜\(Num.grams(band.upperBound))）。個体差が大きいので、その子のふだんとの差を見ましょう。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
    }

    private func log(_ bunny: Bunny) -> some View {
        let rows = Array(bunny.weightLine.reversed().prefix(12))
        return Box(heading: "記録", icon: "list.bullet") {
            if rows.isEmpty {
                Text("まだ記録がありません。").font(.subheadline).foregroundStyle(.secondary)
            }
            ForEach(Array(rows.enumerated()), id: \.element.id) { i, w in
                HStack {
                    Text(w.on.formatted(.dateTime.year().month().day())).foregroundStyle(.secondary)
                    Spacer()
                    if i + 1 < rows.count {
                        Text(Num.signedGrams(w.grams - rows[i + 1].grams))
                            .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                    }
                    Text(Num.grams(w.grams)).bold().monospacedDigit().foregroundStyle(Tone.cocoa)
                }
                .font(.subheadline)
                .contextMenu {
                    Button("この記録を消す", systemImage: "trash", role: .destructive) { context.delete(w) }
                }
            }
        }
    }
}
