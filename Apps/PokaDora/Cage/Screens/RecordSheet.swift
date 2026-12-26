import PhotosUI
import StoreKit
import SwiftUI

/// 1日1件・1画面の記録。「保存」を押すまでは手元の下書き。
struct RecordSheet: View {
    var dragon: Dragon
    @State var stamp: Int
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.requestReview) private var requestReview
    @AppStorage("asked") private var asked = 0
    @State private var draft = Draft()
    @State private var pick: PhotosPickerItem?
    @State private var broken = false
    @FocusState private var typing: Bool

    struct Draft {
        var hot = 40.0, cool = 25.0, hasHot = false, hasCool = false
        var greens = 0, bugs = 0, calcium = false, poop = false
        var weight = "", mood: Mood?, signs: Set<Sign> = [], words = "", photo: Data?

        init(_ d: Day? = nil, last: Day? = nil) {
            (hot, cool) = (d?.hot ?? last?.hot ?? 40, d?.cool ?? last?.cool ?? 25)
            guard let d else { return }
            (hasHot, hasCool, greens, bugs, calcium, poop) = (d.hot != nil, d.cool != nil, d.greens, d.bugs, d.calcium, d.poop)
            (weight, mood, signs, words, photo) = (d.weight.map(\.short) ?? "", d.mood, Set(d.marks), d.words, d.photo)
        }
        var grams: Double? { Double(weight.replacingOccurrences(of: ",", with: ".")).flatMap { $0 > 0 && $0 < 2000 ? $0 : nil } }
        var empty: Bool { !hasHot && !hasCool && greens + bugs == 0 && !calcium && !poop && grams == nil && mood == nil && signs.isEmpty && words.isEmpty && photo == nil }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    DatePicker("日付", selection: Binding(get: { Stamp.date(stamp) }, set: { stamp = Stamp.of($0); load() }), in: ...Date(), displayedComponents: .date)
                        .environment(\.locale, Calendar.jp.locale!).font(.headline).padding(.horizontal, 6)
                    Slab(tag: "温度") {
                        thermo("バスキング（岩の表面）", $draft.hot, $draft.hasHot, Heat.basking(draft.hot), "hot")
                        Divider()
                        thermo("すずしい側", $draft.cool, $draft.hasCool, Heat.shade(draft.cool), "cool")
                    }
                    Slab(tag: "ごはん") {
                        portion("野菜", "leaf.fill", Desert.leaf, $draft.greens, "greens")
                        portion("虫", "ant.fill", Desert.bug, $draft.bugs, "bugs")
                        Text("食べた量を、1（ひとくち）〜4（たっぷり）で。").font(.caption).foregroundStyle(Desert.faint)
                        HStack {
                            Pill(text: "カルシウム", on: draft.calcium) { draft.calcium.toggle() }
                            Pill(text: "フンが出た", on: draft.poop) { draft.poop.toggle() }
                        }
                    }
                    Slab(tag: "気分") {
                        HStack(spacing: 8) {
                            ForEach(Mood.allCases) { m in
                                Button { draft.mood = draft.mood == m ? nil : m } label: {
                                    VStack(spacing: 4) {
                                        DragonArt(morph: dragon.morph, mood: m).frame(height: 58)
                                        Text(m.name).font(.caption.weight(.bold)).lineLimit(1).minimumScaleFactor(0.7)
                                    }
                                    .frame(maxWidth: .infinity).padding(.vertical, 8).background(draft.mood == m ? Desert.dune : Desert.sand, in: RoundedRectangle(cornerRadius: 18))
                                    .overlay { if draft.mood == m { RoundedRectangle(cornerRadius: 18).stroke(Desert.clay, lineWidth: 3) } }
                                }
                                .buttonStyle(.plain).accessibilityIdentifier("mood-\(m.rawValue)").accessibilityAddTraits(draft.mood == m ? .isSelected : [])
                            }
                        }
                    }
                    Slab(tag: "からだ") {
                        HStack {
                            Text("体重").font(.headline)
                            TextField("0", text: $draft.weight).keyboardType(.decimalPad).focused($typing).multilineTextAlignment(.trailing).font(.title2.weight(.heavy)).accessibilityIdentifier("weight")
                            Text("g")
                        }
                        Wrap { ForEach(Sign.allCases) { s in Pill(text: s.name, on: draft.signs.contains(s), color: s.urgent ? Desert.alarm : Desert.clay) { if draft.signs.remove(s) == nil { draft.signs.insert(s) } } } }
                    }
                    Slab(tag: "日記") {
                        TextField("きょうのひとこと", text: $draft.words, axis: .vertical).lineLimit(2...6).focused($typing).accessibilityIdentifier("words")
                        if let p = draft.photo, let ui = UIImage(data: p) {
                            Color.clear.frame(height: 210).overlay { Image(uiImage: ui).resizable().scaledToFill() }.clipShape(RoundedRectangle(cornerRadius: 20))
                            Button("写真をはずす") { draft.photo = nil; pick = nil }.font(.subheadline.weight(.bold))
                        } else {
                            PhotosPicker(selection: $pick, matching: .images) { Label("写真をえらぶ", systemImage: "photo.badge.plus").font(.headline).frame(maxWidth: .infinity, minHeight: 50).background(Desert.sand, in: Capsule()) }
                        }
                    }
                }
                .padding(16)
            }
            .scrollDismissesKeyboard(.interactively).background(Desert.sand.opacity(0.6))
            .navigationTitle("\(dragon.name)の1日").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("保存") { save() }.bold().disabled(draft.empty && dragon.day(stamp) == nil).accessibilityIdentifier("save") }
                ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("入力おわり") { typing = false } }
            }
            .alert("写真を読みこめませんでした", isPresented: $broken) { Button("OK") {} }
        }
        .interactiveDismissDisabled(!draft.empty)
        .onAppear(perform: load)
        .onChange(of: pick) { _, item in
            guard let item else { return }
            Task { if let d = try? await item.loadTransferable(type: Data.self), let small = Shrink.jpeg(d) { draft.photo = small } else { broken = true } }
        }
    }

    private func load() { draft = Draft(dragon.day(stamp), last: dragon.sorted.first { $0.hot != nil }); pick = nil }

    private func save() {
        let old = dragon.day(stamp)
        if draft.empty { if let old { context.delete(old) } } else {
            let d = old ?? { let n = Day(stamp: stamp); context.insert(n); n.dragon = dragon; return n }()
            (d.hot, d.cool, d.greens, d.bugs, d.calcium, d.poop) = (draft.hasHot ? draft.hot : nil, draft.hasCool ? draft.cool : nil, draft.greens, draft.bugs, draft.calcium, draft.poop)
            (d.weight, d.moodRaw, d.signs, d.words, d.photo) = (draft.grams, draft.mood?.rawValue, draft.signs.map(\.rawValue).sorted(), draft.words, draft.photo)
        }
        try? context.save()
        dismiss()
        // うれしい日にだけ、5件・30件の節目で評価をお願いする
        let n = dragon.days.count
        if draft.signs.allSatisfy({ !$0.urgent }), draft.mood != .black, (n >= 5 && asked == 0) || (n >= 30 && asked == 1) { asked += 1; requestReview() }
    }

    private func thermo(_ title: String, _ value: Binding<Double>, _ on: Binding<Bool>, _ heat: Heat, _ id: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle(title, isOn: on).font(.headline).tint(Desert.clay).accessibilityIdentifier("\(id)-on")
            if on.wrappedValue {
                HStack(spacing: 14) {
                    step("minus", "\(id)-down") { value.wrappedValue = max(5, value.wrappedValue - 0.5) }
                    VStack(spacing: 0) {
                        Text("\(value.wrappedValue.short)℃").font(.system(size: 34, weight: .black)).monospacedDigit().contentTransition(.numericText()).accessibilityIdentifier("\(id)-value")
                        Text(heat.word).font(.subheadline.weight(.heavy)).foregroundStyle(heat.color).accessibilityIdentifier("\(id)-word")
                    }
                    .frame(maxWidth: .infinity)
                    step("plus", "\(id)-up") { value.wrappedValue = min(70, value.wrappedValue + 0.5) }
                }
            }
        }
    }

    private func step(_ icon: String, _ id: String, _ act: @escaping () -> Void) -> some View {
        Button(action: act) { Image(systemName: icon).font(.title2.weight(.heavy)).frame(width: 56, height: 56).background(Desert.sand, in: Circle()) }
            .buttonStyle(.plain).buttonRepeatBehavior(.enabled).foregroundStyle(Desert.clay).accessibilityLabel(icon == "plus" ? "上げる" : "下げる").accessibilityIdentifier(id)
    }

    private func portion(_ name: String, _ icon: String, _ color: Color, _ n: Binding<Int>, _ id: String) -> some View {
        HStack(spacing: 6) {
            Text(name).font(.headline).frame(width: 48, alignment: .leading)
            ForEach(1...4, id: \.self) { i in
                Button { n.wrappedValue = n.wrappedValue == i ? 0 : i } label: { Image(systemName: icon).font(.title2).foregroundStyle(i <= n.wrappedValue ? color : color.opacity(0.2)).frame(maxWidth: .infinity, minHeight: 48).background(Desert.sand, in: RoundedRectangle(cornerRadius: 14)) }
                    .buttonStyle(.plain).accessibilityLabel("\(name) \(i)").accessibilityIdentifier("\(id)-\(i)")
            }
        }
    }
}

enum Shrink {
    /// 長い辺を 1600px までにして保存する。
    static func jpeg(_ data: Data) -> Data? {
        guard let ui = UIImage(data: data) else { return nil }
        let k = min(1, 1600 / max(ui.size.width, ui.size.height)), size = CGSize(width: ui.size.width * k, height: ui.size.height * k)
        let f = UIGraphicsImageRendererFormat()
        f.scale = 1
        return UIGraphicsImageRenderer(size: size, format: f).jpegData(withCompressionQuality: 0.82) { _ in ui.draw(in: CGRect(origin: .zero, size: size)) }
    }
}
