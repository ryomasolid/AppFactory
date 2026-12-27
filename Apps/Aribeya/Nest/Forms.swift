import PhotosUI
import StoreKit
import SwiftUI

struct LogForm: View {
    var c: Colony
    var old: Log?
    @EnvironmentObject private var shelf: Shelf
    @Environment(\.dismiss) private var dismiss
    @Environment(\.requestReview) private var review
    @AppStorage("asked") private var asked = false
    @State private var log = Log()
    @State private var counting = false
    @State private var n = Count()
    @State private var temp = ""
    @State private var pic: Data?
    @State private var choice: PhotosPickerItem?
    @State private var set = false
    @State private var odd = false
    @FocusState private var key: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Chamber("数える") {
                        Toggle("きょうは 数えた", isOn: $counting.animation()).accessibilityIdentifier("counting")
                        if counting {
                            row("働きアリ", $n.workers, "workers"); row("卵", $n.eggs, "eggs"); row("幼虫", $n.larvae, "larvae"); row("まゆ・さなぎ", $n.pupae, "pupae"); row("女王", $n.queens, "queens")
                            Text("だいたいで だいじょうぶ。前の数から はじまります。").font(.footnote).foregroundStyle(Soil.quiet)
                        }
                    }
                    Chamber("した世話") {
                        LazyVGrid(columns: [GridItem(), GridItem()], spacing: 10) {
                            ForEach(Care.allCases) { k in
                                let on = log.cares.contains(k)
                                Button { log.cares.formSymmetricDifference([k]) } label: { Label(k.name, systemImage: k.icon).font(.subheadline.weight(.heavy)).lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity, minHeight: 50).foregroundStyle(on ? Soil.deep : Soil.cream).background(on ? Soil.amber : Soil.light, in: Capsule()) }.buttonStyle(.plain).accessibilityIdentifier("care-\(k.rawValue)").accessibilityAddTraits(on ? .isSelected : [])
                            }
                        }
                    }
                    Chamber("巣の温度") { HStack { TextField("25", text: $temp).keyboardType(.numbersAndPunctuation).font(.title2.weight(.black)).focused($key).accessibilityIdentifier("temp"); Text("℃") }.padding(12).background(Soil.deep, in: RoundedRectangle(cornerRadius: 14)) }
                    Chamber("見つけたこと") {
                        TextField("だれが どこで なにを していた？", text: $log.text, axis: .vertical).lineLimit(3...7).focused($key).padding(12).background(Soil.deep, in: RoundedRectangle(cornerRadius: 14)).accessibilityIdentifier("found")
                        if let i = pic.flatMap({ UIImage(data: $0) }) ?? shelf.photo(c.id, log.photo) {
                            Image(uiImage: i).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 16)); Button("写真を外す") { pic = nil; choice = nil; log.photo = nil }.foregroundStyle(Soil.red)
                        } else { PhotosPicker(selection: $choice, matching: .images) { Label("写真をつける", systemImage: "camera.macro").font(.headline).frame(minHeight: 44) } }
                    }
                    DatePicker("日時", selection: $log.at, in: ...Date.now).environment(\.locale, Words.ja).padding(.horizontal, 6)
                }.padding(16)
            }
            .scrollDismissesKeyboard(.interactively).background(Soil.deep).navigationTitle("観察").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("記録") { save() }.bold().accessibilityIdentifier("record") }
                ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("入力おわり") { key = false } }
            }
            .alert("温度は −20〜60 の数字で", isPresented: $odd) { Button("OK") {} }
        }
        .preferredColorScheme(.dark).tint(Soil.amber).foregroundStyle(Soil.cream)
        .onAppear { guard !set else { return }; set = true; if let old { log = old; temp = old.temp.map(Words.num) ?? "" }; counting = old?.count != nil; n = old?.count ?? c.count ?? Count() }
        .onChange(of: choice) { Task { pic = try? await choice?.loadTransferable(type: Data.self) } }
    }

    /// 数字を直接入れるか、−＋で。
    private func row(_ t: String, _ v: Binding<Int>, _ id: String) -> some View {
        HStack(spacing: 8) {
            Text(t).font(.subheadline.weight(.bold)); Spacer()
            Button { v.wrappedValue = max(0, v.wrappedValue - 1) } label: { Image(systemName: "minus").frame(width: 44, height: 44).background(Soil.light, in: Circle()) }.accessibilityLabel("\(t)を へらす")
            TextField("0", value: Binding(get: { v.wrappedValue }, set: { v.wrappedValue = min(99999, max(0, $0)) }), format: .number.grouping(.never)).keyboardType(.numberPad).multilineTextAlignment(.center).font(.title3.weight(.black)).frame(width: 74).focused($key).accessibilityIdentifier("n-\(id)")
            Button { v.wrappedValue = min(99999, v.wrappedValue + 1) } label: { Image(systemName: "plus").frame(width: 44, height: 44).background(Soil.light, in: Circle()) }.accessibilityLabel("\(t)を ふやす").accessibilityIdentifier("plus-\(id)")
        }.buttonStyle(.plain)
    }

    private func save() {
        key = false
        let t = Words.parse(temp); guard temp.trimmingCharacters(in: .whitespaces).isEmpty || t != nil else { odd = true; return }
        log.temp = t; log.count = counting ? n : nil; log.text = log.text.trimmingCharacters(in: .whitespacesAndNewlines)
        if let pic { log.photo = shelf.addPhoto(c.id, pic) }
        if let p = old?.photo, p != log.photo { shelf.dropPhoto(c.id, p) }
        let before = c.count?.workers ?? 0
        shelf.edit(c.id) { x in if log.hollow { x.logs.removeAll { $0.id == log.id } } else { x.write(log) } }
        dismiss()
        if !asked, Show.kind == nil, let w = log.count?.workers, w > before, c.logs.count >= 5 { asked = true; review() }
    }
}

struct ColonyForm: View {
    var old: Colony?
    var done: (UUID) -> Void
    @EnvironmentObject private var shelf: Shelf
    @Environment(\.dismiss) private var dismiss
    @State private var c = Colony(name: "")
    @State private var set = false
    @FocusState private var key: Bool
    var body: some View {
        NavigationStack {
            Form {
                Section("巣の名前") { TextField("第一アリ塚", text: $c.name).focused($key).accessibilityIdentifier("nest-name") }
                Section { Picker("種類", selection: $c.species) { ForEach(Species.allCases) { Text($0.name).tag($0) } } } footer: { Text(c.species.note).font(.footnote).foregroundStyle(Soil.quiet) }
                DatePicker("女王をむかえた日", selection: $c.since, in: ...Date.now, displayedComponents: .date).environment(\.locale, Words.ja)
            }
            .scrollContentBackground(.hidden).background(Soil.deep).navigationTitle(old == nil ? "新しい巣" : "巣を直す").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("決定") { c.name = c.name.trimmingCharacters(in: .whitespaces); if let old { shelf.edit(old.id) { $0.name = c.name; $0.species = c.species; $0.since = c.since } } else { shelf.save(c) }; done(c.id); dismiss() }.bold().disabled(c.name.trimmingCharacters(in: .whitespaces).isEmpty).accessibilityIdentifier("nest-ok") }
                ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("入力おわり") { key = false } }
            }
        }.preferredColorScheme(.dark).tint(Soil.amber).foregroundStyle(Soil.cream).onAppear { if !set { set = true; if let old { c = old } } }
    }
}
