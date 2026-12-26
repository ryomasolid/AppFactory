import Charts
import SwiftUI

/// 水質のうつりかわり。緑の帯がこの水そうのめやす。
struct WaterView: View {
    var tank: Tank
    @State private var days = 90
    @State private var writing = false
    @State private var tuning = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Picker("期間", selection: $days) { Text("1か月").tag(30); Text("3か月").tag(90); Text("1年").tag(365) }.pickerStyle(.segmented)
                    ForEach(Gauge.allCases) { g in chart(g) }
                    Button("この水そうのめやすを直す") { tuning = true }.font(.subheadline.bold()).foregroundStyle(Glass.coral).frame(minHeight: 44).accessibilityIdentifier("tune")
                }
                .padding(16)
            }
            .background(Glass.deep).navigationTitle("水質")
            .toolbar { Button("はかる", systemImage: "plus") { writing = true }.accessibilityIdentifier("water-add") }
        }
        .sheet(isPresented: $writing) { EntrySheet(tank: tank, kind: .measure) }
        .sheet(isPresented: $tuning) { TankForm(tank: tank) }
    }

    private func chart(_ g: Gauge) -> some View {
        let from = Date().adding(-days), pts = tank.series(g).filter { $0.at > from }, band = tank.bands[keyPath: g.band]
        let lo = min(band.lo, pts.map(\.value).min() ?? band.lo), hi = max(band.hi, pts.map(\.value).max() ?? band.hi), pad = (hi - lo) * 0.2
        return Pane(title: nil) {
            HStack(alignment: .firstTextBaseline) { Text(g.title).font(.headline); Text(pts.last.map { $0.value.neat + g.unit } ?? "–").font(.title2.bold()); Spacer(); Text("めやす \(band.lo.neat)〜\(band.hi.neat)").font(.caption).foregroundStyle(Glass.moss) }
            if pts.isEmpty { Text("この期間の記録はありません。").font(.subheadline).foregroundStyle(Glass.foam) } else {
                Chart {
                    RectangleMark(yStart: .value("下", band.lo), yEnd: .value("上", band.hi)).foregroundStyle(Glass.moss.opacity(0.18))
                    ForEach(Array(pts.enumerated()), id: \.offset) { _, p in
                        LineMark(x: .value("日", p.at), y: .value(g.title, p.value)).foregroundStyle(Glass.foam).lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        PointMark(x: .value("日", p.at), y: .value(g.title, p.value)).foregroundStyle(band.side(p.value) == 0 ? .white : Glass.amber).symbolSize(26)
                    }
                    ForEach(tank.entries.filter { $0.kind == .change && $0.at > from }) { RuleMark(x: .value("水換え", $0.at)).foregroundStyle(.white.opacity(0.13)).lineStyle(StrokeStyle(lineWidth: 1, dash: [3])) }
                }
                .chartYScale(domain: (lo - pad)...(hi + pad)).chartXScale(domain: max(from, min(pts[0].at, Date().adding(-7)))...Date()).frame(height: 130)
            }
        }
    }
}
