import PhotosUI
import SwiftUI

/// 写真を1枚えらんで、小さめの JPEG にしてわたす。
struct PhotoPick: View {
    let title: String
    @Binding var data: Data?
    @State private var item: PhotosPickerItem?
    @State private var cutting: CutJob?
    /// 丸いアイコンにする写真なら true（正方形で丸の目安を出す）。
    var round = false

    var body: some View {
        HStack {
            PhotosPicker(selection: $item, matching: .images) {
                Label(data == nil ? title : "写真を変える", systemImage: "photo.on.rectangle")
            }
            if let data {
                Spacer()
                Button {
                    if let image = UIImage(data: data) { cutting = CutJob(image: image) }
                } label: { Image(systemName: "crop") }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("写真を切りぬく")
                Button("外す", role: .destructive) { self.data = nil }
                    .buttonStyle(.borderless)
            }
        }
        .onChange(of: item) { _, picked in
            guard let picked else { return }
            Task {
                if let raw = try? await picked.loadTransferable(type: Data.self), let image = UIImage(data: raw) {
                    cutting = CutJob(image: image)
                }
                item = nil
            }
        }
        .fullScreenCover(item: $cutting) { job in
            PhotoCutter(job.image, shape: round ? .square : .keep, circle: round) { cut in
                data = Self.shrink(cut)
                cutting = nil
            } back: {
                cutting = nil
            }
        }
    }

    static func shrink(_ raw: Data, longest: CGFloat = 1400) -> Data? {
        guard let image = UIImage(data: raw) else { return nil }
        return shrink(image, longest: longest)
    }

    static func shrink(_ image: UIImage, longest: CGFloat = 1400) -> Data? {
        let scale = min(1, longest / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format)
            .image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
            .jpegData(compressionQuality: 0.8)
    }
}
