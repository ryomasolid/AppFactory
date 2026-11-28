import Charts
import SwiftData
import SwiftUI

/// 「発情・明るさ」：4週のサインのマス目 → 2週の明るい時間 → よく出るサイン → 明るい時間の記録。
struct HeatTab: View {
    @Query(sort: \Bird.order) private var birds: [Bird]
    @Query(sort: \LightLog.day, order: .reverse) private var lights: [LightLog]
    @AppStorage(Current.key) private var current = ""
    @State private var editing: LightLog?
    var changes = Changes()

    var body: some View {
        let _ = changes.stamp
        NavigationStack {
            List {
                if let bird = Current.pick(birds, current) {
                    Section {
                        BirdSwitch(all: birds, current: $current)
                        SignGrid(marks: bird.signHistory)
                    } header: {
                        Text("\(bird.name)の発情サイン（4週）")
                    } footer: {
                        Text("色が濃いほど、その日に見えたサインが多い日です。")
                    }
                    .listRowBackground(Palette.paper)

                    let top = topSigns(bird.signHistory)
                    if !top.isEmpty {
                        Section("この4週でよく見えたサイン") {
                            ForEach(top, id: \.0) { s, n in
                                LabeledContent(s.label, value: "\(n)日")
                            }
                        }
                        .listRowBackground(Palette.paper)
                    }
                }

                Section {
                    LightChart(logs: lights.map(\.entry))
                        .frame(height: 180)
                } header: {
                    Text("明るい時間（2週）")
                } footer: {
                    Text("点線が12時間。文鳥は明るい時間が長いと発情しやすくなります。ふだんの時刻は「設定」で。")
                }
                .listRowBackground(Palette.paper)

                Section("明るい時間の記録") {
                    if lights.isEmpty {
                        Text("「きょう」の「おはよう」「おやすみ」を押すと記録されます。").font(.footnote).foregroundStyle(.secondary)
                    }
                    ForEach(lights.prefix(60)) { l in
                        Button { editing = l } label: {
                            HStack {
                                Text(Fmt.day(l.day)).foregroundStyle(Palette.ink)
                                Spacer()
                                Text("\(l.onAt.map(Fmt.time) ?? "—") 〜 \(l.offAt.map(Fmt.time) ?? "—")")
                                    .font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                                if let h = Daylight.hours(l.entry, plan: Schedule.plan), l.onAt != nil, l.offAt != nil {
                                    Text(Daylight.text(h)).font(.subheadline.bold().monospacedDigit())
                                        .foregroundStyle(Palette.of(Daylight.level(h)))
                                        .frame(minWidth: 78, alignment: .trailing)
                                }
                            }
                        }
                    }
                    .onDelete { idx in
                        let rows = Array(lights.prefix(60))
                        idx.map { rows[$0] }.forEach { $0.modelContext?.delete($0) }
                    }
                }
                .listRowBackground(Palette.paper)
            }
            .scrollContentBackground(.hidden)
            .background(Palette.shell.ignoresSafeArea())
            .navigationTitle("発情・明るさ")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $editing) { LightSheet(log: $0) }
        }
    }

    private func topSigns(_ marks: [SignMark]) -> [(HeatSign, Int)] {
        let today = Calendar.current.startOfDay(for: Date())
        var n: [HeatSign: Int] = [:]
        for m in marks where Days.between(m.day, today) < 28 { for s in m.signs { n[s, default: 0] += 1 } }
        return n.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key.rawValue < $1.key.rawValue }.map { ($0.key, $0.value) }
    }
}

/// 4週ぶんのマス目（月曜はじまり・きょうが右下）。
struct SignGrid: View {
    let marks: [SignMark]
    private let labels = ["月", "火", "水", "木", "金", "土", "日"]

    var body: some View {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let wd = (cal.component(.weekday, from: today) + 5) % 7 // 月=0
        let start = Days.add(-(21 + wd), to: today)
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                ForEach(labels, id: \.self) { Text($0).font(.caption2).foregroundStyle(.secondary).frame(maxWidth: .infinity) }
            }
            ForEach(0..<4, id: \.self) { w in
                HStack(spacing: 6) {
                    ForEach(0..<7, id: \.self) { d in
                        let day = Days.add(w * 7 + d, to: start)
                        let n = marks.first { cal.isDate($0.day, inSameDayAs: day) }?.signs.count ?? 0
                        let future = day > today
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(future ? Color.clear : n == 0 ? Palette.shell : Palette.beak.opacity(min(0.25 + Double(n) * 0.22, 1)))
                            .overlay {
                                Text("\(cal.component(.day, from: day))")
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(future ? Color.secondary.opacity(0.4) : n >= 2 ? .white : Palette.slate)
                            }
                            .overlay {
                                if cal.isDate(day, inSameDayAs: today) {
                                    RoundedRectangle(cornerRadius: 6, style: .continuous).stroke(Palette.ink, lineWidth: 1.5)
                                }
                            }
                            .frame(maxWidth: .infinity).aspectRatio(1, contentMode: .fit)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}

struct LightChart: View {
    let logs: [LightEntry]

    var body: some View {
        let plan = Schedule.plan
        let today = Calendar.current.startOfDay(for: Date())
        let rows: [(Date, Double)] = (1...14).reversed().compactMap { n in
            let d = Days.add(-n, to: today)
            guard let e = logs.first(where: { Calendar.current.isDate($0.day, inSameDayAs: d) }), let h = Daylight.hours(e, plan: plan) else { return nil }
            return (d, h)
        }
        Chart {
            ForEach(rows, id: \.0) { d, h in
                BarMark(x: .value("日", d, unit: .day), y: .value("時間", h))
                    .foregroundStyle(Palette.of(Daylight.level(h)))
                    .cornerRadius(3)
            }
            RuleMark(y: .value("目安", Daylight.goal))
                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                .foregroundStyle(Palette.ink.opacity(0.6))
        }
        .chartYScale(domain: 8...16)
        .chartYAxis { AxisMarks(values: [8, 10, 12, 14, 16]) { v in
            AxisGridLine()
            AxisValueLabel { Text("\(v.as(Int.self) ?? 0)h") }
        } }
        .chartXAxis { AxisMarks(values: .stride(by: .day, count: 3)) { _ in
            AxisValueLabel(format: .dateTime.day())
        } }
        .overlay {
            if rows.isEmpty { Text("まだ記録がありません").font(.footnote).foregroundStyle(.secondary) }
        }
    }
}
