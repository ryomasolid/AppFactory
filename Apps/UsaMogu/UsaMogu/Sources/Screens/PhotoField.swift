import PhotosUI
import SwiftUI

/// 写真を1枚えらぶ行。保存するときは長い辺 1400px の JPEG にちぢめる。
struct PhotoField: View {
    let prompt: String
    @Binding var data: Data?
    @State private var choice: PhotosPickerItem?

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
            if data != nil {
                Button(role: .destructive) { data = nil } label: { Image(systemName: "trash") }
                    .buttonStyle(.borderless)
            }
        }
        .onChange(of: choice) { _, item in
            guard let item else { return }
            Task {
                if let raw = try? await item.loadTransferable(type: Data.self) { data = Self.compress(raw) }
                choice = nil
            }
        }
    }

    static func compress(_ raw: Data, edge: CGFloat = 1400) -> Data? {
        guard let source = UIImage(data: raw) else { return nil }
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
