import SwiftUI

/// 木の巣箱と牧草、そしてオレンジの歯。
enum Wood {
    static let paper = Color(red: 0.965, green: 0.945, blue: 0.905)
    static let grass = Color(red: 0.72, green: 0.78, blue: 0.56)
    static let moss = Color(red: 0.36, green: 0.45, blue: 0.25)
    static let rust = Color(red: 0.76, green: 0.38, blue: 0.13)
    static let ink = Color(red: 0.24, green: 0.18, blue: 0.13)
    static let soft = Color(red: 0.45, green: 0.38, blue: 0.31)
    static let line = Color(red: 0.84, green: 0.78, blue: 0.68)
    static let stop = Color(red: 0.70, green: 0.19, blue: 0.16)
}

struct Plank: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 52)
            .background(Wood.rust, in: RoundedRectangle(cornerRadius: 12)).opacity(configuration.isPressed ? 0.75 : 1)
    }
}

/// 見出しに線を引いたノートのひと区切り。
struct Block<C: View>: View {
    var title: String
    var icon: String
    @ViewBuilder var content: C
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon).font(.system(.headline, design: .serif)).foregroundStyle(Wood.moss)
            Rectangle().fill(Wood.line).frame(height: 1)
            content
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(.white, in: RoundedRectangle(cornerRadius: 14))
        .overlay { RoundedRectangle(cornerRadius: 14).stroke(Wood.line) }
    }
}

extension Tooth {
    var color: Color {
        switch self {
        case .white: Color(red: 0.98, green: 0.97, blue: 0.94)
        case .cream: Color(red: 0.98, green: 0.92, blue: 0.72)
        case .yellow: Color(red: 0.97, green: 0.80, blue: 0.36)
        case .orange: Color(red: 0.94, green: 0.60, blue: 0.18)
        case .deep: Color(red: 0.84, green: 0.42, blue: 0.10)
        }
    }
}

/// 前歯2本のしるし。
struct TeethMark: View {
    var tooth: Tooth?
    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<2, id: \.self) { _ in
                UnevenRoundedRectangle(topLeadingRadius: 3, bottomLeadingRadius: 7, bottomTrailingRadius: 7, topTrailingRadius: 3)
                    .fill(tooth?.color ?? .clear).stroke(Wood.soft.opacity(0.55), style: StrokeStyle(lineWidth: 1.2, dash: tooth == nil ? [3] : []))
            }
        }
        .aspectRatio(0.95, contentMode: .fit)
    }
}

/// 立ち上がったデグー。歯の色がそのまま絵に出る。
struct DeguArt: View {
    var coat: Coat
    var tooth: Tooth?

    private var fur: Color {
        switch coat {
        case .agouti, .pied: Color(red: 0.62, green: 0.46, blue: 0.30)
        case .blue: Color(red: 0.52, green: 0.56, blue: 0.62)
        case .sand: Color(red: 0.86, green: 0.72, blue: 0.52)
        case .black: Color(red: 0.25, green: 0.23, blue: 0.23)
        }
    }

    var body: some View {
        Canvas { ctx, size in
            let k = min(size.width / 100, size.height / 112)
            ctx.translateBy(x: (size.width - 100 * k) / 2, y: size.height - 112 * k)
            ctx.scaleBy(x: k, y: k)
            let belly = Color(red: 0.95, green: 0.88, blue: 0.77)
            let dark = Color(red: 0.16, green: 0.12, blue: 0.10)
            func egg(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ c: Color) { ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: w, height: h)), with: .color(c)) }
            // しっぽ：先だけふさふさ
            var tail = Path()
            tail.move(to: CGPoint(x: 72, y: 100))
            tail.addQuadCurve(to: CGPoint(x: 93, y: 62), control: CGPoint(x: 100, y: 98))
            ctx.stroke(tail, with: .color(fur), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
            egg(88, 48, 9, 19, dark)
            egg(20, 50, 60, 62, fur)
            egg(31, 62, 38, 48, belly)
            for x in [15.0, 63.0] {
                egg(x, 8, 22, 25, fur)
                egg(x + 5, 12, 12, 16, Color(red: 0.80, green: 0.62, blue: 0.56))
            }
            // 頭：鼻先に向かって細い
            var head = Path()
            head.move(to: CGPoint(x: 50, y: 14))
            head.addCurve(to: CGPoint(x: 60, y: 66), control1: CGPoint(x: 94, y: 14), control2: CGPoint(x: 84, y: 60))
            head.addQuadCurve(to: CGPoint(x: 40, y: 66), control: CGPoint(x: 50, y: 70))
            head.addCurve(to: CGPoint(x: 50, y: 14), control1: CGPoint(x: 16, y: 60), control2: CGPoint(x: 6, y: 14))
            ctx.fill(head, with: .color(fur))
            if coat == .pied { egg(42, 15, 16, 34, belly) }
            for x in [24.0, 60.0] {
                egg(x, 31, 16, 17, belly)
                egg(x + 2.5, 33.5, 11, 12, dark)
                egg(x + 8, 35, 3.5, 3.5, .white)
            }
            egg(37, 48, 26, 17, belly)
            egg(45, 46, 10, 6.5, dark)
            for x in [45.4, 50.4] {
                let r = Path(roundedRect: CGRect(x: x, y: 59, width: 4.4, height: 11), cornerRadius: 1.8)
                ctx.fill(r, with: .color((tooth ?? .orange).color))
                ctx.stroke(r, with: .color(dark.opacity(0.5)), lineWidth: 0.6)
            }
            for x in [37.0, 54.0] { egg(x, 76, 9, 12, Color(red: 0.86, green: 0.70, blue: 0.62)) }
            for x in [24.0, 56.0] { egg(x, 104, 20, 8, Color(red: 0.86, green: 0.70, blue: 0.62)) }
        }
        .accessibilityHidden(true)
    }
}

/// えらんだ写真か、なければデグーたちの絵。
struct LeafPicture: View {
    var photo: String?
    var degus: [Degu]
    var checks: [UUID: Check] = [:]
    @EnvironmentObject private var binder: Binder

    var body: some View {
        if let photo, let u = binder.photoURL(photo), let ui = UIImage(contentsOfFile: u.path) {
            Color.clear.overlay { Image(uiImage: ui).resizable().scaledToFill() }.clipped().accessibilityLabel("写真")
        } else {
            HStack(alignment: .bottom, spacing: -8) { ForEach(degus.prefix(4)) { DeguArt(coat: $0.coat, tooth: checks[$0.id]?.tooth) } }
                .padding(.leading, 6).padding(.trailing, 16).padding(.top, 8).frame(maxWidth: .infinity, maxHeight: .infinity).background(Wood.grass)
        }
    }
}

func title(_ key: String, _ format: String = "M月d日（E）") -> String {
    guard let d = DayKey.date(key) else { return key }
    let f = DateFormatter()
    f.calendar = Calendar(identifier: .gregorian)
    f.locale = Locale(identifier: "ja_JP")
    f.dateFormat = format
    return f.string(from: d)
}
