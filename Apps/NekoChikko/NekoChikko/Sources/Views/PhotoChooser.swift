import PhotosUI
import SwiftUI

/// 顔写真を1枚。保存は長い辺 1000px の JPEG。
struct PhotoChooser: View {
    @Binding var jpeg: Data?
    @State private var picked: PhotosPickerItem?
    @State private var cropJob: FaceCropJob?

    var body: some View {
        HStack(spacing: 12) {
            if let jpeg, let ui = UIImage(data: jpeg) {
                Image(uiImage: ui).resizable().scaledToFill().frame(width: 46, height: 46).clipShape(Circle())
            }
            PhotosPicker(selection: $picked, matching: .images) {
                Text(jpeg == nil ? "顔写真をえらぶ" : "写真を変える")
            }
            Spacer()
            if let jpeg {
                Button {
                    if let ui = UIImage(data: jpeg) { cropJob = FaceCropJob(image: ui) }
                } label: { Image(systemName: "crop") }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("顔写真を切りぬく")
                Button(role: .destructive) { self.jpeg = nil } label: { Image(systemName: "xmark.circle") }
                    .buttonStyle(.borderless)
            }
        }
        .onChange(of: picked) { _, item in
            guard let item else { return }
            Task {
                if let raw = try? await item.loadTransferable(type: Data.self), let ui = UIImage(data: raw) {
                    cropJob = FaceCropJob(image: ui)
                }
                picked = nil
            }
        }
        .fullScreenCover(item: $cropJob) { job in
            FaceCropper(job.image, circle: true) { face in
                jpeg = Self.shrink(face)
                cropJob = nil
            } back: {
                cropJob = nil
            }
        }
    }

    static func shrink(_ image: UIImage, max edge: CGFloat = 1000) -> Data? {
        let r = min(1, edge / max(image.size.width, image.size.height))
        let target = CGSize(width: (image.size.width * r).rounded(.down), height: (image.size.height * r).rounded(.down))
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1
        return UIGraphicsImageRenderer(size: target, format: fmt).jpegData(withCompressionQuality: 0.8) { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }
}
