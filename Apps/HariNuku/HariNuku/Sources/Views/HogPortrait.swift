import PhotosUI
import SwiftUI
import UIKit

/// 横向きのハリネズミの絵（写真がないときに使う）。
struct HogDrawing: View {
    var body: some View {
        Canvas { ctx, size in
            let s = min(size.width, size.height)
            let ox = (size.width - s) / 2, oy = (size.height - s) / 2
            func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: ox + x * s, y: oy + y * s) }

            // 針（背中のぎざぎざ）。
            var spikes = Path()
            let cx = 0.56, cy = 0.6, rx = 0.36, ry = 0.3
            spikes.move(to: p(0.2, 0.68))
            let count = 13
            for i in 0...count {
                let a = Double.pi * (1.05 + 0.95 * Double(i) / Double(count))
                let out = i % 2 == 0 ? 1.18 : 1.0
                spikes.addLine(to: p(cx + cos(a) * rx * out, cy + sin(a) * ry * out))
            }
            spikes.addLine(to: p(0.92, 0.7))
            spikes.closeSubpath()
            ctx.fill(spikes, with: .color(Color(light: 0x7A563A, dark: 0x9C7353)))

            // 顔とおなか。
            var face = Path()
            face.move(to: p(0.08, 0.66))
            face.addQuadCurve(to: p(0.42, 0.42), control: p(0.22, 0.4))
            face.addQuadCurve(to: p(0.72, 0.78), control: p(0.66, 0.62))
            face.addQuadCurve(to: p(0.08, 0.66), control: p(0.3, 0.84))
            ctx.fill(face, with: .color(Color(light: 0xF3DCC0, dark: 0xE8CBAA)))

            // 耳・目・鼻・ほっぺ。
            ctx.fill(Path(ellipseIn: CGRect(origin: p(0.33, 0.38), size: CGSize(width: s * 0.1, height: s * 0.09))), with: .color(Color(light: 0xE9B9A0, dark: 0xD9A88E)))
            ctx.fill(Path(ellipseIn: CGRect(origin: p(0.255, 0.53), size: CGSize(width: s * 0.055, height: s * 0.06))), with: .color(.black.opacity(0.85)))
            ctx.fill(Path(ellipseIn: CGRect(origin: p(0.045, 0.635), size: CGSize(width: s * 0.06, height: s * 0.05))), with: .color(Color(light: 0x3A2A22, dark: 0x2A1F19)))
            ctx.fill(Path(ellipseIn: CGRect(origin: p(0.27, 0.64), size: CGSize(width: s * 0.08, height: s * 0.045))), with: .color(Color(light: 0xF0A0A0, dark: 0xE08C8C).opacity(0.7)))

            // あし。
            for x in [0.3, 0.6] {
                ctx.fill(Path(roundedRect: CGRect(origin: p(x, 0.77), size: CGSize(width: s * 0.08, height: s * 0.07)), cornerRadius: s * 0.03), with: .color(Color(light: 0xE9C4A6, dark: 0xD8B190)))
            }
        }
        .accessibilityHidden(true)
    }
}

/// 丸い顔写真（なければ絵）。
struct HogBadge: View {
    let hog: Hedgehog
    var size: CGFloat = 44

    var body: some View {
        Group {
            if let data = hog.picture, let img = UIImage(data: data) {
                Image(uiImage: img).resizable().scaledToFill()
            } else {
                HogDrawing().padding(size * 0.1).background(Palette.cream)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().stroke(Palette.acorn.opacity(0.35), lineWidth: 1))
    }
}

/// 写真を選んで、まん中を正方形に切りとって保存する。
struct PortraitPicker: View {
    @Binding var data: Data?
    @State private var item: PhotosPickerItem?

    var body: some View {
        HStack(spacing: 16) {
            Group {
                if let data, let img = UIImage(data: data) {
                    Image(uiImage: img).resizable().scaledToFill()
                } else {
                    HogDrawing().padding(10).background(Palette.cream)
                }
            }
            .frame(width: 72, height: 72)
            .clipShape(Circle())

            VStack(alignment: .leading, spacing: 8) {
                PhotosPicker(selection: $item, matching: .images) {
                    Label(data == nil ? "写真をえらぶ" : "写真を変える", systemImage: "photo")
                }
                if data != nil {
                    Button("写真を外す", role: .destructive) { data = nil }
                        .font(.footnote)
                }
            }
        }
        .onChange(of: item) { _, picked in
            guard let picked else { return }
            Task {
                if let raw = try? await picked.loadTransferable(type: Data.self), let img = UIImage(data: raw) {
                    data = Self.square(img, side: 640)
                }
                item = nil
            }
        }
    }

    static func square(_ img: UIImage, side: CGFloat) -> Data? {
        let w = img.size.width, h = img.size.height
        let edge = min(w, h)
        let scale = side / edge
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1
        let out = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: fmt).image { _ in
            img.draw(in: CGRect(x: -(w - edge) / 2 * scale, y: -(h - edge) / 2 * scale, width: w * scale, height: h * scale))
        }
        return out.jpegData(compressionQuality: 0.82)
    }
}
