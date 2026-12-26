import SwiftUI
import UIKit

/// レモン色の紙に、灰色とほっぺのオレンジ。
enum Ink {
    static let paper = Color(red: 1.00, green: 0.975, blue: 0.86)
    static let lemon = Color(red: 0.99, green: 0.87, blue: 0.40)
    static let cheek = Color(red: 0.95, green: 0.49, blue: 0.27)
    static let gray = Color(red: 0.42, green: 0.42, blue: 0.44)
    static let text = Color(red: 0.23, green: 0.22, blue: 0.24)
    static let leaf = Color(red: 0.20, green: 0.47, blue: 0.40)
    static let night = Color(red: 0.16, green: 0.18, blue: 0.33)
    static let red = Color(red: 0.77, green: 0.20, blue: 0.18)
}

extension View {
    func sheetOfPaper(_ color: Color = .white) -> some View {
        padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(color, in: UnevenRoundedRectangle(topLeadingRadius: 26, bottomLeadingRadius: 10, bottomTrailingRadius: 26, topTrailingRadius: 10))
    }

    func bigButton() -> some View {
        font(.headline).foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 54).background(Ink.leaf, in: Capsule())
    }
}

/// オカメインコの絵。冠羽の角度と羽色が変わる。
struct CockatielView: View {
    var crest: Crest
    var plumage: Plumage

    private var body1: Color {
        switch plumage {
        case .lutino: Color(red: 1, green: 0.95, blue: 0.72)
        case .cinnamon: Color(red: 0.74, green: 0.62, blue: 0.50)
        case .pied: Color(red: 0.98, green: 0.93, blue: 0.75)
        default: Color(red: 0.60, green: 0.61, blue: 0.64)
        }
    }
    private var wing: Color {
        switch plumage {
        case .lutino: Color(red: 0.99, green: 0.90, blue: 0.55)
        case .cinnamon: Color(red: 0.62, green: 0.49, blue: 0.38)
        case .pied: Color(red: 0.62, green: 0.62, blue: 0.65)
        default: Color(red: 0.45, green: 0.46, blue: 0.50)
        }
    }
    private var face: Color { plumage == .whiteface ? .white : Color(red: 0.99, green: 0.88, blue: 0.42) }
    private var lean: Double { crest == .up ? -4 : crest == .soft ? -40 : -76 }

