import PhotosUI
import StoreKit
import SwiftUI

struct NoteForm: View {
    var c: Chipmunk
    var day: Date
    @Environment(Burrow.self) private var burrow
    @Environment(\.dismiss) private var dismiss
    @Environment(\.requestReview) private var requestReview
    @AppStorage("thanked") private var thanked = false
    @State private var n = Note(day: .now)
    @State private var room = ""
    @State private var grams = ""
    @State private var fresh: Data?
    @State private var item: PhotosPickerItem?
    @State private var loaded = false
    @State private var wrong: String?
    @FocusState private var focus: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    group("きげん") {
                        HStack(spacing: 8) {
                            ForEach(Mood.allCases) { m in
                                Button { n.mood = n.mood == m ? nil : m } label: {
                                    VStack(spacing: 6) { Squirrel(mood: m).frame(height: 62); Text(m.label).font(.caption.bold()).lineLimit(1).minimumScaleFactor(0.6) }
                                        .padding(.vertical, 10).frame(maxWidth: .infinity).background(n.mood == m ? Twig.of(m).opacity(0.45) : Twig.paper, in: RoundedRectangle(cornerRadius: 14))
                                        .overlay { if n.mood == m { RoundedRectangle(cornerRadius: 14).stroke(Twig.bark, lineWidth: 2) } }
                                }.buttonStyle(.plain).accessibilityLabel(m.label).accessibilityIdentifier("mood-\(m.rawValue)").accessibilityAddTraits(n.mood == m ? .isSelected : [])
                            }
                        }
                        Text(n.mood?.hint ?? "えらぶだけで、季節の輪に色がつきます。").font(.caption).foregroundStyle(Twig.dim)
                    }
                    group("起きぐあい") {
                        LazyVGrid(columns: [GridItem(), GridItem()], spacing: 8) {
                            ForEach(Sleep.allCases) { s in chip(s.label, n.sleep == s, s == .cold ? Twig.maple : Twig.moss) { n.sleep = n.sleep == s ? nil : s }.accessibilityIdentifier("sleep-\(s.rawValue)") }
                        }
                    }
                    group("はかったもの") {
                        field("部屋の温度", $room, "21", "℃", "room")
                        field("体重", $grams, "95", "g", "grams")
                    }
                    group("あげたもの") {
                        LazyVGrid(columns: [GridItem(), GridItem(), GridItem()], spacing: 8) {
                            ForEach(Food.allCases) { f in chip(f.label, n.foods.contains(f), f.spoils ? Twig.acorn : Twig.moss) { n.foods.formSymmetricDifference([f]) } }
                        }
                        Toggle("巣箱の 生ものを 片づけた", isOn: $n.tidied).font(.subheadline.bold()).accessibilityIdentifier("tidied")
                    }
                    group("ひとこと") {
                        TextField("ほおぶくろ、何こ入った？", text: $n.memo, axis: .vertical).lineLimit(2...5).focused($focus).padding(12).background(Twig.paper, in: RoundedRectangle(cornerRadius: 12)).accessibilityIdentifier("memo")
                        if let i = fresh.flatMap(UIImage.init(data:)) ?? burrow.picture(n.photo) {
                            Image(uiImage: i).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 12))
                            Button("写真をはずす", role: .destructive) { fresh = nil; n.photo = nil; item = nil }
                        } else {
                            PhotosPicker(selection: $item, matching: .images) { Label("写真をはる", systemImage: "photo.on.rectangle").frame(minHeight: 44) }.bold()
                        }
                    }
                }.padding(18)
            }
            .scrollDismissesKeyboard(.interactively).background(Twig.leaf.opacity(0.6))
            .navigationTitle(Cal.text(day)).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("とじる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("のこす") { save() }.bold().accessibilityIdentifier("keep") }
                ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("入力おわり") { focus = false } }
            }
            .alert(wrong ?? "", isPresented: Binding(get: { wrong != nil }, set: { _ in wrong = nil })) { Button("OK") {} }
        }
        .foregroundStyle(Twig.bark).tint(Twig.moss)
        .onAppear { if !loaded { loaded = true; n = c.note(on: day) ?? Note(day: Cal.start(day)); room = n.room.map(Num.show) ?? ""; grams = n.grams.map(Num.show) ?? "" } }
        .onChange(of: item) { _, i in Task { if let d = try? await i?.loadTransferable(type: Data.self) { fresh = d } } }
    }

    private func save() {
        func read(_ s: String, _ r: ClosedRange<Double>) -> (Bool, Double?) { let v = Num.read(s, r); return (s.trimmingCharacters(in: .whitespaces).isEmpty || v != nil, v) }
        let r = read(room, -10...50), g = read(grams, 1...400)
        guard r.0 else { wrong = "温度は −10〜50 の数字で"; return }
        guard g.0 else { wrong = "体重は 1〜400g の数字で"; return }
        (n.room, n.grams) = (r.1, g.1)
        let before = c.note(on: day)?.photo
        if let fresh { n.photo = burrow.store(fresh) }
        if before != n.photo { burrow.erase(before) }
        var m = burrow.all.first { $0.id == c.id } ?? c
        if n.isBlank { m.notes.removeAll { Cal.same($0.day, day) } } else { m.put(n) }
        burrow.keep(m); dismiss()
        if !thanked, Stage.name == nil, n.mood == .sweet, m.notes.count >= 7 { thanked = true; requestReview() }
    }

    private func group(_ t: String, @ViewBuilder _ v: () -> some View) -> some View { VStack(alignment: .leading, spacing: 12) { Text(t).heading(); v() }.leaf() }
    private func chip(_ t: String, _ on: Bool, _ col: Color, _ f: @escaping () -> Void) -> some View {
        Button(action: f) { Text(t).font(.subheadline.bold()).lineLimit(1).minimumScaleFactor(0.65).padding(.horizontal, 6).frame(maxWidth: .infinity, minHeight: 46).foregroundStyle(on ? .white : Twig.bark).background(on ? col : Twig.paper, in: RoundedRectangle(cornerRadius: 12)) }
            .buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
    }
    private func field(_ t: String, _ b: Binding<String>, _ ph: String, _ unit: String, _ id: String) -> some View {
        HStack { Text(t).font(.subheadline.bold()); Spacer(); TextField(ph, text: b).keyboardType(.decimalPad).multilineTextAlignment(.trailing).font(.title2.bold()).frame(width: 110).focused($focus).accessibilityIdentifier(id); Text(unit).frame(width: 26, alignment: .leading) }
            .padding(.horizontal, 12).frame(minHeight: 52).background(Twig.paper, in: RoundedRectangle(cornerRadius: 12))
    }
}

