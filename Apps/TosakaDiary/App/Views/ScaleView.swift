import Charts
import SwiftData
import SwiftUI

/// 体重。グラフには、この子の3か月のふつう（まんなか±5%）を帯で重ねる。
struct ScaleView: View {
    var bird: Bird
    @Query private var notes: [DayNote]
    @State private var span = 30
    @State private var writing = false

    init(bird: Bird) {
        self.bird = bird
        let id = bird.id
        _notes = Query(filter: #Predicate { $0.birdID == id && $0.grams != nil }, sort: \DayNote.day)
    }

    /// 90日のまんなかの値。3回以上はかっていれば出す。
    static func usual(_ list: [Double]) -> Double? {
        guard list.count >= 3 else { return nil }
        let s = list.sorted()
        return s.count % 2 == 1 ? s[s.count / 2] : (s[s.count / 2 - 1] + s[s.count / 2]) / 2
    }

    var body: some View {
        let all = notes.compactMap { n in n.grams.map { (day: n.day, grams: $0) } }
        let shown = all.filter { Watch.days(from: $0.day, to: Date()) < span }
        let mid = Self.usual(all.filter { Watch.days(from: $0.day, to: Date()) < 90 }.map(\.grams))
        let edge = shown.map(\.grams) + (mid.map { [$0 * 0.94, $0 * 1.06] } ?? [])
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(all.last.map { Watch.gram($0.grams) } ?? "—").font(.system(size: 52, weight: .heavy, design: .rounded)).accessibilityIdentifier("latest-grams")
                        Spacer()
                        VStack(alignment: .trailing) {
                            if let last = all.last { Text(last.day.jp("M月d日")) }
                            if let mid { Text("ふつうは \(Watch.gram((mid * 10).rounded() / 10)) 前後") }
                        }
                        .font(.subheadline)
                    }
                    .sheetOfPaper(Ink.lemon)
                    Picker("期間", selection: $span) { Text("1か月").tag(30); Text("3か月").tag(90); Text("1年").tag(365) }.pickerStyle(.segmented)
                    if shown.isEmpty {
                        Text("この期間の体重はまだありません。毎朝、ごはんの前にはかるのがおすすめです。").foregroundStyle(Ink.gray).sheetOfPaper()
                    } else {
                        Chart {
                            if let mid, let a = shown.first?.day, let b = shown.last?.day {
                                RectangleMark(xStart: .value("から", a), xEnd: .value("まで", b), yStart: .value("下", mid * 0.95), yEnd: .value("上", mid * 1.05)).foregroundStyle(Ink.lemon.opacity(0.4))
                            }
                            ForEach(shown, id: \.day) { p in
                                LineMark(x: .value("日", p.day), y: .value("g", p.grams)).foregroundStyle(Ink.leaf)
                                PointMark(x: .value("日", p.day), y: .value("g", p.grams)).foregroundStyle(Ink.leaf).symbolSize(26)
                            }
                        }
                        .chartYScale(domain: (edge.min()! - 1)...(edge.max()! + 1))
                        .frame(height: 260)
                        .sheetOfPaper()
                        Text("黄色い帯は、この子の3か月のまんなかの値から上下5%です。").font(.caption).foregroundStyle(Ink.gray)
                    }
                    Button { writing = true } label: { Label("体重を入れる", systemImage: "plus").bigButton() }
                    ForEach(all.suffix(20).reversed(), id: \.day) { p in
                        HStack { Text(p.day.jp("M月d日（E）")); Spacer(); Text(Watch.gram(p.grams)).bold().monospacedDigit() }.padding(.horizontal, 8).padding(.vertical, 5)
                    }
                }
                .padding(16)
            }
            .background(Ink.paper.ignoresSafeArea())
            .navigationTitle("体重")
        }
        .sheet(isPresented: $writing) { NoteEditor(bird: bird, day: Date()) }
    }
}
