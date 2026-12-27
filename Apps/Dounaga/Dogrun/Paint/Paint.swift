import SwiftUI

/// 首輪の赤と、毛布の青緑。地はミルクティー色。
enum Paint {
    static let milk = rgb(0xF7EBDD), card = rgb(0xFFFBF5), collar = rgb(0xC2402F), blanket = rgb(0x2F7F86), cocoa = rgb(0x43281C), latte = rgb(0x846755)
    static let honey = rgb(0xE5A02E), rust = rgb(0xD9692A), alert = rgb(0xAB1F1F), line = rgb(0xE6D3BF)

    static func rgb(_ v: Int) -> Color { Color(red: Double(v >> 16) / 255, green: Double(v >> 8 & 0xFF) / 255, blue: Double(v & 0xFF) / 255) }
    static func gait(_ g: Gait) -> Color { [blanket, honey, rust, alert][g.rawValue] }
    static func level(_ l: Heads.Level) -> Color { [blanket, rgb(0xB06A00), alert][l.rawValue] }
}

extension Coat {
    /// 体・耳・足先
    var tones: (body: Color, ear: Color, tan: Color) {
        switch self {
        case .red: (Paint.rgb(0xB9642F), Paint.rgb(0x8C4420), Paint.rgb(0xD08B55))
        case .blackTan: (Paint.rgb(0x3B3331), Paint.rgb(0x241E1D), Paint.rgb(0xC07A41))
        case .chocolate: (Paint.rgb(0x6A4131), Paint.rgb(0x4C2C20), Paint.rgb(0xC58A55))
        case .cream: (Paint.rgb(0xE2BD8B), Paint.rgb(0xC5965E), Paint.rgb(0xF0D9B7))
        case .dapple: (Paint.rgb(0x8E8A8A), Paint.rgb(0x5B5555), Paint.rgb(0xC99461))
        }
    }
}

/// 毎日ひと節ずつつながる、どうながの犬。記録のない日は、すきとおった節になる。
struct LongDog: View {
    var coat: Coat
    var links: [Link]
    var letters = true

    var body: some View {
        Canvas { c, size in draw(c, size) }
            .accessibilityElement().accessibilityLabel("\(links.count)日のうち\(links.filter { $0.gait != nil }.count)日を記録した長い犬")
    }

    private func draw(_ c: GraphicsContext, _ size: CGSize) {
        let t = coat.tones
        let foot: CGFloat = letters ? 24 : 4
        let h = min((size.height - foot) * 0.42, size.width * 0.17)
        let top = size.height - foot - h * 1.42
        let left = h * 0.62, right = size.width - h * 1.28
        let body = CGRect(x: left, y: top, width: right - left, height: h)

        // しっぽ
        var tail = Path()
        tail.move(to: CGPoint(x: body.minX + h * 0.2, y: top + h * 0.3))
        tail.addQuadCurve(to: CGPoint(x: h * 0.08, y: top - h * 0.55), control: CGPoint(x: h * 0.05, y: top + h * 0.2))
        c.stroke(tail, with: .color(t.body), style: StrokeStyle(lineWidth: h * 0.2, lineCap: .round))
        // 足（おくの2本は濃く）
        for (x, back) in [(0.14, true), (0.86, true), (0.05, false), (0.77, false)] {
            let w = h * 0.3, px = body.minX + body.width * x + (back ? h * 0.1 : 0)
            c.fill(Path(roundedRect: CGRect(x: px, y: top + h * 0.6, width: w, height: h * 0.76), cornerRadius: w * 0.45), with: .color(back ? t.ear : t.body))
            c.fill(Path(roundedRect: CGRect(x: px, y: top + h * 1.16, width: w * 1.32, height: h * 0.24), cornerRadius: h * 0.12), with: .color(t.tan))
        }
        // 体：1日ひと節
        let step = body.width / CGFloat(max(1, links.count))
        var inner = c
        inner.clip(to: Path(roundedRect: body, cornerRadius: h * 0.5))
        inner.fill(Path(body), with: .color(t.body))
        for (n, l) in links.enumerated() {
            let r = CGRect(x: body.minX + CGFloat(n) * step, y: top, width: step + 0.5, height: h)
            switch l.gait {
            case nil: inner.fill(Path(r), with: .color(Paint.milk.opacity(0.62)))
            case .fine?: break
            case let g?: inner.fill(Path(r), with: .color(Paint.gait(g)))
            }
            if n > 0 {
                var seam = Path(); seam.move(to: CGPoint(x: r.minX, y: top)); seam.addQuadCurve(to: CGPoint(x: r.minX, y: top + h), control: CGPoint(x: r.minX + h * 0.12, y: top + h * 0.5))
                inner.stroke(seam, with: .color(.white.opacity(0.35)), lineWidth: 1.2)
            }
        }
        // 首と顔
        let hx = right + h * 0.18, hy = top - h * 0.16
        var neck = Path()
        neck.move(to: CGPoint(x: right - h * 0.62, y: top + h * 0.05)); neck.addLine(to: CGPoint(x: hx - h * 0.1, y: hy - h * 0.35))
        neck.addLine(to: CGPoint(x: hx + h * 0.35, y: hy + h * 0.3)); neck.addLine(to: CGPoint(x: right - h * 0.05, y: top + h * 0.8)); neck.closeSubpath()
        c.fill(neck, with: .color(t.body))
        var band = Path(); band.move(to: CGPoint(x: right - h * 0.3, y: top - h * 0.2)); band.addLine(to: CGPoint(x: right + h * 0.12, y: top + h * 0.52))
        c.stroke(band, with: .color(Paint.collar), style: StrokeStyle(lineWidth: h * 0.15, lineCap: .round))
        c.fill(Path(ellipseIn: CGRect(x: right - h * 0.02, y: top + h * 0.42, width: h * 0.22, height: h * 0.22)), with: .color(Paint.honey))
        c.fill(Path(ellipseIn: CGRect(x: hx - h * 0.36, y: hy - h * 0.62, width: h * 0.92, height: h * 0.84)), with: .color(t.body))
        var snout = Path()
        snout.move(to: CGPoint(x: hx + h * 0.2, y: hy - h * 0.42)); snout.addQuadCurve(to: CGPoint(x: hx + h * 1.02, y: hy - h * 0.12), control: CGPoint(x: hx + h * 0.72, y: hy - h * 0.34))
        snout.addQuadCurve(to: CGPoint(x: hx + h * 0.12, y: hy + h * 0.2), control: CGPoint(x: hx + h * 0.98, y: hy + h * 0.24)); snout.closeSubpath()
        c.fill(snout, with: .color(t.tan))
        c.fill(Path(ellipseIn: CGRect(x: hx + h * 0.88, y: hy - h * 0.25, width: h * 0.2, height: h * 0.17)), with: .color(Paint.cocoa))
        c.fill(Path(ellipseIn: CGRect(x: hx + h * 0.2, y: hy - h * 0.38, width: h * 0.13, height: h * 0.15)), with: .color(.black.opacity(0.85)))
        c.fill(Path(ellipseIn: CGRect(x: hx + h * 0.23, y: hy - h * 0.36, width: h * 0.045, height: h * 0.05)), with: .color(.white))
        var ear = Path()
        ear.move(to: CGPoint(x: hx - h * 0.05, y: hy - h * 0.52)); ear.addCurve(to: CGPoint(x: hx - h * 0.3, y: hy + h * 0.42), control1: CGPoint(x: hx - h * 0.62, y: hy - h * 0.4), control2: CGPoint(x: hx - h * 0.66, y: hy + h * 0.3))
        ear.addCurve(to: CGPoint(x: hx - h * 0.05, y: hy - h * 0.52), control1: CGPoint(x: hx + h * 0.1, y: hy + h * 0.45), control2: CGPoint(x: hx + h * 0.14, y: hy - h * 0.1))
        c.fill(ear, with: .color(t.ear))

        guard letters else { return }
        for (n, l) in links.enumerated() where links.count <= 10 {
            let day = Stamp.date(l.stamp).formatted(.dateTime.weekday(.narrow).locale(Locale(identifier: "ja_JP")))
            c.draw(Text(n == links.count - 1 ? "今日" : day).font(.caption2.weight(.heavy)).foregroundStyle(Paint.latte), at: CGPoint(x: body.minX + (CGFloat(n) + 0.5) * step, y: size.height - 9))
        }
    }
}

