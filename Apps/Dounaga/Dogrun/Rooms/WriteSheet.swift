import PhotosUI
import StoreKit
import SwiftData
import SwiftUI

/// 1日1まい。歩き方をえらぶだけで終わってよい。
struct WriteSheet: View {
    var pup: Pup
    var stamp: Int
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var ctx
    @Environment(\.requestReview) private var requestReview
    @AppStorage("praised") private var praised = false
    @State private var gait: Gait?
    @State private var signs: Set<Sign> = []
    @State private var walk = 0
    @State private var hops = 0
    @State private var kilos = ""
    @State private var words = ""
    @State private var photo: Data?
    @State private var picked: PhotosPickerItem?
    @State private var ready = false
    @State private var bad = false
    @FocusState private var typing: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Paper("歩き方") {
                        ForEach(Gait.allCases) { g in
                            Button { gait = gait == g ? nil : g } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: gait == g ? "checkmark.circle.fill" : "circle").font(.title2).foregroundStyle(Paint.gait(g))
                                    VStack(alignment: .leading, spacing: 2) { Text(g.label).font(.headline); Text(g.detail).font(.caption).foregroundStyle(Paint.latte) }
                                    Spacer(minLength: 0)
                                }
                                .padding(12).background(gait == g ? Paint.gait(g).opacity(0.18) : Paint.milk.opacity(0.6), in: RoundedRectangle(cornerRadius: 14)).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain).accessibilityIdentifier("gait\(g.rawValue)").accessibilityAddTraits(gait == g ? .isSelected : [])
                        }
                    }
                    Paper("気になるサイン") {
                        Wrap { ForEach(Sign.allCases) { s in Tag(text: s.label, on: signs.contains(s), tint: Paint.alert) { signs.formSymmetricDifference([s]) } } }
                    }
                    Paper("散歩", trailing: "\(walk)分") {
                        Wrap { ForEach([0, 10, 20, 30, 45, 60, 90], id: \.self) { m in Tag(text: m == 0 ? "なし" : "\(m)分", on: walk == m) { walk = m } } }
                    }
                    Paper("飛びおりた回数") {
                        Stepper(value: $hops, in: 0...50) { Text("\(hops)回").font(.title3.weight(.heavy)) }.accessibilityIdentifier("hops")
                        Text("ソファ・ベッド・階段など。見かけた分だけで十分です。").font(.caption).foregroundStyle(Paint.latte)
                    }
                    Paper("体重（はかった日だけ）") {
                        HStack { TextField("4.8", text: $kilos).keyboardType(.decimalPad).focused($typing).font(.title3.weight(.heavy)).accessibilityIdentifier("kilos"); Text("kg") }
                            .padding(12).background(Paint.milk, in: RoundedRectangle(cornerRadius: 12))
                    }
                    Paper("ひとこと") {
                        TextField("きょうのかわいかったこと", text: $words, axis: .vertical).lineLimit(2...6).focused($typing).accessibilityIdentifier("words")
                            .padding(12).background(Paint.milk, in: RoundedRectangle(cornerRadius: 12))
                        if let photo, let ui = UIImage(data: photo) {
                            Image(uiImage: ui).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 14))
                            Button("写真をやめる", role: .destructive) { self.photo = nil; picked = nil }
                        } else {
                            PhotosPicker(selection: $picked, matching: .images) { Label("写真をそえる", systemImage: "photo") }.font(.headline).frame(minHeight: 44)
                        }
                    }
                }
                .padding(16)
            }
            .scrollDismissesKeyboard(.interactively).background(Paint.milk)
            .navigationTitle(Say.day(stamp)).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("保存") { save() }.bold().accessibilityIdentifier("save") }
                ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("入力おわり") { typing = false } }
            }
            .alert("体重は 0〜60 の数字で入れてください", isPresented: $bad) { Button("OK") {} }
        }
        .foregroundStyle(Paint.cocoa).tint(Paint.collar).fontDesign(.rounded)
        .onAppear(perform: load)
        .onChange(of: picked) {
            guard let picked else { return }
            Task { if let d = try? await picked.loadTransferable(type: Data.self) { photo = Suitcase.shrink(d) } }
        }
    }

    private func load() {
        guard !ready else { return }
        ready = true
        guard let p = pup.page(stamp) else { return }
        (gait, signs, walk, hops, words, photo) = (p.gait, Set(p.signs), p.walk, p.hops, p.words, p.photo)
        kilos = p.kilos.map { String(format: "%g", $0) } ?? ""
    }

    private func save() {
        let kg = Say.number(kilos)
        guard kilos.trimmingCharacters(in: .whitespaces).isEmpty || kg != nil else { bad = true; return }
        let p = pup.page(stamp) ?? {
            let n = Page(stamp: stamp); ctx.insert(n); n.pup = pup; return n
        }()
        (p.gait, p.signs, p.walk, p.hops, p.kilos, p.photo) = (gait, Sign.allCases.filter(signs.contains), walk, hops, kg, photo)
        p.words = words.trimmingCharacters(in: .whitespacesAndNewlines)
        try? ctx.save()
        dismiss()
        // うれしい日にだけ、一度だけたずねる
        if !praised, !Studio.on, gait == .fine, signs.isEmpty, pup.resting == nil, pup.pages.count >= 7 { praised = true; requestReview() }
    }
}
