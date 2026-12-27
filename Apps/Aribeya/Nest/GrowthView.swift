import Charts
import SwiftUI

struct GrowthView: View {
    var c: Colony
    private struct Dot: Identifiable { var id: String; var day: Date; var kind: String; var n: Int }

    var body: some View {
        let logs = c.logs.filter { $0.count != nil }
        let w = c.count?.workers ?? 0, stage = Foreman.Stage(workers: w)
        ScrollView {
            VStack(spacing: 14) {
                Chamber("町の大きさ", side: "\(w)匹") {
                    HStack(alignment: .bottom, spacing: 8) {
                        ForEach(Foreman.Stage.allCases, id: \.rawValue) { s in
                            VStack(spacing: 6) { RoundedRectangle(cornerRadius: 10).fill(s.rawValue <= stage.rawValue ? Soil.amber : Soil.light).frame(height: 26 + CGFloat(s.rawValue) * 24); Text(s.title).font(.caption2.weight(.heavy)).lineLimit(1).minimumScaleFactor(0.6); Text(s.range).font(.caption2).foregroundStyle(Soil.quiet) }
                        }
                    }
                    Text(tip(stage)).font(.subheadline)
                }
                Chamber("ふえかた") {
                    if logs.count < 2 { Text("「数えた」記録が 2つで グラフになります。").font(.subheadline).foregroundStyle(Soil.quiet).frame(maxWidth: .infinity, minHeight: 150) } else {
                        let dots = logs.flatMap { l in [("働きアリ", l.count!.workers), ("幼虫", l.count!.larvae), ("まゆ", l.count!.pupae)].map { Dot(id: "\(l.id)\($0.0)", day: l.at, kind: $0.0, n: $0.1) } }
                        Chart {
                            ForEach(Array(c.sleeps.enumerated()), id: \.offset) { _, s in RectangleMark(xStart: .value("冬", max(s.start, logs[0].at)), xEnd: .value("春", s.end ?? .now)).foregroundStyle(Soil.ice.opacity(0.13)) }
                            ForEach(dots) { d in LineMark(x: .value("日", d.day), y: .value("数", d.n)).foregroundStyle(by: .value("だれ", d.kind)).lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round)).symbol(by: .value("だれ", d.kind)) }
                        }
                        .chartForegroundStyleScale(["働きアリ": Soil.amber, "幼虫": Soil.cream, "まゆ": Soil.grass]).chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) { AxisGridLine(); AxisValueLabel(format: .dateTime.year(.twoDigits).month(.defaultDigits).locale(Words.ja)) } }.frame(height: 250).environment(\.locale, Words.ja)
                        if !c.sleeps.isEmpty { Text("青い帯は 冬眠の 期間。").font(.footnote).foregroundStyle(Soil.quiet) }
                    }
                }
                Chamber("この巣の 歴史") {
                    ForEach(milestones, id: \.0) { m in HStack(alignment: .top) { Text(m.0).font(.subheadline.weight(.bold)); Spacer(); Text(m.1).font(.subheadline).foregroundStyle(Soil.quiet) } }
                    ShareLink(item: card, preview: SharePreview(c.name, image: card)) { Label("巣の絵を シェア", systemImage: "square.and.arrow.up").font(.headline).frame(maxWidth: .infinity, minHeight: 46).background(Soil.light, in: Capsule()) }
                }
            }.padding(.horizontal, 16).padding(.bottom, 24)
        }
    }

    private var milestones: [(String, String)] {
        var m = [("女王を むかえた", c.since.formatted(.dateTime.year().month().day().locale(Words.ja)))]
        func first(_ t: String, _ f: (Count) -> Bool) { if let l = c.logs.first(where: { $0.count.map(f) ?? false }) { m.append((t, "\(max(0, Foreman.days(c.since, l.at)))日目")) } }
        first("はじめての 卵") { $0.eggs > 0 }; first("はじめての 働きアリ") { $0.workers > 0 }
        for k in [10, 50, 100, 500, 1000] { first("働きアリ \(k)匹") { $0.workers >= k } }
        m.append(("こえた 冬", "\(c.sleeps.filter { $0.end != nil }.count)回"))
        return m
    }

    private func tip(_ s: Foreman.Stage) -> String {
        switch s {
        case .founding: "いちばん あぶない時期。のぞくのは 週1回まで、赤い光で。"
        case .first: "試験管のままで 十分。みつは 1てき、虫は 小さく切って。"
        case .growing: "エサ場と 巣を 分けると、そうじが しやすくなります。ひっこしは あわてずに。"
        case .city: "虫を 多めに。広すぎる巣は ゴミがたまるので、少しずつ 広げます。"
        }
    }

    @MainActor private var card: Image {
        let v = VStack(spacing: 10) { Text(c.name).font(.title.weight(.black)); NestView(count: c.count ?? Count(), asleep: c.asleep != nil, species: c.species).frame(width: 340, height: 330).clipShape(RoundedRectangle(cornerRadius: 24)); Text("\(c.species.name)　働きアリ \(c.count?.workers ?? 0)匹").font(.headline); Text("ありべや　ryomasolid.github.io/apps/").font(.caption).foregroundStyle(Soil.quiet) }.padding(24).foregroundStyle(Soil.cream).background(Soil.deep)
        let r = ImageRenderer(content: v); r.scale = 3; return r.uiImage.map { Image(uiImage: $0) } ?? Image(systemName: "ant")
    }
}