struct ProfileForm: View {
    var old: Chipmunk?
    @Environment(Burrow.self) private var burrow
    @Environment(\.dismiss) private var dismiss
    @State private var c = Chipmunk(name: "")
    @State private var known = false
    @State private var birth = Date.now
    @FocusState private var focus: Bool
    var body: some View {
        NavigationStack {
            Form {
                TextField("名前", text: $c.name).focused($focus).accessibilityIdentifier("name")
                Picker("性別", selection: $c.sex) { ForEach(Chipmunk.Sex.allCases) { Text($0.rawValue).tag($0) } }
                Toggle("誕生日がわかる", isOn: $known)
                if known { DatePicker("誕生日", selection: $birth, in: ...Date.now, displayedComponents: .date).environment(\.locale, Locale(identifier: "ja_JP")) }
            }
            .scrollContentBackground(.hidden).background(Twig.paper).navigationTitle(old == nil ? "あたらしい手帳" : "手帳の表紙").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("とじる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("きめる") { c.name = c.name.trimmingCharacters(in: .whitespaces); c.birthday = known ? birth : nil; if let o = old, let live = burrow.all.first(where: { $0.id == o.id }) { c.notes = live.notes }; burrow.keep(c); dismiss() }
                        .bold().disabled(c.name.trimmingCharacters(in: .whitespaces).isEmpty).accessibilityIdentifier("decide")
                }
                ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("入力おわり") { focus = false } }
            }
        }
        .tint(Twig.moss).foregroundStyle(Twig.bark)
        .onAppear { if let old, c.name.isEmpty { c = old; known = old.birthday != nil; birth = old.birthday ?? .now } }
    }
}
