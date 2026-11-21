import PhotosUI
import SwiftUI

/// 写真を1枚えらぶ行。保存するときは長い辺 1400px の JPEG にちぢめる。
struct PhotoField: View {
    let prompt: String
    @Binding var data: Data?
    @State private var choice: PhotosPickerItem?
    @State private var clip: ClipRequest?
    /// 顔写真など、丸く出す写真なら true。
    var round = false

    var body: some View {
        HStack(spacing: 12) {
            if let data, let image = UIImage(data: data) {
                Image(uiImage: image).resizable().scaledToFill()
                    .frame(width: 44, height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            PhotosPicker(selection: $choice, matching: .images) {
                Text(data == nil ? prompt : "写真をえらびなおす")
            }
            Spacer()
            if let data {
                Button {
                    if let image = UIImage(data: data) { clip = ClipRequest(image: image) }
                } label: { Image(systemName: "crop") }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("写真を切りぬく")
                Button(role: .destructive) { self.data = nil } label: { Image(systemName: "trash") }
                    .buttonStyle(.borderless)
            }
        }
        .onChange(of: choice) { _, item in
            guard let item else { return }
            Task {
                if let raw = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: raw) {
                    clip = ClipRequest(image: image)
                }
                choice = nil
            }
        }
        .fullScreenCover(item: $clip) { request in
            PhotoClip(request.image, shape: round ? .square : .original, circle: round) { cut in
                data = Self.compress(cut)
                clip = nil
            } back: {
                clip = nil
            }
        }
    }

    static func compress(_ raw: Data, edge: CGFloat = 1400) -> Data? {
        guard let source = UIImage(data: raw) else { return nil }
        return compress(source, edge: edge)
    }

    static func compress(_ source: UIImage, edge: CGFloat = 1400) -> Data? {
        let ratio = min(1, edge / max(source.size.width, source.size.height))
        let target = CGSize(width: (source.size.width * ratio).rounded(), height: (source.size.height * ratio).rounded())
        let fmt = UIGraphicsImageRendererFormat.default()
        fmt.scale = 1
        let jpeg = UIGraphicsImageRenderer(size: target, format: fmt).jpegData(withCompressionQuality: 0.8) { _ in
            source.draw(in: CGRect(origin: .zero, size: target))
        }
        return jpeg
    }
}
