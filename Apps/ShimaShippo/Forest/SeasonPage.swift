import Charts
import SwiftUI

struct SeasonPage: View {
    var c: Chipmunk
    @State private var year = Cal.g.component(.year, from: .now)
    private var thisYear: Int { Cal.g.component(.year, from: .now) }
    private var week: Int { min(51, (Cal.g.ordinality(of: .day, in: .year, for: .now)! - 1) / 7) }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 10) {
                    HStack {
                        Button("前の年", systemImage: "chevron.left") { year -= 1 }.labelStyle(.iconOnly).frame(width: 44, height: 44)
                        Spacer(); Text(verbatim: "\(year)年の輪").heading(); Spacer()
                        Button("次の年", systemImage: "chevron.right") { year += 1 }.labelStyle(.iconOnly).frame(width: 44, height: 44).disabled(year >= thisYear)
                    }
                    ring.frame(height: 320)
                    HStack(spacing: 10) { ForEach(Mood.allCases) { m in HStack(spacing: 4) { Circle().fill(Twig.of(m)).frame(width: 11, height: 11); Text(m.label).font(.caption2.bold()) } } }
                    ShareLink(item: picture, preview: SharePreview("\(c.name)の1年", image: picture)) { Label("輪をシェア", systemImage: "square.and.arrow.up").font(.subheadline.bold()).frame(minHeight: 44) }
                }.leaf()
                spans
                weight
                rooms
            }.padding(18)
        }
        .background(Twig.paper).navigationTitle("季節").navigationBarTitleDisplayMode(.inline)
    }

    private var ring: some View {
        ZStack {
            YearRing(moods: SeasonRing.ring(c, year: year), now: year == thisYear ? week : nil)
            Squirrel(mood: c.notes.last { $0.mood != nil }?.mood ?? .normal).frame(width: 118, height: 118)
        }
    }

    @MainActor private var picture: Image {
        let v = VStack(spacing: 8) { Text(verbatim: "\(c.name)の \(year)年").font(.system(size: 26, weight: .black, design: .serif)); ring.frame(width: 340, height: 340); Text("しましっぽ　ryomasolid.github.io/apps/").font(.caption.bold()).foregroundStyle(Twig.dim) }.padding(24).foregroundStyle(Twig.bark).background(Twig.paper)
        let r = ImageRenderer(content: v); r.scale = 3
        return r.uiImage.map(Image.init(uiImage:)) ?? Image(systemName: "circle.dashed")
    }

    private var spans: some View {
        let s = SeasonRing.wildSpans(c).reversed()
        return VStack(alignment: .leading, spacing: 10) {
            Text("荒ぶる時期の 記録").heading()
            if s.isEmpty { Text("ピリピリ・荒ぶる を つけると、始まりと おわりを ここに まとめます。来年の 心がまえに。").font(.subheadline).foregroundStyle(Twig.dim) }
            ForEach(Array(s.prefix(6).enumerated()), id: \.offset) { _, x in
                HStack { Circle().fill(Twig.maple).frame(width: 9, height: 9); Text("\(Cal.text(x.lowerBound)) 〜 \(x.upperBound.map(Cal.text) ?? "いま")").font(.subheadline.bold()); Spacer(); Text("\(Cal.days(x.lowerBound, x.upperBound ?? .now) + 1)日").font(.subheadline).foregroundStyle(Twig.dim) }
            }
            Text("おだやかな記録が 3回つづくと「おわり」と数えます。").font(.caption).foregroundStyle(Twig.dim)
        }.leaf()
    }

    private var weight: some View {
        let w = c.notes.filter { $0.grams != nil && Cal.days($0.day, .now) <= 365 }
        return VStack(alignment: .leading, spacing: 10) {
            Text("体重の 1年").heading()
            if w.count < 2 { Text("2回はかると 線になります。").font(.subheadline).foregroundStyle(Twig.dim) } else {
                let g = w.compactMap(\.grams)
                Chart(w) { n in
                    AreaMark(x: .value("日", n.day), yStart: .value("下", g.min()! - 6), yEnd: .value("g", n.grams!)).foregroundStyle(Twig.acorn.opacity(0.18))
                    LineMark(x: .value("日", n.day), y: .value("g", n.grams!)).foregroundStyle(Twig.acorn).lineStyle(StrokeStyle(lineWidth: 3))
                }.chartYScale(domain: (g.min()! - 6)...(g.max()! + 4)).frame(height: 180).environment(\.locale, Locale(identifier: "ja_JP"))
            }
            Text("おとなは 70〜120g ほど。秋に ふえて 春に へる子が います。").font(.caption).foregroundStyle(Twig.dim)
        }.leaf()
    }

    private var rooms: some View {
        let r = Array(c.notes.filter { $0.room != nil }.suffix(30))
        return VStack(alignment: .leading, spacing: 10) {
            Text("部屋の温度").heading()
            if r.count < 2 { Text("2回つけると 線になります。").font(.subheadline).foregroundStyle(Twig.dim) } else {
                Chart {
                    RectangleMark(yStart: .value("下", 20), yEnd: .value("上", 25)).foregroundStyle(Twig.fern.opacity(0.25))
                    RuleMark(y: .value("下限", 15)).foregroundStyle(Twig.frost).lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    ForEach(r) { n in LineMark(x: .value("日", n.day), y: .value("℃", n.room!)).foregroundStyle(Twig.moss); PointMark(x: .value("日", n.day), y: .value("℃", n.room!)).foregroundStyle(Twig.of(SeasonRing.Room(n.room!))) }
                }.chartYScale(domain: min(10, r.compactMap(\.room).min()! - 2)...max(30, r.compactMap(\.room).max()! + 2)).frame(height: 170).environment(\.locale, Locale(identifier: "ja_JP"))
            }
            Text("緑の帯が 20〜25℃、点線が 15℃。").font(.caption).foregroundStyle(Twig.dim)
        }.leaf()
    }
}
