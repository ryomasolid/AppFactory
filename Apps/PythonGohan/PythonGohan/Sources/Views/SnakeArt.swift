import PhotosUI
import SwiftUI
import UIKit

/// とぐろを巻いたボールパイソンの絵（写真がないとき）。
struct CoiledPython: View {
    var body: some View {
        Canvas { ctx, size in
            let s = min(size.width, size.height)
            let o = CGPoint(x: (size.width - s) / 2, y: (size.height - s) / 2)
            func pt(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: o.x + x * s, y: o.y + y * s) }
            let base = Color(hex: 0x4A3520, night: 0x5E4630)
            let band = Color(hex: 0xC8913F, night: 0xD9A456)

            // とぐろ：下から3段の楕円の輪。
            for (i, (y, w)) in [(0.74, 0.74), (0.6, 0.62), (0.47, 0.5)].enumerated() {
                let rect = CGRect(x: o.x + (0.5 - w / 2) * s, y: o.y + (y - 0.09) * s, width: w * s, height: 0.2 * s)
                ctx.fill(Path(ellipseIn: rect), with: .color(base))
                // 模様のまだら。
                for k in 0..<5 {
                    let fx = 0.5 - w / 2 + w * (0.12 + Double(k) * 0.18) + Double(i) * 0.02
                    let r = CGRect(x: o.x + fx * s, y: o.y + (y - 0.04) * s, width: 0.09 * s, height: 0.07 * s)
                    ctx.fill(Path(ellipseIn: r), with: .color(band))
                }
            }
            // 首と頭。
            var neck = Path()
            neck.move(to: pt(0.58, 0.42))
            neck.addQuadCurve(to: pt(0.62, 0.22), control: pt(0.7, 0.32))
            ctx.stroke(neck, with: .color(base), style: StrokeStyle(lineWidth: s * 0.1, lineCap: .round))
            let head = CGRect(x: o.x + 0.5 * s, y: o.y + 0.13 * s, width: 0.22 * s, height: 0.15 * s)
            ctx.fill(Path(ellipseIn: head), with: .color(base))
            ctx.fill(Path(ellipseIn: CGRect(x: o.x + 0.55 * s, y: o.y + 0.15 * s, width: 0.1 * s, height: 0.05 * s)), with: .color(band))
            ctx.fill(Path(ellipseIn: CGRect(x: o.x + 0.56 * s, y: o.y + 0.19 * s, width: 0.035 * s, height: 0.035 * s)), with: .color(.black))
            // 舌。
            var tongue = Path()
            tongue.move(to: pt(0.5, 0.22))
            tongue.addLine(to: pt(0.43, 0.21))
            tongue.move(to: pt(0.45, 0.215))
            tongue.addLine(to: pt(0.41, 0.19))
            tongue.move(to: pt(0.45, 0.215))
            tongue.addLine(to: pt(0.41, 0.235))
            ctx.stroke(tongue, with: .color(Color(hex: 0xD2475A, night: 0xE86A7A)), style: StrokeStyle(lineWidth: s * 0.014, lineCap: .round))
        }
        .accessibilityHidden(true)
    }
}

struct SnakeAvatar: View {
    let snake: Snake
    var size: CGFloat = 44

    var body: some View {
        Group {
            if let d = snake.photo, let ui = UIImage(data: d) {
                Image(uiImage: ui).resizable().scaledToFill()
            } else {
                CoiledPython().padding(size * 0.08).background(Theme.sand)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }
}

/// 写真をえらぶ（システムのピッカーなので許可はいらない）。
struct PhotoChooser: View {
    @Binding var data: Data?
    @State private var item: PhotosPickerItem?

    var body: some View {
        HStack(spacing: 16) {
            Group {
                if let d = data, let ui = UIImage(data: d) {
                    Image(uiImage: ui).resizable().scaledToFill()
                } else {
                    CoiledPython().padding(8).background(Theme.sand)
                }
            }
            .frame(width: 76, height: 76)
            .clipShape(Circle())
            VStack(alignment: .leading, spacing: 8) {
                PhotosPicker(selection: $item, matching: .images) {
                    Label(data == nil ? "写真をえらぶ" : "写真をかえる", systemImage: "photo")
                }
                if data != nil {
                    Button("写真をはずす", role: .destructive) { data = nil }.font(.footnote)
                }
            }
        }
        .onChange(of: item) { _, picked in
            guard let picked else { return }
            Task {
                if let raw = try? await picked.loadTransferable(type: Data.self), let img = UIImage(data: raw) {
                    data = Self.shrink(img)
                }
            }
        }
    }

    /// 長い辺を 800px にして JPEG に。
    static func shrink(_ img: UIImage) -> Data? {
        let side: CGFloat = 800
        let k = min(1, side / max(img.size.width, img.size.height))
        let sz = CGSize(width: img.size.width * k, height: img.size.height * k)
        return UIGraphicsImageRenderer(size: sz).image { _ in img.draw(in: CGRect(origin: .zero, size: sz)) }.jpegData(compressionQuality: 0.8)
    }
}
