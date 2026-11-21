import PhotosUI
import SwiftUI

/// 写真を1枚えらぶ。保存は長い辺 1200px の JPEG。
struct PhotoRow: View {
    @Binding var data: Data?
    @State private var pick: PhotosPickerItem?
    @State private var editing: FrameEdit?

    var body: some View {
        HStack(spacing: 12) {
            if let data, let ui = UIImage(data: data) {
                Image(uiImage: ui).resizable().scaledToFill()
                    .frame(width: 48, height: 48)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            PhotosPicker(selection: $pick, matching: .images) {
                Label(data == nil ? "写真を入れる" : "写真を替える", systemImage: "camera")
            }
            Spacer()
            if let data {
                Button {
                    if let ui = UIImage(data: data) { editing = FrameEdit(image: ui) }
                } label: { Image(systemName: "crop") }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("写真を切りぬく")
                Button("外す", role: .destructive) { self.data = nil }.buttonStyle(.borderless)
            }
        }
        .onChange(of: pick) { _, item in
            guard let item else { return }
            Task {
                if let raw = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: raw) {
                    editing = FrameEdit(image: img)
                }
                pick = nil
            }
        }
        .fullScreenCover(item: $editing) { edit in
            PhotoFrameEditor(edit.image) { cut in
                data = Self.jpeg(cut)
                editing = nil
            } back: {
                editing = nil
            }
        }
    }

    static func jpeg(_ img: UIImage, longSide: CGFloat = 1200) -> Data? {
        let k = min(1, longSide / max(img.size.width, img.size.height))
        let size = CGSize(width: floor(img.size.width * k), height: floor(img.size.height * k))
        let f = UIGraphicsImageRendererFormat()
        f.scale = 1
        return UIGraphicsImageRenderer(size: size, format: f).jpegData(withCompressionQuality: 0.82) { _ in
            img.draw(in: CGRect(origin: .zero, size: size))
        }
    }
}
