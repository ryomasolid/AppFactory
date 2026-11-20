import SwiftUI

/// 段階ごとの小さな絵（写真がないとき）。幼虫は C 字、蛹は楕円、成虫は角つき。
struct GrubGlyph: View {
    let stage: Stage
    var family: Family = .stag

    var body: some View {
        Canvas { ctx, size in
            let s = min(size.width, size.height)
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let cream = Color(red: 0.98, green: 0.94, blue: 0.84)
            let line = Color(red: 0.55, green: 0.40, blue: 0.26)
            switch stage {
            case .egg:
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - s * 0.18, y: c.y - s * 0.22, width: s * 0.36, height: s * 0.44)), with: .color(cream))
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - s * 0.18, y: c.y - s * 0.22, width: s * 0.36, height: s * 0.44)), with: .color(line.opacity(0.5)), lineWidth: s * 0.03)
            case .l1, .l2, .l3:
                var body = Path()
                body.addArc(center: c, radius: s * 0.26, startAngle: .degrees(200), endAngle: .degrees(520), clockwise: false)
                ctx.stroke(body, with: .color(cream), style: StrokeStyle(lineWidth: s * 0.24, lineCap: .round))
                for i in 0..<6 {
                    let a = Angle.degrees(230 + Double(i) * 45).radians
                    var seg = Path()
                    seg.move(to: CGPoint(x: c.x + cos(a) * s * 0.15, y: c.y + sin(a) * s * 0.15))
                    seg.addLine(to: CGPoint(x: c.x + cos(a) * s * 0.37, y: c.y + sin(a) * s * 0.37))
                    ctx.stroke(seg, with: .color(line.opacity(0.25)), lineWidth: s * 0.02)
                }
                let head = Angle.degrees(200).radians
                let hc = CGPoint(x: c.x + cos(head) * s * 0.26, y: c.y + sin(head) * s * 0.26)
                ctx.fill(Path(ellipseIn: CGRect(x: hc.x - s * 0.1, y: hc.y - s * 0.1, width: s * 0.2, height: s * 0.2)), with: .color(Color(red: 0.80, green: 0.50, blue: 0.20)))
            case .prepupa, .pupa:
                let r = CGRect(x: c.x - s * 0.2, y: c.y - s * 0.34, width: s * 0.4, height: s * 0.68)
                ctx.fill(Path(ellipseIn: r), with: .color(stage == .pupa ? Color(red: 0.93, green: 0.75, blue: 0.48) : cream))
                for i in 1...3 {
                    var band = Path()
                    let y = r.minY + r.height * (0.45 + Double(i) * 0.12)
                    band.move(to: CGPoint(x: r.minX + s * 0.05, y: y))
                    band.addLine(to: CGPoint(x: r.maxX - s * 0.05, y: y))
                    ctx.stroke(band, with: .color(line.opacity(0.35)), lineWidth: s * 0.02)
                }
            case .adult, .gone:
                let dark = Color(red: 0.25, green: 0.16, blue: 0.10)
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - s * 0.2, y: c.y - s * 0.05, width: s * 0.4, height: s * 0.42)), with: .color(dark))
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - s * 0.14, y: c.y - s * 0.2, width: s * 0.28, height: s * 0.2)), with: .color(dark))
                var horn = Path()
                if family == .stag {
                    horn.move(to: CGPoint(x: c.x - s * 0.08, y: c.y - s * 0.18))
                    horn.addQuadCurve(to: CGPoint(x: c.x - s * 0.02, y: c.y - s * 0.44), control: CGPoint(x: c.x - s * 0.2, y: c.y - s * 0.36))
                    horn.move(to: CGPoint(x: c.x + s * 0.08, y: c.y - s * 0.18))
                    horn.addQuadCurve(to: CGPoint(x: c.x + s * 0.02, y: c.y - s * 0.44), control: CGPoint(x: c.x + s * 0.2, y: c.y - s * 0.36))
                } else {
                    horn.move(to: CGPoint(x: c.x, y: c.y - s * 0.18))
                    horn.addQuadCurve(to: CGPoint(x: c.x + s * 0.06, y: c.y - s * 0.46), control: CGPoint(x: c.x - s * 0.06, y: c.y - s * 0.36))
                }
                ctx.stroke(horn, with: .color(dark), style: StrokeStyle(lineWidth: s * 0.05, lineCap: .round))
                var split = Path()
                split.move(to: CGPoint(x: c.x, y: c.y))
                split.addLine(to: CGPoint(x: c.x, y: c.y + s * 0.35))
                ctx.stroke(split, with: .color(.white.opacity(0.25)), lineWidth: s * 0.015)
            }
        }
        .opacity(stage == .gone ? 0.4 : 1)
    }
}

/// 一覧などに出す丸いアイコン（写真があれば写真）。
struct GrubAvatar: View {
    let grub: Grub
    var size: CGFloat = 44

    var body: some View {
        Group {
            if let d = grub.photo, let img = UIImage(data: d) {
                Image(uiImage: img).resizable().scaledToFill()
            } else {
                GrubGlyph(stage: grub.stage, family: grub.species.family)
                    .padding(size * 0.12)
                    .background(Palette.stage(grub.stage).opacity(0.18))
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
    }
}
