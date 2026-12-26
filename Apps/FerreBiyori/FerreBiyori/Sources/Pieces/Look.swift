import PhotosUI
import SwiftUI
import UIKit

/// 色：フェレットのマスクの焦げ茶がかったプラムと、ハンモックのミント。地は日記の紙。
enum Ink {
    static let plum = pair(0x7A4A66, 0xD9A6C3)
    static let mint = pair(0x3C8F7E, 0x86CDBD)
    static let honey = pair(0xC98A1B, 0xEFBE62)
    static let red = pair(0xC0392F, 0xF08C80)
    static let paper = pair(0xF8F3EE, 0x171316)
    static let sheet = pair(0xFFFFFF, 0x252025)
    static let text = pair(0x33272E, 0xF1E9ED)

    static func level(_ n: Int) -> Color { [mint, honey, red][min(max(n, 0), 2)] }

    private static func pair(_ day: UInt32, _ night: UInt32) -> Color {
        Color(uiColor: UIColor { t in
            let v = t.userInterfaceStyle == .dark ? night : day
            let c = { (s: UInt32) in CGFloat(v >> s & 255) / 255 }
            return UIColor(red: c(16), green: c(8), blue: c(0), alpha: 1)
        })
    }
}

extension View {
    /// 日記帳に貼った紙。
    func slip() -> some View {
        padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(Ink.sheet, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    func desk() -> some View { background(Ink.paper.ignoresSafeArea()) }
}

struct Heading: View {
    let text: String
    let symbol: String
    var body: some View {
        Label(text, systemImage: symbol).font(.headline).foregroundStyle(Ink.plum).accessibilityAddTraits(.isHeader)
    }
}

struct SignCard: View {
    let sign: Sign

    var body: some View {
        let color = Ink.level(sign.urgency.rawValue)
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: ["info.circle.fill", "exclamationmark.triangle.fill", "cross.case.fill"][sign.urgency.rawValue]).foregroundStyle(color)
            VStack(alignment: .leading, spacing: 3) {
                Text(sign.title).font(.subheadline.bold()).foregroundStyle(Ink.text)
                Text(sign.detail).font(.footnote).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// 選択肢。もう一度押すと外れる。
struct WordRow<W: Pickable>: View where W.AllCases: RandomAccessCollection {
    let title: String
    @Binding var choice: W?
    let tag: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: 6)], spacing: 6) {
                ForEach(W.allCases) { w in
                    let on = choice == w
                    Button { choice = on ? nil : w } label: {
                        Text(w.label).font(.footnote.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                            .frame(maxWidth: .infinity, minHeight: 36)
                            .background(on ? Ink.level(w.level) : Ink.paper, in: Capsule())
                            .foregroundStyle(on ? Ink.sheet : Ink.text)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                    .accessibilityIdentifier("\(tag)-\(w.rawValue)")
                }
            }
        }
    }
}

/// フェレットの顔。マスク模様を毛色で塗りわける。
struct FerretFace: View {
    let coat: Coat
    var size: CGFloat = 48

    private var fur: (head: UInt32, mask: UInt32, eye: UInt32) {
        switch coat {
        case .sable: (0xF1E4D3, 0x5A4036, 0x1D1412)
        case .silver: (0xEDEDEF, 0x9A9AA3, 0x1D1416)
        case .cinnamon: (0xF8E8D6, 0xC07F50, 0x2A1713)
        case .butter: (0xFBEFDB, 0xD0A878, 0x2A1A14)
        case .albino: (0xFFFBF3, 0xFFFBF3, 0xB8434C)
        case .panda: (0xFBF8F4, 0xE6DCD2, 0x1D1412)
        }
    }

    private func color(_ v: UInt32) -> Color { Color(red: Double(v >> 16 & 255) / 255, green: Double(v >> 8 & 255) / 255, blue: Double(v & 255) / 255) }

