import SwiftUI

/// 写真がないときの、うさぎの顔の絵。垂れ耳（ロップ系）は耳を下げる。
struct BunnyFace: View {
    var lop = false
    var fur = Color(lightHex: 0xF3E6D6, darkHex: 0xE8D7C3)

    var body: some View {
        Canvas { ctx, size in
            let s = min(size.width, size.height)
            let cx = size.width / 2, cy = size.height / 2 + s * 0.1
            let inner = Color(red: 0.96, green: 0.70, blue: 0.72)

            func ear(_ dx: CGFloat) {
                var path = Path()
                if lop {
                    path.addEllipse(in: CGRect(x: cx + dx * s * 0.36 - s * 0.11, y: cy - s * 0.22, width: s * 0.22, height: s * 0.46))
                } else {
                    path.addEllipse(in: CGRect(x: cx + dx * s * 0.15 - s * 0.09, y: cy - s * 0.62, width: s * 0.18, height: s * 0.48))
                }
                ctx.fill(path, with: .color(fur))
                if !lop {
                    let pink = Path(ellipseIn: CGRect(x: cx + dx * s * 0.15 - s * 0.045, y: cy - s * 0.56, width: s * 0.09, height: s * 0.34))
                    ctx.fill(pink, with: .color(inner))
                }
            }
            if !lop { ear(-1); ear(1) }
            ctx.fill(Path(ellipseIn: CGRect(x: cx - s * 0.32, y: cy - s * 0.28, width: s * 0.64, height: s * 0.56)), with: .color(fur))
            if lop { ear(-1); ear(1) }

            let eye = Color(red: 0.24, green: 0.17, blue: 0.13)
            for dx in [-1.0, 1.0] {
                ctx.fill(Path(ellipseIn: CGRect(x: cx + dx * s * 0.13 - s * 0.035, y: cy - s * 0.08, width: s * 0.07, height: s * 0.08)), with: .color(eye))
                ctx.fill(Path(ellipseIn: CGRect(x: cx + dx * s * 0.2 - s * 0.05, y: cy + s * 0.04, width: s * 0.1, height: s * 0.06)), with: .color(inner.opacity(0.6)))
            }
            var nose = Path()
            nose.move(to: CGPoint(x: cx - s * 0.03, y: cy + s * 0.03))
            nose.addLine(to: CGPoint(x: cx + s * 0.03, y: cy + s * 0.03))
            nose.addLine(to: CGPoint(x: cx, y: cy + s * 0.065))
            nose.closeSubpath()
            ctx.fill(nose, with: .color(inner))
            var mouth = Path()
            mouth.move(to: CGPoint(x: cx, y: cy + s * 0.065))
            mouth.addQuadCurve(to: CGPoint(x: cx - s * 0.05, y: cy + s * 0.11), control: CGPoint(x: cx - s * 0.005, y: cy + s * 0.11))
            mouth.move(to: CGPoint(x: cx, y: cy + s * 0.065))
            mouth.addQuadCurve(to: CGPoint(x: cx + s * 0.05, y: cy + s * 0.11), control: CGPoint(x: cx + s * 0.005, y: cy + s * 0.11))
            ctx.stroke(mouth, with: .color(eye.opacity(0.7)), lineWidth: max(1, s * 0.012))
        }
    }
}

/// 丸い顔写真（なければ絵）。
struct BunnyBadge: View {
    let bunny: Bunny
    var size: CGFloat = 44

    var body: some View {
        Group {
            if let data = bunny.photo, let image = UIImage(data: data) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                BunnyFace(lop: bunny.breed.isLop)
                    .background(Tone.carrot.opacity(0.18))
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }
}

extension Breed {
    var isLop: Bool { [.hollandLop, .americanFuzzyLop, .miniLop].contains(self) }
}
