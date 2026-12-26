import Charts
import SwiftData
import SwiftUI

struct LookBackScreen: View {
    var today: Int
    @Query(sort: \DayPage.key) private var pages: [DayPage]
    @State private var shift = 0
    @State private var line = 0

    private var marks: [Mark] { pages.map(\.mark) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    month
                    trend
                    habits
                }
                .padding(16)
            }
            .defaultScrollAnchor(Demo.low ? .bottom : .top)
            .background(Hue.paper.ignoresSafeArea())
            .navigationTitle("ふりかえり")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: カレンダー

    private var month: some View {
        let first = Ymd.cal.date(byAdding: .month, value: -shift, to: Ymd.date(today / 100 * 100 + 1))!
        let base = Ymd.key(first)
        let count = Ymd.cal.range(of: .day, in: .month, for: first)!.count
        let lead = Ymd.cal.component(.weekday, from: first) - 1
        let byKey = Dictionary(marks.map { ($0.key, $0) }, uniquingKeysWith: { $1 })
        return Sheetlet(title: nil) {
            HStack {
                Button { shift += 1 } label: { Image(systemName: "chevron.left").frame(width: 40, height: 36) }.accessibilityLabel("前の月")
                Spacer()
                Text(verbatim: "\(base / 10000)年\(base / 100 % 100)月").font(.system(.headline, design: .rounded))
                Spacer()
                Button { shift -= 1 } label: { Image(systemName: "chevron.right").frame(width: 40, height: 36) }.disabled(shift == 0).accessibilityLabel("次の月")
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 7), spacing: 5) {
                ForEach(["日", "月", "火", "水", "木", "金", "土"], id: \.self) { Text($0).font(.caption2).foregroundStyle(.secondary) }
                ForEach(0..<lead, id: \.self) { i in Color.clear.frame(height: 40).id("blank\(i)") }
                ForEach(1...count, id: \.self) { d in
                    let k = base + d - 1
                    let w = byKey[k]?.worst ?? -1
                    RoundedRectangle(cornerRadius: 10).fill(Hue.step(w)).frame(height: 40)
                        .overlay { Text("\(d)").font(.footnote.weight(k == today ? .heavy : .regular)).foregroundStyle(k > today ? .tertiary : .primary) }
                        .overlay { if k == today { RoundedRectangle(cornerRadius: 10).stroke(Hue.sea, lineWidth: 2) } }
                        .accessibilityElement()
                        .accessibilityLabel(Ymd.long(k) + (w >= 0 ? " 段階\(w)" : " 記録なし"))
                }
            }
            HStack(spacing: 4) {
                Text("軽い")
                ForEach(0..<5) { RoundedRectangle(cornerRadius: 4).fill(Hue.step($0)).frame(width: 22, height: 12) }
                Text("つらい")
                Spacer()
                Text("鼻と目のいちばん強い症状")
            }
            .font(.caption2).foregroundStyle(.secondary)
        }
    }

    // MARK: 4週間

    private static let lines = ["くしゃみ", "鼻かみ", "鼻づまり", "目", "支障"]

    private var trend: some View {
        let from = Ymd.add(today, -27)
        let recent = marks.filter { $0.key >= from && $0.key <= today && level($0) >= 0 }
        return Sheetlet(title: "この4週間") {
            Picker("症状", selection: $line) {
                ForEach(0..<5) { Text(Self.lines[$0]).tag($0) }
            }
            .pickerStyle(.segmented)
            if recent.isEmpty {
                Text("まだ記録がありません。").font(.footnote).foregroundStyle(.secondary).frame(height: 120)
            } else {
                Chart(recent, id: \.key) { m in
                    // 0 の日も「記録した日」とわかるように、少しだけ高さをつける。
                    BarMark(x: .value("日", Ymd.date(m.key), unit: .day), y: .value("段階", max(0.12, Double(level(m)))))
                        .foregroundStyle(Hue.step(level(m)))
                        .cornerRadius(3)
                }
                .chartYScale(domain: 0...4)
                .chartXScale(domain: Ymd.cal.startOfDay(for: Ymd.date(from))...Ymd.date(Ymd.add(today, 1)))
                .chartYAxis {
                    AxisMarks(values: [0, 1, 2, 3, 4])
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day, count: 7)) { v in
                        AxisGridLine()
                        AxisValueLabel { if let d = v.as(Date.self) { Text(Ymd.short(Ymd.key(d))) } }
                    }
                }
                .frame(height: 170)
                Text("段階4＝\(top)").font(.caption2).foregroundStyle(.secondary)
            }
        }
    }

    private var top: String { [Scale.times, Scale.times, Scale.stuffy, Scale.eye, Scale.trouble][line][4] }

    private func level(_ m: Mark) -> Int { [m.sneeze, m.blow, m.stuffy, m.eye, m.trouble][line] }

    // MARK: すごし方くらべ

    private var habits: some View {
        let from = Ymd.add(today, -59)
        let m = marks.filter { $0.key >= from && $0.key <= today }
        let rows: [(String, Compare?)] = [
            ("洗濯を外干し", Compare.of(m) { $0.laundry }),
            ("窓をあけた", Compare.of(m) { $0.window }),
            ("外に出た", Compare.of(m) { $0.out }),
            // マスクは、外に出た日どうしでくらべる。
            ("マスクした（外出日）", Compare.of(m.filter(\.out)) { $0.mask }),
        ]
        return Sheetlet(title: "すごし方と鼻の症状（60日）") {
            ForEach(rows, id: \.0) { name, c in
                VStack(alignment: .leading, spacing: 5) {
                    Text(name).font(.subheadline.weight(.semibold))
                    if let c {
                        bar("した日", c.yes, c.yesDays)
                        bar("しない日", c.no, c.noDays)
                    } else {
                        Text("した日・しない日が3日ずつたまると、くらべられます。").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            Text("数字は段階（0〜4）の平均です。花粉の量や天気でも変わるので、原因を決めるものではありません。").font(.caption2).foregroundStyle(.secondary)
        }
    }

    private func bar(_ label: String, _ v: Double, _ n: Int) -> some View {
        HStack(spacing: 8) {
            Text(label).frame(width: 58, alignment: .leading)
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Hue.faint)
                    Capsule().fill(Hue.step(Int(v.rounded()))).frame(width: max(8, g.size.width * v / 4))
                }
            }
            .frame(height: 12)
            Text(String(format: "%.1f", v)).bold().monospacedDigit()
            Text("\(n)日").foregroundStyle(.secondary).frame(width: 34, alignment: .trailing)
        }
        .font(.caption)
    }
}