    var body: some View {
        let f = fur
        Canvas { g, canvas in
            let k = canvas.width / 100
            func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ c: Color) {
                g.fill(Path(ellipseIn: CGRect(x: (x - w / 2) * k, y: (y - h / 2) * k, width: w * k, height: h * k)), with: .color(c))
            }
            g.fill(Path(ellipseIn: CGRect(origin: .zero, size: canvas)), with: .color(color(0xBFDDD4)))
            for x in [24.0, 76] {
                oval(x, 33, 22, 22, color(f.head))
                oval(x, 34, 12, 12, color(0xE8B9AE))
            }
            oval(50, 54, 68, 58, color(f.head))
            // 目のまわりのマスク
            var mask = Path()
            mask.move(to: CGPoint(x: 19 * k, y: 50 * k))
            mask.addQuadCurve(to: CGPoint(x: 50 * k, y: 45 * k), control: CGPoint(x: 34 * k, y: 34 * k))
            mask.addQuadCurve(to: CGPoint(x: 81 * k, y: 50 * k), control: CGPoint(x: 66 * k, y: 34 * k))
            mask.addQuadCurve(to: CGPoint(x: 50 * k, y: 56 * k), control: CGPoint(x: 68 * k, y: 68 * k))
            mask.addQuadCurve(to: CGPoint(x: 19 * k, y: 50 * k), control: CGPoint(x: 32 * k, y: 68 * k))
            g.fill(mask, with: .color(color(f.mask)))
            oval(50, 68, 30, 22, color(0xFFFAF3))
            for x in [35.0, 65] {
                oval(x, 50, 9, 10, color(f.eye))
                oval(x + 1.5, 47.8, 3, 3, .white)
            }
            oval(50, 62, 10, 7, color(0xD98C88))
            var mouth = Path()
            mouth.move(to: CGPoint(x: 43 * k, y: 71 * k))
            mouth.addQuadCurve(to: CGPoint(x: 50 * k, y: 70 * k), control: CGPoint(x: 47 * k, y: 75 * k))
            mouth.addQuadCurve(to: CGPoint(x: 57 * k, y: 71 * k), control: CGPoint(x: 53 * k, y: 75 * k))
            g.stroke(mouth, with: .color(color(0x7A5A50)), style: StrokeStyle(lineWidth: 1.6 * k, lineCap: .round))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

struct Portrait: View {
    let ferret: Ferret
    var size: CGFloat = 48

    var body: some View {
        if let d = ferret.portrait, let ui = UIImage(data: d) {
            Image(uiImage: ui).resizable().scaledToFill().frame(width: size, height: size).clipShape(Circle()).accessibilityHidden(true)
        } else {
            FerretFace(coat: ferret.coat, size: size)
        }
    }
}

/// 写真を選ぶボタン。長辺を縮めた JPEG を渡す。
struct PhotoPick<L: View>: View {
    @Binding var data: Data?
    var longSide: CGFloat = 1400
    @ViewBuilder let label: () -> L
    @State private var item: PhotosPickerItem?

    var body: some View {
        PhotosPicker(selection: $item, matching: .images, label: label)
            .onChange(of: item) { _, new in
                guard let new else { return }
                Task {
                    if let raw = try? await new.loadTransferable(type: Data.self), let small = Self.shrink(raw, longSide) { data = small }
                    item = nil
                }
            }
    }

    static func shrink(_ raw: Data, _ side: CGFloat) -> Data? {
        guard let ui = UIImage(data: raw), ui.size.width > 0, ui.size.height > 0 else { return nil }
        let k = min(1, side / max(ui.size.width, ui.size.height))
        let to = CGSize(width: ui.size.width * k, height: ui.size.height * k)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: to, format: format).jpegData(withCompressionQuality: 0.8) { _ in ui.draw(in: CGRect(origin: .zero, size: to)) }
    }
}

/// 毛の地図：上から見たフェレット。さわるたびに ふさふさ → うすい → はげている。
struct FurCanvas: View {
    @Binding var map: FurMap
    var editable = true

    /// 300×120 の中の位置。頭が左、しっぽが右。
    private func rect(_ s: FurMap.Spot) -> CGRect {
        switch s {
        case .neck: CGRect(x: 62, y: 40, width: 38, height: 40)
        case .back: CGRect(x: 98, y: 32, width: 58, height: 30)
        case .side: CGRect(x: 98, y: 63, width: 58, height: 26)
        case .rump: CGRect(x: 158, y: 33, width: 46, height: 54)
        case .tail: CGRect(x: 206, y: 48, width: 84, height: 24)
        case .belly: CGRect(x: 98, y: 92, width: 58, height: 24)
        }
    }

    var body: some View {
        GeometryReader { geo in
            let k = geo.size.width / 300
            ZStack(alignment: .topLeading) {
                // 頭
                Ellipse().fill(Ink.plum.opacity(0.25)).frame(width: 52 * k, height: 44 * k).offset(x: 12 * k, y: 38 * k)
                Circle().fill(Ink.text).frame(width: 5 * k).offset(x: 26 * k, y: 48 * k)
                Circle().fill(Ink.text).frame(width: 5 * k).offset(x: 26 * k, y: 67 * k)
                ForEach(FurMap.Spot.allCases) { s in
                    let r = rect(s)
                    let level = map[s]
                    Button { map[s] = (level + 1) % 3 } label: {
                        Text(s.label).font(.system(size: 11 * k, weight: .bold)).minimumScaleFactor(0.6)
                            .foregroundStyle(level == 0 ? Ink.text : Ink.sheet)
                            .frame(width: r.width * k, height: r.height * k)
                            .background(level == 0 ? Ink.plum.opacity(0.18) : Ink.level(level), in: RoundedRectangle(cornerRadius: 12 * k, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .allowsHitTesting(editable)
                    .offset(x: r.minX * k, y: r.minY * k)
                    .accessibilityLabel(s.label)
                    .accessibilityValue(FurMap.words[level])
                    .accessibilityIdentifier("fur-\(s.rawValue)")
                }
            }
        }
        .aspectRatio(300 / 120, contentMode: .fit)
    }
}
