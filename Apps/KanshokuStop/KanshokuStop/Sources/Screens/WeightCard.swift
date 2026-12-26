import Charts
import SwiftUI

/// 体重のグラフ。記録が 2 日ぶんたまるまでは、書き方の案内を出す。
struct WeightCard: View {
    @Environment(SnackBook.self) private var book
    @AppStorage("weight.span") private var span = 30
    let now: Date

    var body: some View {
        let points = WeightLine.points(book.entries, days: span, today: now)
        Card {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("体重", systemImage: "scalemass")
                        .font(.headline)
                        .foregroundStyle(Palette.ink)
                    Spacer()
                    Picker("期間", selection: $span) {
                        Text("1か月").tag(30)
                        Text("3か月").tag(90)
                        Text("1年").tag(365)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 180)
                }
                if points.count >= 2 {
                    chart(points)
                    change(from: points[0], to: points[points.count - 1])
                } else {
                    Text("体重を2日ぶん書くと、ここにグラフが出ます。日付をタップして入れられます。")
                        .font(.caption)
                        .foregroundStyle(Palette.mute)
                }
            }
        }
    }

    private func chart(_ points: [WeightLine.Point]) -> some View {
        Chart(points) { point in
            LineMark(x: .value("日", point.day, unit: .day), y: .value("kg", point.kg))
                .foregroundStyle(Palette.leaf)
                .interpolationMethod(.monotone)
            PointMark(x: .value("日", point.day, unit: .day), y: .value("kg", point.kg))
                .foregroundStyle(Palette.leaf)
                .symbolSize(points.count > 40 ? 8 : 28)
        }
        .chartYScale(domain: WeightLine.range(points))
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                AxisGridLine()
                AxisValueLabel(format: .dateTime.month(.defaultDigits).day())
            }
        }
        .frame(height: 160)
        .accessibilityLabel("体重のグラフ")
    }

    private func change(from first: WeightLine.Point, to last: WeightLine.Point) -> some View {
        let diff = last.kg - first.kg
        let sign = diff > 0.04 ? "+" : diff < -0.04 ? "−" : "±"
        return HStack {
            Text("いま \(String(format: "%.1f", last.kg)) kg")
                .foregroundStyle(Palette.ink)
            Spacer()
            Text("この期間 \(sign)\(String(format: "%.1f", abs(diff))) kg")
                .foregroundStyle(Palette.mute)
        }
        .font(.subheadline.weight(.semibold).monospacedDigit())
    }
}
