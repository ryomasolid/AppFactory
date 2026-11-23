import Charts
import SwiftData
import SwiftUI

/// 「温度」タブ：7日のグラフ（すごしやすい幅つき）と、日ごとの最低・最高、はかった記録。
struct RoomView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Hedgehog.position) private var hogs: [Hedgehog]
    @AppStorage(Current.key) private var current = ""
    @AppStorage(Comfort.lowKey) private var low = 24.0
    @AppStorage(Comfort.highKey) private var high = 29.0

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
                    Section("この7日") { chart(hog) }
                    Section("日ごとの最低・最高") { days(hog) }
                    Section("はかった記録") { readings(hog) }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.cream.ignoresSafeArea())
            .navigationTitle("温度")
        }
    }

    private func chart(_ hog: Hedgehog) -> some View {
        let start = Calendar.current.date(byAdding: .day, value: -7, to: Date())!
        let pts = hog.temps.filter { $0.at >= start }
        let ys = pts.map(\.c) + [low, high]
        let lo = floor((ys.min() ?? 18) - 1), hi = ceil((ys.max() ?? 30) + 1)
        return VStack(alignment: .leading, spacing: 6) {
            if pts.isEmpty {
                Text("きょうの画面で温度を記録すると、ここに出ます。").font(.footnote).foregroundStyle(.secondary)
            } else {
                Chart {
                    RectangleMark(xStart: .value("から", start), xEnd: .value("まで", Date()), yStart: .value("下", low), yEnd: .value("上", high))
                        .foregroundStyle(Palette.leaf.opacity(0.14))
                    RuleMark(y: .value("擬似冬眠", Warmth.torporLine))
                        .foregroundStyle(Palette.frost.opacity(0.7))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                        .annotation(position: .bottom, alignment: .leading) { Text("20℃").font(.caption2).foregroundStyle(Palette.frost) }
                    ForEach(Array(pts.enumerated()), id: \.offset) { _, p in
                        LineMark(x: .value("時刻", p.at), y: .value("℃", p.c))
                            .foregroundStyle(Palette.acorn)
                            .interpolationMethod(.monotone)
                        PointMark(x: .value("時刻", p.at), y: .value("℃", p.c))
                            .foregroundStyle(Palette.of(Comfort(low: low, high: high).band(p.c)))
                            .symbolSize(28)
                    }
                }
                .chartYScale(domain: lo...hi)
                .chartXAxis { AxisMarks(values: .stride(by: .day)) { _ in AxisGridLine(); AxisValueLabel(format: .dateTime.day()) } }
                .frame(height: 210)
                Text("緑の帯が すごしやすい \(Int(low))〜\(Int(high))℃。点線の 20℃ を下回ると擬似冬眠のおそれ。")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func days(_ hog: Hedgehog) -> some View {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let rows: [(Date, Double, Double)] = (0..<14).compactMap { back in
            let d = cal.date(byAdding: .day, value: -back, to: today)!
            guard let r = Warmth.range(hog.temps, from: d, to: cal.date(byAdding: .day, value: 1, to: d)!) else { return nil }
            return (d, r.min, r.max)
        }
        if rows.isEmpty {
            Text("まだ記録がありません").foregroundStyle(.secondary)
        }
        ForEach(rows, id: \.0) { d, mn, mx in
            let comfort = Comfort(low: low, high: high)
            HStack {
                Text(Fmt.day(d)).foregroundStyle(Palette.ink)
                Spacer()
                Text(Fmt.c(mn)).foregroundStyle(Palette.of(comfort.band(mn))).monospacedDigit()
                Text("〜").foregroundStyle(.secondary)
                Text(Fmt.c(mx)).foregroundStyle(Palette.of(comfort.band(mx))).monospacedDigit()
            }
            .font(.subheadline)
        }
    }

    @ViewBuilder
    private func readings(_ hog: Hedgehog) -> some View {
        let list = (hog.readings ?? []).sorted { $0.at > $1.at }.prefix(40)
        ForEach(Array(list)) { r in
            HStack {
                Text(r.at.formatted(.dateTime.month().day().hour().minute())).foregroundStyle(.secondary)
                Spacer()
                if let rh = r.humidity { Text("\(Int(rh))%").foregroundStyle(.secondary) }
                Text(Fmt.c(r.celsius)).fontWeight(.semibold).foregroundStyle(Palette.ink).monospacedDigit()
            }
            .font(.subheadline)
            .swipeActions {
                Button("削除", role: .destructive) { context.delete(r) }
            }
        }
    }
}
