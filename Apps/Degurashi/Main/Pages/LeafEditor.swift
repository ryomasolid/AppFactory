import PhotosUI
import SwiftUI

/// 1日ぶんの書きこみ欄。「きょう」でも、日記帳から開いた昔の日でも同じもの。
struct LeafEditor: View {
    var key: String
    @EnvironmentObject private var binder: Binder
    @State private var words = ""
    @State private var picked: PhotosPickerItem?
    @State private var busy = false
    @State private var target: Degu?
    @State private var moreFood = false
    @FocusState private var writing: Bool

    private var leaf: Leaf { binder.leaf(key) }

    var body: some View {
        VStack(spacing: 14) {
            VStack(spacing: 0) {
                LeafPicture(photo: leaf.photo, degus: binder.degus, checks: leaf.checks).frame(height: 190)
                TextField("きょうのひとこと", text: $words, axis: .vertical).font(.system(.title3, design: .serif)).padding(16).focused($writing).accessibilityIdentifier("words")
                HStack {
                    PhotosPicker(selection: $picked, matching: .images) { Label(leaf.photo == nil ? "写真をはる" : "はりかえる", systemImage: "photo") }
                    if busy { ProgressView() }
                    Spacer()
                    if leaf.photo != nil { Button("はがす") { picked = nil; binder.write(key) { $0.photo = nil } } }
                    if writing { Button("書けた") { writing = false }.bold().accessibilityIdentifier("words-done") }
                }
                .font(.subheadline).frame(minHeight: 44).padding(.horizontal, 16).padding(.bottom, 6)
            }
            .background(.white).clipShape(RoundedRectangle(cornerRadius: 14)).overlay { RoundedRectangle(cornerRadius: 14).stroke(Wood.line) }

            Block(title: "みんなのチェック", icon: "checklist") {
                ForEach(binder.degus) { d in row(d) }
            }
            Block(title: "おやつ", icon: "leaf.fill") {
                let used = leaf.treats.filter { Food.find($0)?.light != .little }
                FlowRow(spacing: 8) {
                    ForEach(Food.all.filter { $0.light == .little }.prefix(8).map(\.name) + used, id: \.self) { chip($0) }
                    Button("ほかの食べもの…") { moreFood = true }.font(.subheadline).frame(minHeight: 40)
                }
            }
            Block(title: "へったお水（ケージ全体）", icon: "drop.fill") {
                HStack {
                    Button { water(-5) } label: { Image(systemName: "minus").frame(width: 52, height: 44) }.accessibilityLabel("水をへらす")
                    Text(leaf.waterML.map { "\($0) mL" } ?? "未記入").font(.title2.bold().monospacedDigit()).frame(maxWidth: .infinity).accessibilityIdentifier("water")
                    Button { water(5) } label: { Image(systemName: "plus").frame(width: 52, height: 44) }.accessibilityLabel("水をふやす").accessibilityIdentifier("water-up")
                }
                .buttonStyle(.bordered)
                if leaf.waterML != nil { Button("未記入にもどす") { binder.write(key) { $0.waterML = nil } }.font(.caption).frame(minHeight: 32) }
            }
        }
        .onAppear { words = leaf.words }
        .onChange(of: words) { _, w in if w != leaf.words { binder.write(key) { $0.words = w } } }
        .onChange(of: picked) { _, item in
            guard let item else { return }
            busy = true
            Task {
                defer { busy = false }
                guard let raw = try? await item.loadTransferable(type: Data.self), let ui = UIImage(data: raw) else { return }
                let k = min(1, 1500 / max(ui.size.width, ui.size.height))
                guard let small = await ui.byPreparingThumbnail(ofSize: CGSize(width: ui.size.width * k, height: ui.size.height * k))?.jpegData(compressionQuality: 0.8),
                      let name = binder.keep(photo: small) else { return }
                binder.write(key) { $0.photo = name }
            }
        }
        .sheet(item: $target) { CheckSheet(degu: $0, key: key) }
        .sheet(isPresented: $moreFood) {
            NavigationStack {
                List(Food.all) { f in
                    Button { toggle(f.name) } label: {
                        HStack { FoodDot(light: f.light); Text(f.name); Spacer(); if leaf.treats.contains(f.name) { Image(systemName: "checkmark") } }
                    }
                    .foregroundStyle(Wood.ink)
                }
                .navigationTitle("あげた食べもの").navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("閉じる") { moreFood = false } }
            }
        }
    }

    private func row(_ d: Degu) -> some View {
        let c = leaf.checks[d.id]
        return Button { writing = false; target = d } label: {
            HStack(spacing: 12) {
                DeguArt(coat: d.coat, tooth: c?.tooth).frame(width: 46, height: 52)
                VStack(alignment: .leading, spacing: 2) {
                    Text(d.name).font(.headline)
                    Text(c == nil ? "タップして記録" : [c?.mood?.name, c?.grams.map { "\($0)g" }].compactMap { $0 }.joined(separator: "・")).font(.subheadline).foregroundStyle(Wood.soft)
                }
                Spacer()
                TeethMark(tooth: c?.tooth).frame(height: 26)
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(Wood.soft)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityIdentifier("check-\(d.name)")
    }

    private func chip(_ name: String) -> some View {
        let on = leaf.treats.contains(name)
        return Button { toggle(name) } label: {
            Text(name).font(.subheadline.weight(on ? .bold : .regular)).padding(.horizontal, 13).frame(minHeight: 40)
                .foregroundStyle(on ? .white : Wood.ink)
                .background(on ? (Food.find(name)?.light == .never ? Wood.stop : Wood.moss) : Wood.paper, in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain).accessibilityIdentifier("treat-\(name)").accessibilityAddTraits(on ? .isSelected : [])
    }

    private func toggle(_ name: String) {
        binder.write(key) { l in if l.treats.contains(name) { l.treats.removeAll { $0 == name } } else { l.treats.append(name) } }
    }

    /// はじめて押したときは、前に書いた日と同じ量からはじめる。
    private func water(_ step: Int) {
        let last = binder.sorted.first { $0.key < key && $0.waterML != nil }?.waterML
        binder.write(key) { l in l.waterML = l.waterML.map { min(2000, max(0, $0 + step)) } ?? last ?? 50 }
    }
}

/// 1匹ぶんのチェック：歯の色・体重・ようす。
struct CheckSheet: View {
    var degu: Degu
    var key: String
    @EnvironmentObject private var binder: Binder
    @Environment(\.dismiss) private var dismiss
    @State private var check = Check()
    @State private var grams = ""
    @FocusState private var focus: Bool

    static func read(_ s: String) -> Int? {
        let half = s.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? s
        guard let v = Double(half.trimmingCharacters(in: .whitespaces)), (5...800).contains(v) else { return nil }
        return Int(v.rounded())
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    DeguArt(coat: degu.coat, tooth: check.tooth).frame(height: 190)
                    Text("前歯の色はどれに近い？").font(.system(.headline, design: .serif))
                    HStack(spacing: 6) {
                        ForEach(Tooth.allCases) { t in
                            Button { check.tooth = check.tooth == t ? nil : t } label: {
                                VStack(spacing: 6) { TeethMark(tooth: t).frame(height: 38); Text(t.name).font(.system(size: 11, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7) }
                                    .frame(maxWidth: .infinity, minHeight: 78).background(check.tooth == t ? Wood.grass : .white, in: RoundedRectangle(cornerRadius: 12))
                            }
                            .buttonStyle(.plain).accessibilityIdentifier("tooth-\(t.rawValue)").accessibilityAddTraits(check.tooth == t ? .isSelected : [])
                        }
                    }
                    Text(Hints.isYoung(degu, on: key) ? "6か月までは、歯の色がまだうすいのがふつうです。" : "おとなのデグーは、オレンジ色がふつうです。明るい所で、毎回おなじ明かりで見ましょう。").font(.caption).foregroundStyle(Wood.soft)
                    HStack {
                        Text("体重").font(.system(.headline, design: .serif))
                        TextField("例 230", text: $grams).keyboardType(.numberPad).multilineTextAlignment(.trailing).font(.title2.bold()).focused($focus).accessibilityIdentifier("grams")
                        Text("g")
                    }
                    .padding(14).background(.white, in: RoundedRectangle(cornerRadius: 12))
                    if !grams.isEmpty, Self.read(grams) == nil { Text("5〜800 の数字で入れてください").font(.caption).foregroundStyle(Wood.stop) }
                    HStack(spacing: 8) {
                        ForEach(Mood.allCases) { m in
                            Button { check.mood = check.mood == m ? nil : m } label: {
                                VStack(spacing: 5) { Image(systemName: m.icon).font(.title2); Text(m.name).font(.caption.bold()) }
                                    .frame(maxWidth: .infinity, minHeight: 66).background(check.mood == m ? Wood.grass : .white, in: RoundedRectangle(cornerRadius: 12))
                            }
                            .buttonStyle(.plain).accessibilityIdentifier("mood-\(m.rawValue)").accessibilityAddTraits(check.mood == m ? .isSelected : [])
                        }
                    }
                }
                .padding(18)
            }
            .background(Wood.paper)
            .navigationTitle(degu.name).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("できた") {
                        check.grams = Self.read(grams)
                        binder.write(key) { $0.checks[degu.id] = check }
                        dismiss()
                    }
                    .bold().disabled(!grams.isEmpty && Self.read(grams) == nil).accessibilityIdentifier("check-save")
                }
                ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("入力おわり") { focus = false } }
            }
        }
        .tint(Wood.rust)
        .onAppear { check = binder.leaf(key).checks[degu.id] ?? Check(); grams = check.grams.map(String.init) ?? "" }
    }
}

/// 横にならべて、入らなければ折り返す。
struct FlowRow: Layout {
    var spacing: CGFloat

    private func places(_ width: CGFloat, _ subviews: Subviews) -> (points: [CGPoint], height: CGFloat) {
        var out: [CGPoint] = [], x: CGFloat = 0, y: CGFloat = 0, tall: CGFloat = 0
        for s in subviews {
            let z = s.sizeThatFits(.unspecified)
            if x > 0, x + z.width > width { x = 0; y += tall + spacing; tall = 0 }
            out.append(CGPoint(x: x, y: y))
            x += z.width + spacing
            tall = max(tall, z.height)
        }
        return (out, y + tall)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = proposal.width ?? 320
        return CGSize(width: w, height: places(w, subviews).height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (s, p) in zip(subviews, places(bounds.width, subviews).points) { s.place(at: CGPoint(x: bounds.minX + p.x, y: bounds.minY + p.y), proposal: .unspecified) }
    }
}