    var body: some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height) / 200
            ZStack(alignment: .topLeading) {
                Capsule().fill(wing).frame(width: 24, height: 86).rotationEffect(.degrees(24)).offset(x: 34, y: 112)
                Ellipse().fill(body1).frame(width: 98, height: 118).rotationEffect(.degrees(10)).offset(x: 52, y: 74)
                ForEach(0..<4, id: \.self) { n in
                    Feather().fill(n == 0 ? body1 : face).stroke(Ink.text.opacity(0.12), lineWidth: 1)
                        .frame(width: 13, height: 52 - CGFloat(n) * 5)
                        .rotationEffect(.degrees(lean - 10 + Double(n) * 9), anchor: .bottom)
                        .offset(x: 88 + CGFloat(n) * 5, y: -4 + CGFloat(n) * 5)
                }
                Circle().fill(face).frame(width: 84, height: 84).offset(x: 66, y: 34)
                Circle().fill(Ink.cheek).frame(width: 25, height: 25).offset(x: 88, y: 76)
                Beak().fill(Color(red: 0.80, green: 0.73, blue: 0.66)).frame(width: 21, height: 27).offset(x: 141, y: 70)
                Circle().fill(Ink.text).frame(width: 14, height: 14).offset(x: 116, y: 60)
                Circle().fill(.white).frame(width: 5, height: 5).offset(x: 123, y: 62)
                Ellipse().fill(wing).frame(width: 48, height: 86).rotationEffect(.degrees(20)).offset(x: 54, y: 98)
                if plumage == .pearl {
                    ForEach(0..<9, id: \.self) { n in
                        Ellipse().fill(.white.opacity(0.75)).frame(width: 9, height: 6).offset(x: 66 + CGFloat(n % 3) * 11 - CGFloat(n / 3) * 5, y: 114 + CGFloat(n / 3) * 17)
                    }
                }
                Capsule().fill(Color(red: 0.62, green: 0.44, blue: 0.29)).frame(width: 176, height: 13).offset(x: 12, y: 184)
                ForEach([96, 116], id: \.self) { x in
                    Capsule().fill(Color(red: 0.75, green: 0.60, blue: 0.55)).frame(width: 14, height: 17).offset(x: CGFloat(x), y: 180)
                }
            }
            .frame(width: 200, height: 200, alignment: .topLeading)
            .scaleEffect(s, anchor: .topLeading)
            .offset(x: (g.size.width - 200 * s) / 2, y: (g.size.height - 200 * s) / 2)
            .animation(.spring(duration: 0.45, bounce: 0.45), value: crest)
        }
        .accessibilityElement()
        .accessibilityLabel("とさかは\(crest.label)")
    }

    private struct Feather: Shape {
        func path(in r: CGRect) -> Path {
            var p = Path()
            p.move(to: CGPoint(x: r.midX, y: r.maxY))
            p.addQuadCurve(to: CGPoint(x: r.midX - r.width * 0.3, y: r.minY), control: CGPoint(x: r.minX - r.width * 0.5, y: r.midY))
            p.addQuadCurve(to: CGPoint(x: r.midX, y: r.maxY), control: CGPoint(x: r.maxX + r.width * 0.5, y: r.midY))
            return p
        }
    }

    private struct Beak: Shape {
        func path(in r: CGRect) -> Path {
            var p = Path()
            p.move(to: r.origin)
            p.addQuadCurve(to: CGPoint(x: r.maxX * 0.7, y: r.maxY), control: CGPoint(x: r.maxX * 1.3, y: r.minY))
            p.addQuadCurve(to: CGPoint(x: r.minX, y: r.maxY * 0.75), control: CGPoint(x: r.midX, y: r.maxY * 0.7))
            p.closeSubpath()
            return p
        }
    }
}

struct NoticeView: View {
    var notice: Notice
    private var color: Color { notice.level == .urgent ? Ink.red : notice.level == .care ? Ink.cheek : Ink.night }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: notice.level == .tip ? "lightbulb.fill" : "exclamationmark.triangle.fill").foregroundStyle(color)
            VStack(alignment: .leading, spacing: 4) {
                Text(notice.title).font(.headline).foregroundStyle(color)
                Text(notice.body).font(.subheadline).fixedSize(horizontal: false, vertical: true)
            }
        }
        .sheetOfPaper()
    }
}

/// 1つだけ選ぶチップ。もう一度押すと外れる。
struct Picks<T: Identifiable & Equatable>: View where T.ID == String {
    var items: [T]
    var prefix: String
    @Binding var choice: T?
    var label: (T) -> String

    var body: some View {
        HStack(spacing: 8) {
            ForEach(items) { item in
                Button { choice = choice == item ? nil : item } label: {
                    Text(label(item)).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(choice == item ? .white : Ink.text)
                        .background(choice == item ? Ink.leaf : Ink.paper, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("\(prefix)-\(item.id)")
                .accessibilityAddTraits(choice == item ? .isSelected : [])
            }
        }
    }
}

extension UIImage {
    /// 保存用に長い辺を小さくした JPEG。
    static func shrink(_ data: Data, to longest: CGFloat = 1500) -> Data? {
        guard let image = UIImage(data: data), image.size.width > 0, image.size.height > 0 else { return nil }
        let k = min(1, longest / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * k, height: image.size.height * k)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).jpegData(withCompressionQuality: 0.82) { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
    }
}

extension Date {
    func jp(_ template: String) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = template
        return f.string(from: self)
    }
}
