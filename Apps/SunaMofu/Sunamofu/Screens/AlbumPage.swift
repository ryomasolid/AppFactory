import PhotosUI
import StoreKit
import SwiftUI

/// アルバム。2列のインスタント写真。
struct AlbumPage: View {
    var chin: Chin
    @Environment(Keeper.self) private var keeper
    @Environment(\.requestReview) private var requestReview
    @AppStorage("review.asked") private var asked = 0
    @State private var sheet: Moment?

    private var list: [Moment] { keeper.book.moments.filter { $0.chin == chin.id }.sorted { $0.at > $1.at } }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if let d = chin.birthday { birthdayLine(d) }
                Button { sheet = Moment(chin: chin.id, at: Date()) } label: { Label("1枚のこす", systemImage: "camera.fill") }.buttonStyle(SlateButton()).accessibilityIdentifier("moment-add")
                if list.isEmpty {
                    Text("写真・ひとこと・体重・気づいたことを、好きなときに残せます。").font(.subheadline).foregroundStyle(Dust.stone).padding(.top, 30)
                }
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                    ForEach(Array(list.enumerated()), id: \.element.id) { n, m in
                        Button { sheet = m } label: { Polaroid(moment: m, chin: chin).rotationEffect(.degrees(n % 4 == 0 ? -1.3 : n % 4 == 3 ? 1.3 : 0)) }.buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 12)
        }
        .sheet(item: $sheet, onDismiss: askReview) { MomentSheet(moment: $0, chin: chin) }
    }

    private func birthdayLine(_ d: Date) -> some View {
        let c = Calendar.current.dateComponents([.year, .month], from: d, to: Date())
        let today = Calendar.current.dateComponents([.month, .day], from: d) == Calendar.current.dateComponents([.month, .day], from: Date())
        return Text(today && (c.year ?? 0) > 0 ? "🎂 きょうで\(c.year!)歳！" : "\(chin.name)・\(c.year ?? 0)歳\(c.month ?? 0)か月").font(.headline)
    }

    private func askReview() {
        guard !Mihon.on, let step = [40, 12, 3].first(where: { keeper.book.moments.count >= $0 }), step > asked,
              !Reading.alerts(list, now: Date()).contains(where: \.isUrgent) else { return }
        asked = step
        Task { try? await Task.sleep(for: .seconds(1)); requestReview() }
    }
}

private struct Polaroid: View {
    var moment: Moment
    var chin: Chin
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            PhotoSquare(moment: moment, chin: chin)
            Text(moment.words.isEmpty ? " " : moment.words).font(.caption.bold()).lineLimit(1)
            HStack {
                Text(ja(moment.at, "yyyy.M.d"))
                Spacer()
                if let g = moment.grams { Text("\(g)g").bold() }
                if !moment.signs.isEmpty { Image(systemName: "eye.fill").foregroundStyle(Dust.amber).accessibilityLabel("気づきあり") }
            }
            .font(.caption2).foregroundStyle(Dust.stone)
        }
        .padding(9)
        .background(.white, in: RoundedRectangle(cornerRadius: 6))
        .shadow(color: .black.opacity(0.10), radius: 4, y: 2)
    }
}

struct PhotoSquare: View {
    var moment: Moment
    var chin: Chin
    @Environment(Keeper.self) private var keeper
    @State private var image: UIImage?

    var body: some View {
        Rectangle().fill(Dust.sand.opacity(0.45)).aspectRatio(1, contentMode: .fit)
            .overlay {
                if let image { Image(uiImage: image).resizable().scaledToFill() } else { ChinFace(fur: chin.fur).padding(20).rotationEffect(.degrees(Double(moment.words.count % 5 - 2) * 7)).offset(y: CGFloat(moment.words.count % 3) * 6) }
            }
            .clipped()
            .task(id: moment.photo) {
                guard let url = keeper.photoURL(moment.photo) else { image = nil; return }
                image = await UIImage(contentsOfFile: url.path)?.byPreparingThumbnail(ofSize: CGSize(width: 700, height: 700)) ?? UIImage(contentsOfFile: url.path)
            }
    }
}

struct MomentCard: View {
    var moment: Moment
    var chin: Chin
    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            PhotoSquare(moment: moment, chin: chin).frame(width: 92).clipShape(RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 4) {
                Text(ja(moment.at, "M月d日（E）")).font(.caption).foregroundStyle(Dust.stone)
                if !moment.words.isEmpty { Text(moment.words).font(.subheadline.bold()) }
                if let g = moment.grams { Text("\(g)g").font(.subheadline) }
            }
            Spacer(minLength: 0)
        }
    }
}

struct MomentSheet: View {
    @State var moment: Moment
    var chin: Chin
    @Environment(Keeper.self) private var keeper
    @Environment(\.dismiss) private var dismiss
    @State private var grams = ""
    @State private var picked: PhotosPickerItem?
    @State private var fresh: Data?
    @State private var busy = false
    @State private var asking = false
    @State private var card: UIImage?
    @FocusState private var focus: Bool

