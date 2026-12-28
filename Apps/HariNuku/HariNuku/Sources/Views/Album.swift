import PhotosUI
import SwiftData
import SwiftUI
import UIKit

/// 記録につけた写真を長い辺 1600px まで縮めて JPEG にする。
enum NightPhoto {
    static func shrink(_ raw: Data, longest: CGFloat = 1600) -> Data? {
        guard let img = UIImage(data: raw), img.size.width > 0, img.size.height > 0 else { return nil }
        let k = min(1, longest / max(img.size.width, img.size.height))
        let size = CGSize(width: (img.size.width * k).rounded(), height: (img.size.height * k).rounded())
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1
        fmt.opaque = true
        return UIGraphicsImageRenderer(size: size, format: fmt)
            .image { _ in img.draw(in: CGRect(origin: .zero, size: size)) }
            .jpegData(compressionQuality: 0.82)
    }
}

/// 「ゆうべの様子」に写真を1枚つける欄。
struct NightPhotoField: View {
    @Binding var data: Data?
    @State private var item: PhotosPickerItem?

    var body: some View {
        Section("ゆうべの1枚") {
            if let data, let img = UIImage(data: data) {
                Image(uiImage: img)
                    .resizable().scaledToFill()
                    .frame(maxWidth: .infinity).frame(height: 180)
                    .clipShape(.rect(cornerRadius: 12))
            }
            PhotosPicker(selection: $item, matching: .images) {
                Label(data == nil ? "写真をつける" : "写真を変える", systemImage: "camera")
            }
            .accessibilityIdentifier("night-photo")
            if data != nil {
                Button("写真を外す", role: .destructive) { data = nil }
            }
        }
        .onChange(of: item) { _, picked in
            guard let picked else { return }
            Task {
                if let raw = try? await picked.loadTransferable(type: Data.self) { data = NightPhoto.shrink(raw) }
                item = nil
            }
        }
    }
}

/// 「きょう」に出す、最近の写真の帯。
struct AlbumPanel: View {
    let hog: Hedgehog
    let addPhoto: () -> Void
    @State private var openAll = Sample.opensAlbum

    var body: some View {
        let shots = hog.photoNights
        Panel(title: "\(hog.name)のアルバム", symbol: "photo.on.rectangle.angled") {
            if shots.isEmpty {
                Text("「ゆうべの様子」に写真をつけると、ここに並びます。")
                    .font(.footnote).foregroundStyle(.secondary)
                Button(action: addPhoto) {
                    Label("ゆうべの1枚をつける", systemImage: "camera").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(shots.prefix(8)) { n in
                            Button { openAll = true } label: { PhotoTile(night: n).frame(width: 104, height: 104) }
                                .buttonStyle(.plain)
                        }
                    }
                }
                Button("すべて見る（\(shots.count)枚）") { openAll = true }.font(.footnote)
                    .accessibilityIdentifier("open-album")
            }
        }
        .sheet(isPresented: $openAll) { AlbumSheet(hog: hog) }
    }
}

struct PhotoTile: View {
    let night: NightNote

    var body: some View {
        Color.clear
            .overlay {
                if let d = night.photo, let img = UIImage(data: d) { Image(uiImage: img).resizable().scaledToFill() }
            }
            .overlay(alignment: .bottomLeading) {
                Text(night.night.formatted(.dateTime.month(.defaultDigits).day()))
                    .font(.caption2.bold()).foregroundStyle(.white)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(.black.opacity(0.45), in: Capsule())
                    .padding(5)
            }
            .clipShape(.rect(cornerRadius: 12))
            .contentShape(.rect)
            .accessibilityLabel("\(Fmt.day(night.night))の写真")
    }
}

struct AlbumSheet: View {
    let hog: Hedgehog
    @Environment(\.dismiss) private var dismiss
    @State private var sampleCard = Sample.opensCard

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 6)], spacing: 6) {
                    ForEach(hog.photoNights) { n in
                        NavigationLink { NightPostcard(hog: hog, night: n) } label: {
                            PhotoTile(night: n).aspectRatio(1, contentMode: .fit)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(12)
            }
            .background(Palette.cream.ignoresSafeArea())
            .navigationTitle("\(hog.name)のアルバム")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(isPresented: $sampleCard) {
                if let n = hog.photoNights.first { NightPostcard(hog: hog, night: n) }
            }
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("閉じる") { dismiss() } } }
        }
    }
}

/// 写真を1枚の絵はがきにして送れる画面。
struct NightPostcard: View {
    let hog: Hedgehog
    let night: NightNote
    @State private var made: Image?

    private var caption: String {
        let ate = night.servedGrams > 0 ? "ごはん \(Fmt.g(night.fact.ate))" : nil
        return [ate, "回し車 \(night.wheel.label)"].compactMap { $0 }.joined(separator: "・")
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                card.frame(width: 320).shadow(color: .black.opacity(0.12), radius: 12, y: 6)
                if !night.memo.isEmpty {
                    Text(night.memo).font(.subheadline).foregroundStyle(Palette.ink).frame(maxWidth: 320, alignment: .leading)
                }
                if let made {
                    ShareLink(
                        item: made,
                        message: Text("\(hog.name)のゆうべの1枚 #はりぬく #ハリネズミ https://ryomasolid.github.io/apps/harinuku/"),
                        preview: SharePreview("\(hog.name)の絵はがき", image: made)
                    ) {
                        Label("絵はがきを送る", systemImage: "square.and.arrow.up").frame(width: 280)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding(.vertical, 24)
            .frame(maxWidth: .infinity)
        }
        .background(Palette.cream.ignoresSafeArea())
        .navigationTitle(Fmt.day(night.night))
        .navigationBarTitleDisplayMode(.inline)
        .task {
            let r = ImageRenderer(content: card.frame(width: 360).environment(\.colorScheme, .light))
            r.scale = 3
            r.isOpaque = true
            made = r.uiImage.map(Image.init(uiImage:))
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 10) {
            Color.clear.aspectRatio(1, contentMode: .fit)
                .overlay {
                    if let d = night.photo, let img = UIImage(data: d) { Image(uiImage: img).resizable().scaledToFill() }
                }
                .clipped()
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 3) {
                    Text([hog.name, hog.ageText].compactMap { $0 }.joined(separator: "・")).font(.headline)
                    Text("\(Fmt.day(night.night))　\(caption)").font(.caption)
                }
                Spacer()
                HogDrawing().frame(width: 34, height: 34)
            }
            .foregroundStyle(Color(light: 0x40342B, dark: 0x40342B))
        }
        .padding(14)
        .background(Color(light: 0xFFFDF8, dark: 0xFFFDF8))
    }
}
