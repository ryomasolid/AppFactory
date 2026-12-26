import PhotosUI
import SwiftData
import SwiftUI

/// 1日1枚の日記を書く。開いているあいだは手元で持ち、保存を押したときだけ書きこむ。
struct NoteEditor: View {
    var bird: Bird
    var day: Date

    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @State private var date: Date
    @State private var crest: Crest?
    @State private var appetite: Appetite?
    @State private var dropping: Dropping?
    @State private var grams = ""
    @State private var sang = false
    @State private var outing = false
    @State private var words = ""
    @State private var photo: Data?
    @State private var picked: PhotosPickerItem?
    @State private var loading = false
    /// いま出しているのが、保存ずみの日の内容か。
    @State private var showsSaved = false
    @FocusState private var typing: Bool

    init(bird: Bird, day: Date) {
        self.bird = bird
        self.day = day
        _date = State(initialValue: day)
    }

    private var weight: Double? { Self.parse(grams) }
    private var badWeight: Bool { !grams.trimmingCharacters(in: .whitespaces).isEmpty && weight == nil }

    /// 全角や「,」でも読む。オカメとしてありえない重さははじく。
    static func parse(_ s: String) -> Double? {
        let half = (s.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? s).replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces)
        guard let v = Double(half), (10...300).contains(v) else { return nil }
        return (v * 10).rounded() / 10
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    DatePicker("日付", selection: $date, in: ...Date(), displayedComponents: .date).sheetOfPaper()
                    photoBox
                    part("ひとこと") {
                        TextField("歌ったこと、あそんだこと…", text: $words, axis: .vertical).lineLimit(2...6).focused($typing).accessibilityIdentifier("note-words")
                    }
                    part("とさか") { Picks(items: Crest.allCases, prefix: "edit-crest", choice: $crest, label: \.label) }
                    part("体重") {
                        HStack {
                            TextField("例 92.5", text: $grams).keyboardType(.decimalPad).font(.title2.bold()).focused($typing).accessibilityIdentifier("note-grams")
                            Text("g")
                        }
                        if badWeight { Text("10〜300 の数字で入れてください").font(.caption).foregroundStyle(Ink.red) }
                    }
                    part("ごはん") { Picks(items: Appetite.allCases, prefix: "appetite", choice: $appetite, label: \.label) }
                    part("フン") { Picks(items: Dropping.allCases, prefix: "dropping", choice: $dropping, label: \.label) }
                    part("できたこと") {
                        Toggle("うたった・おしゃべりした", isOn: $sang)
                        Toggle("放鳥した", isOn: $outing)
                    }
                }
                .padding(16)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Ink.paper.ignoresSafeArea())
            .navigationTitle("\(bird.name)の日記")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("保存", action: save).bold().disabled(badWeight || loading).accessibilityIdentifier("note-save") }
                ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("閉じる") { typing = false } }
            }
        }
        .tint(Ink.leaf)
        .onAppear(perform: load)
        .onChange(of: date) { load() }
        .onChange(of: picked) { _, item in
            guard let item else { return }
            loading = true
            Task {
                if let raw = try? await item.loadTransferable(type: Data.self) { photo = UIImage.shrink(raw) ?? photo }
                loading = false
            }
        }
    }

    private var photoBox: some View {
        VStack(spacing: 10) {
            if let photo, let image = UIImage(data: photo) {
                Color.clear.frame(height: 230).overlay { Image(uiImage: image).resizable().scaledToFill() }.clipShape(RoundedRectangle(cornerRadius: 16))
            }
            HStack {
                PhotosPicker(selection: $picked, matching: .images) { Label(photo == nil ? "写真をえらぶ" : "写真をかえる", systemImage: "photo").frame(minHeight: 44) }
                if loading { ProgressView() }
                Spacer()
                if photo != nil { Button("写真をはずす", role: .destructive) { photo = nil; picked = nil } }
            }
        }
        .sheetOfPaper()
    }

    private func part(_ title: String, @ViewBuilder _ inside: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.subheadline.bold()).foregroundStyle(Ink.gray)
            inside()
        }
        .sheetOfPaper()
    }

    /// えらんだ日の日記を読む。まだない日は、書きかけなら持っていき、ほかの日の内容なら白紙にする。
    private func load() {
        guard let n = ctx.existingNote(for: bird.id, on: date) else {
            if showsSaved { (crest, appetite, dropping, grams, sang, outing, words, photo, picked) = (nil, nil, nil, "", false, false, "", nil, nil) }
            showsSaved = false
            return
        }
        showsSaved = true
        (crest, appetite, dropping) = (n.crest, n.appetite, n.dropping)
        grams = n.grams.map { Watch.gram($0).replacingOccurrences(of: "g", with: "") } ?? ""
        (sang, outing, words, photo) = (n.sang, n.outing, n.words, n.photo)
    }

    private func save() {
        let n = ctx.note(for: bird.id, on: date)
        n.crest = crest
        (n.appetiteRaw, n.droppingRaw) = (appetite?.rawValue, dropping?.rawValue)
        (n.grams, n.sang, n.outing, n.words, n.photo) = (weight, sang, outing, words.trimmingCharacters(in: .whitespacesAndNewlines), photo)
        try? ctx.save()
        dismiss()
    }
}
