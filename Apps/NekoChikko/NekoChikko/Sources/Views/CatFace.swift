import SwiftUI

/// 写真がないときの猫の顔。
struct CatFace: View {
    var coat = Color(l: 0xF2C48F, d: 0xE7B47E)

    var body: some View {
        Canvas { g, size in
            let s = min(size.width, size.height)
            let o = CGPoint(x: size.width / 2, y: size.height / 2 + s * 0.06)
            let dark = Color(red: 0.24, green: 0.18, blue: 0.20)
            for side in [-1.0, 1.0] {
                var ear = Path()
                ear.move(to: CGPoint(x: o.x + side * s * 0.34, y: o.y - s * 0.06))
                ear.addLine(to: CGPoint(x: o.x + side * s * 0.30, y: o.y - s * 0.44))
                ear.addLine(to: CGPoint(x: o.x + side * s * 0.06, y: o.y - s * 0.26))
                ear.closeSubpath()
                g.fill(ear, with: .color(coat))
                var inner = Path()
                inner.move(to: CGPoint(x: o.x + side * s * 0.29, y: o.y - s * 0.14))
                inner.addLine(to: CGPoint(x: o.x + side * s * 0.28, y: o.y - s * 0.34))
                inner.addLine(to: CGPoint(x: o.x + side * s * 0.14, y: o.y - s * 0.24))
                inner.closeSubpath()
                g.fill(inner, with: .color(Color(red: 0.97, green: 0.72, blue: 0.75)))
            }
            g.fill(Path(ellipseIn: CGRect(x: o.x - s * 0.36, y: o.y - s * 0.3, width: s * 0.72, height: s * 0.6)), with: .color(coat))
            for side in [-1.0, 1.0] {
                g.fill(Path(ellipseIn: CGRect(x: o.x + side * s * 0.14 - s * 0.04, y: o.y - s * 0.08, width: s * 0.08, height: s * 0.1)), with: .color(dark))
                for k in [-1.0, 1.0] {
                    var w = Path()
                    w.move(to: CGPoint(x: o.x + side * s * 0.12, y: o.y + s * 0.08))
                    w.addLine(to: CGPoint(x: o.x + side * s * 0.4, y: o.y + s * 0.06 + k * s * 0.04))
                    g.stroke(w, with: .color(dark.opacity(0.45)), lineWidth: max(1, s * 0.01))
                }
            }
            var nose = Path()
            nose.move(to: CGPoint(x: o.x - s * 0.03, y: o.y + s * 0.04))
            nose.addLine(to: CGPoint(x: o.x + s * 0.03, y: o.y + s * 0.04))
            nose.addLine(to: CGPoint(x: o.x, y: o.y + s * 0.075))
            nose.closeSubpath()
            g.fill(nose, with: .color(Color(red: 0.92, green: 0.55, blue: 0.6)))
            var mouth = Path()
            mouth.move(to: CGPoint(x: o.x - s * 0.06, y: o.y + s * 0.11))
            mouth.addQuadCurve(to: CGPoint(x: o.x, y: o.y + s * 0.08), control: CGPoint(x: o.x - s * 0.03, y: o.y + s * 0.13))
            mouth.addQuadCurve(to: CGPoint(x: o.x + s * 0.06, y: o.y + s * 0.11), control: CGPoint(x: o.x + s * 0.03, y: o.y + s * 0.13))
            g.stroke(mouth, with: .color(dark.opacity(0.7)), lineWidth: max(1, s * 0.012))
        }
    }
}

struct CatIcon: View {
    let cat: Cat
    var size: CGFloat = 40

    var body: some View {
        Group {
            if let data = cat.photo, let ui = UIImage(data: data) {
                Image(uiImage: ui).resizable().scaledToFill()
            } else {
                CatFace(coat: cat.sex == .male ? Color(l: 0xF2C48F, d: 0xE7B47E) : Color(l: 0xC9C4CF, d: 0xB7B1BE))
                    .background(Look.rose.opacity(0.12))
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }
}

/// 画面の上の猫の切り替え。
struct CatPicker: View {
    let cats: [Cat]
    @Binding var selected: String

    var body: some View {
        if cats.count > 1 {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(cats) { c in
                        let on = Picked.cat(cats, selected)?.key == c.key
                        Button { selected = c.key.uuidString } label: {
                            HStack(spacing: 6) {
                                CatIcon(cat: c, size: 26)
                                Text(c.name).font(.subheadline.weight(on ? .bold : .regular))
                            }
                            .padding(.vertical, 6).padding(.horizontal, 10)
                            .background(on ? Look.rose.opacity(0.18) : Look.card, in: Capsule())
                            .foregroundStyle(Look.text)
                        }
                        .accessibilityIdentifier("cat-\(c.name)")
                    }
                }
            }
        }
    }
}