/// 白い紙。見出しの左に首輪の線。
struct Paper<C: View>: View {
    var title: String?
    var trailing: String = ""
    @ViewBuilder var content: C
    init(_ title: String? = nil, trailing: String = "", @ViewBuilder content: () -> C) { (self.title, self.trailing, self.content) = (title, trailing, content()) }
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let title {
                HStack(spacing: 8) {
                    Capsule().fill(Paint.collar).frame(width: 5, height: 18)
                    Text(title).font(.headline)
                    Spacer()
                    Text(trailing).font(.subheadline.weight(.semibold)).foregroundStyle(Paint.latte)
                }
            }
            content
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(Paint.card, in: RoundedRectangle(cornerRadius: 18)).overlay(RoundedRectangle(cornerRadius: 18).stroke(Paint.line))
    }
}

struct Tag: View {
    var text: String
    var on: Bool
    var tint = Paint.blanket
    var act: () -> Void
    var body: some View {
        Button(action: act) {
            Text(text).font(.subheadline.weight(.semibold)).padding(.horizontal, 13).frame(minHeight: 44)
                .foregroundStyle(on ? .white : Paint.cocoa).background(on ? tint : Paint.milk, in: RoundedRectangle(cornerRadius: 12))
        }.buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// 入りきらない札を次の行へ送る。
struct Wrap: Layout {
    var gap: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = place(subviews, proposal.width ?? 320)
        return CGSize(width: proposal.width ?? 320, height: rows.map { $0.y + $0.size.height }.max() ?? 0)
    }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (s, p) in zip(subviews, place(subviews, b.width)) { s.place(at: CGPoint(x: b.minX + p.x, y: b.minY + p.y), proposal: ProposedViewSize(p.size)) }
    }
    private func place(_ subs: Subviews, _ width: CGFloat) -> [(x: CGFloat, y: CGFloat, size: CGSize)] {
        var x: CGFloat = 0, y: CGFloat = 0, tall: CGFloat = 0
        return subs.map { s in
            var z = s.sizeThatFits(.unspecified); z.width = min(z.width, width)
            if x > 0, x + z.width > width { x = 0; y += tall + gap; tall = 0 }
            defer { x += z.width + gap; tall = max(tall, z.height) }
            return (x, y, z)
        }
    }
}

struct MainButton: ButtonStyle {
    var tint = Paint.collar
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 54)
            .background(tint.opacity(configuration.isPressed ? 0.8 : 1), in: RoundedRectangle(cornerRadius: 16))
    }
}

struct HeadsRow: View {
    var heads: Heads
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: heads.level == .now ? "cross.case.fill" : heads.level == .care ? "exclamationmark.triangle.fill" : "lightbulb.fill").font(.title3)
            VStack(alignment: .leading, spacing: 4) { Text(heads.title).font(.headline); Text(heads.text).font(.subheadline) }
            Spacer(minLength: 0)
        }
        .foregroundStyle(heads.level == .now ? .white : Paint.cocoa).padding(14)
        .background(heads.level == .now ? Paint.alert : Paint.level(heads.level).opacity(0.16), in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }
}
