import PhotosUI
import SwiftUI

/// 1日1枚のようす。
struct NoteSheet: View {
    var day: Date
    @Environment(CoopBook.self) private var coop
    @Environment(\.dismiss) private var dismiss
    @State private var note = Note()
    @State private var grams: [UUID: String] = [:]
    @State private var picked: PhotosPickerItem?
    @State private var fresh: Data?
    @State private var sorry = false
    @FocusState private var focus: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section("ひとこと") {
                    TextField("うずらたちは どうしてた？", text: $note.words, axis: .vertical).lineLimit(3...7).focused($focus).accessibilityIdentifier("words")
                    if let ui = fresh.flatMap(UIImage.init) ?? note.photo.flatMap(coop.image) {
                        Color.clear.frame(height: 200).overlay { Image(uiImage: ui).resizable().scaledToFill() }.clipShape(RoundedRectangle(cornerRadius: 12))
                        Button("写真を取る", role: .destructive) { fresh = nil; note.photo = nil; picked = nil }.accessibilityIdentifier("photo-off")
                    } else {
                        PhotosPicker(selection: $picked, matching: .images) { Label("写真をつける", systemImage: "photo") }
                    }
                }
                Section("体重") {
                    ForEach(coop.data.quails) { q in
                        HStack {
                            QuailArt(coat: q.coat).frame(width: 34, height: 34)
                            Text(q.name)
                            TextField("—", text: Binding(get: { grams[q.id] ?? "" }, set: { grams[q.id] = $0 })).keyboardType(.decimalPad).multilineTextAlignment(.trailing).focused($focus).accessibilityIdentifier("gram-\(q.name)")
                            Text("g").foregroundStyle(Straw.quiet)
                        }
                    }
                }
                Section {
                    ForEach(Trouble.allCases) { t in
                        Button { if let i = note.troubles.firstIndex(of: t) { note.troubles.remove(at: i) } else { note.troubles.append(t) } } label: { HStack { Text(t.label).foregroundStyle(Straw.ink); Spacer(); Image(systemName: note.troubles.contains(t) ? "checkmark.square.fill" : "square").font(.title3) } }
                            .accessibilityIdentifier("trouble-\(t.rawValue)").accessibilityAddTraits(note.troubles.contains(t) ? .isSelected : [])
                    }
                } header: { Text("気になること") } footer: { Text("いきむ・しっぽを上下にふる・ふくらんで動かないは、卵づまりのサインです。") }
            }
            .scrollDismissesKeyboard(.interactively).navigationTitle(day.say("M月d日（E）")).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("保存", action: save).bold().accessibilityIdentifier("note-save") }
                ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("入力おわり") { focus = false } }
            }
            .alert("この写真は読みこめませんでした", isPresented: $sorry) { Button("OK") {} }
        }
        .onAppear { note = coop.note(day); grams = note.weights.mapValues(\.trim) }
        .onChange(of: picked) { _, p in
            guard let p else { return }
            Task { if let d = try? await p.loadTransferable(type: Data.self), UIImage(data: d) != nil { fresh = d } else { sorry = true } }
        }
    }

    private func save() {
        note.words = note.words.trimmingCharacters(in: .whitespacesAndNewlines)
        note.weights = grams.compactMapValues { Double($0.replacingOccurrences(of: ",", with: ".")).flatMap { $0 > 0 && $0 < 1000 ? $0 : nil } }
        if let fresh { note.photo = coop.keep(fresh) ?? note.photo }
        coop.write(note, on: day)
        dismiss()
    }
}
