import Charts
import SwiftUI

struct HistoryView: View {
    @Environment(Keeper.self) private var keeper

    var body: some View {
        let b = keeper.book, t = keeper.today
        let days = Array((t - 27)...t)
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    summary(b, t)
                    VStack(alignment: .leading, spacing: 10) {
                        Heading("4週間のカフェイン")
                        Chart {
                            ForEach(days.filter { b.kept($0) }, id: \.self) { d in
                                BarMark(x: .value("日", d), y: .value("mg", b.total(d)), width: 7)
                                    .foregroundStyle(b.total(d) > (b.stairs?.step(on: d)?.limit ?? .max) ? Bean.amber : Bean.coffee)
                            }
                            ForEach(days, id: \.self) { d in
                                if let s = b.stairs?.step(on: d) {
                                    LineMark(x: .value("日", d), y: .value("上限", s.limit)).interpolationMethod(.stepCenter)
                                        .foregroundStyle(Bean.mint).lineStyle(.init(lineWidth: 2.5))
                                }
                            }
                        }
                        .chartXScale(domain: (t - 28)...(t + 1))
                        .chartXAxis { axis(t) }
                        .frame(height: 190)
                        HStack(spacing: 14) {
                            key(Bean.coffee, "飲んだ量")
                            key(Bean.amber, "段をこえた日")
                            key(Bean.mint, "その日の段")
                        }
                    }
                    .tray()
                    signs(b, days, t)
                    sleep(b, t)
                }
                .padding(16)
            }
            .defaultScrollAnchor(Tasting.low ? .bottom : .top)
            .background(Bean.cream.ignoresSafeArea())
            .navigationTitle("これまで")
        }
    }

    private func axis(_ t: Int) -> some AxisContent {
        AxisMarks(values: [t - 24, t - 17, t - 10, t - 3]) { v in
            AxisGridLine()
            AxisValueLabel { if let d = v.as(Int.self) { Text(DayNo.md(d)) } }
        }
    }

    private func key(_ c: Color, _ t: String) -> some View {
        HStack(spacing: 4) { RoundedRectangle(cornerRadius: 3).fill(c).frame(width: 12, height: 12); Text(t) }.font(.caption2).foregroundStyle(.secondary)
    }

    private func summary(_ b: Book, _ t: Int) -> some View {
        let week = ((t - 6)...t).filter { b.kept($0) }
        let mean = week.isEmpty ? nil : week.reduce(0) { $0 + b.total($1) } / week.count
        return HStack {
            VStack(alignment: .leading) {
                Text("この7日の平均").font(.caption).foregroundStyle(.secondary)
                Text(mean.map { "\($0)mg" } ?? "—").font(.title.bold())
            }
            Spacer()
            if let mean, let base = b.stairs?.base {
                VStack(alignment: .trailing) {
                    Text("はじめ（\(base)mg）から").font(.caption).foregroundStyle(.secondary)
                    Text(mean <= base ? "−\(base - mean)mg" : "+\(mean - base)mg").font(.title.bold()).foregroundStyle(mean <= base ? Bean.mint : Bean.amber)
                }
            }
        }
        .tray()
    }

    private func signs(_ b: Book, _ days: [Int], _ t: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Heading("体のようす")
            ForEach(Sign.allCases) { s in
                HStack(spacing: 2) {
                    Text(s.title).font(.caption).frame(width: 52, alignment: .leading)
                    ForEach(days, id: \.self) { d in
                        let v = b.notes[d]?.level(s)
                        RoundedRectangle(cornerRadius: 2)
                            .fill(v == nil ? Bean.foam.opacity(0.45) : [Bean.mint.opacity(0.35), Bean.amber.opacity(0.5), Bean.amber, Bean.berry][v!])
                            .frame(height: 22)
                    }
                }
                .accessibilityElement()
                .accessibilityLabel("\(s.title)、つらい日が4週間で\(days.filter { (b.notes[$0]?.level(s) ?? 0) >= 2 }.count)日")
            }
            HStack(spacing: 14) {
                key(Bean.mint.opacity(0.35), "なし")
                key(Bean.amber.opacity(0.5), "少し")
                key(Bean.amber, "つらい")
                key(Bean.berry, "とても")
            }
        }
        .tray()
    }

    private func sleep(_ b: Book, _ t: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Heading("\(TimeText.of(b.cutoff)) より後に飲んだ日の眠り")
            if let s = LateSleep(b, today: t) {
                line("飲んだ日", s.late, s.lateDays)
                line("飲まない日", s.early, s.earlyDays)
                Text("数字が大きいほど、眠りが浅い（0〜3 の平均）。ほかの理由でもかわるので、めやすとして見てください。").font(.caption).foregroundStyle(.secondary)
            } else {
                Text("飲んだ日と飲まない日の「ゆうべの眠り」が3日ずつたまると、くらべられます。").font(.footnote).foregroundStyle(.secondary)
            }
        }
        .tray()
    }

    private func line(_ t: String, _ v: Double, _ n: Int) -> some View {
        HStack {
            Text(t).font(.subheadline).frame(width: 84, alignment: .leading)
            Gauge(value: v, in: 0...3) {}.gaugeStyle(.accessoryLinearCapacity).tint(v >= 1.5 ? Bean.amber : Bean.mint)
            Text(String(format: "%.1f", v)).font(.subheadline.bold()).monospacedDigit()
            Text("\(n)日").font(.caption).foregroundStyle(.secondary).frame(width: 36, alignment: .trailing)
        }
    }
}