    private var exists: Bool { keeper.book.moments.contains { $0.id == moment.id } }
    private var number: Int? { Self.grams(from: grams) }
    private var wrong: Bool { !grams.isEmpty && number == nil }
    private var empty: Bool { moment.words.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && number == nil && moment.signs.isEmpty && fresh == nil && moment.photo == nil }

    static func grams(from s: String) -> Int? {
        let t = s.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? s
        return Double(t.trimmingCharacters(in: .whitespaces)).map { Int($0.rounded()) }.flatMap { (30...2000).contains($0) ? $0 : nil }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if let fresh, let ui = UIImage(data: fresh) { Image(uiImage: ui).resizable().scaledToFit().frame(maxHeight: 260).frame(maxWidth: .infinity) }
                    else if moment.photo != nil { PhotoSquare(moment: moment, chin: chin).frame(maxHeight: 260) }
                    PhotosPicker(selection: $picked, matching: .images) { Label(moment.photo == nil && fresh == nil ? "写真を入れる" : "写真を入れかえる", systemImage: "photo.badge.plus") }
                    if busy { ProgressView() }
                    if fresh != nil || moment.photo != nil { Button("写真を外す", role: .destructive) { fresh = nil; picked = nil; moment.photo = nil } }
                }
                Section { TextField("ひとこと", text: $moment.words, axis: .vertical).focused($focus).accessibilityIdentifier("moment-words") }
                Section {
                    HStack { TextField("体重", text: $grams).keyboardType(.numberPad).focused($focus).accessibilityIdentifier("moment-grams"); Text("g") }
                    if wrong { Text("30〜2000 の数字で入れてください").font(.caption).foregroundStyle(Dust.fire) }
                    DatePicker("とき", selection: $moment.at, in: ...Date())
                }
                Section("気づいたこと") {
                    ForEach(Sign.allCases) { s in
                        Button { if moment.signs.remove(s) == nil { moment.signs.insert(s) } } label: {
                            HStack { Text(s.label); Spacer(); Image(systemName: moment.signs.contains(s) ? "checkmark.circle.fill" : "circle").foregroundStyle(moment.signs.contains(s) ? Dust.amber : .secondary) }
                        }
                        .foregroundStyle(.primary).accessibilityIdentifier("sign-\(s.rawValue)").accessibilityAddTraits(moment.signs.contains(s) ? .isSelected : [])
                    }
                }
                if exists {
                    Section {
                        if let card { ShareLink(item: Image(uiImage: card), preview: SharePreview("\(chin.name)の1枚", image: Image(uiImage: card))) { Label("画像にしてシェア", systemImage: "square.and.arrow.up") } }
                        Button("この1枚を消す", role: .destructive) { asking = true }
                    }
                }
            }
            .navigationTitle(exists ? "1枚をなおす" : "1枚のこす").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        moment.grams = number
                        moment.words = moment.words.trimmingCharacters(in: .whitespacesAndNewlines)
                        keeper.put(moment, newPhoto: fresh)
                        dismiss()
                    }
                    .bold().disabled(empty || wrong || busy).accessibilityIdentifier("moment-save")
                }
                ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("完了") { focus = false } }
            }
            .confirmationDialog("写真とひとことを消します。元にもどせません。", isPresented: $asking, titleVisibility: .visible) {
                Button("消す", role: .destructive) { keeper.remove(moment: moment); dismiss() }
            }
        }
        .tint(Dust.slate)
        .onAppear { grams = moment.grams.map(String.init) ?? ""; if exists { makeCard() } }
        .onChange(of: picked) { _, item in
            guard let item else { return }
            busy = true
            Task {
                if let d = try? await item.loadTransferable(type: Data.self), let ui = UIImage(data: d) {
                    let k = min(1, 1600 / max(ui.size.width, ui.size.height))
                    fresh = await ui.byPreparingThumbnail(ofSize: CGSize(width: ui.size.width * k, height: ui.size.height * k))?.jpegData(compressionQuality: 0.82)
                }
                busy = false
            }
        }
    }

    @MainActor private func makeCard() {
        let photo = keeper.photoURL(moment.photo).flatMap { UIImage(contentsOfFile: $0.path) }
        let r = ImageRenderer(content: VStack(alignment: .leading, spacing: 10) {
            ZStack {
                Dust.sand.opacity(0.5)
                if let photo { Image(uiImage: photo).resizable().scaledToFill() } else { ChinFace(fur: chin.fur).padding(40) }
            }
            .frame(width: 328, height: 328).clipped()
            Text(moment.words.isEmpty ? chin.name : moment.words).font(.system(size: 20, weight: .bold)).lineLimit(1)
            HStack { Text([chin.name, moment.grams.map { "\($0)g" }, ja(moment.at, "yyyy.M.d")].compactMap { $0 }.joined(separator: "・")); Spacer(); Text("#すなもふ") }.font(.system(size: 12)).foregroundStyle(Dust.stone)
        }
        .foregroundStyle(Dust.slate).padding(16).padding(.bottom, 14).frame(width: 360).background(.white))
        r.scale = 3
        card = r.uiImage
    }
}
