import PhotosUI
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// はじめての画面。名前と毛色だけで始められる。
struct Hello: View {
    @State private var open = false
    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            LongDog(coat: .red, links: BackWatch.body([], days: 7, today: Stamp.today).map { Link(stamp: $0.stamp, gait: .fine) }, letters: false).frame(height: 170)
            Text("どうなが日記").font(.largeTitle.weight(.heavy))
            Text("毎日の記録で、うちの子がのびていく。\n歩き方と腰のサインも、いっしょに残せます。").multilineTextAlignment(.center).foregroundStyle(Paint.latte)
            Spacer()
            Button("うちの子を登録する") { open = true }.buttonStyle(MainButton()).accessibilityIdentifier("hello")
        }
        .padding(24).sheet(isPresented: $open) { PupSheet(pup: nil) }
    }
}

struct PupSheet: View {
    var pup: Pup?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var ctx
    @Query private var pups: [Pup]
    @AppStorage("chosen") private var chosen = ""
    @State private var name = ""
    @State private var coat = Coat.red
    @State private var knows = false
    @State private var born = Date.now
    @State private var ideal = ""
    @State private var bad = false
    @State private var ready = false
    @FocusState private var typing: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section("名前") { TextField("なまえ", text: $name).focused($typing).accessibilityIdentifier("name") }
                Section("毛色") {
                    LongDog(coat: coat, links: (0..<5).map { Link(stamp: Stamp.move(Stamp.today, $0), gait: .fine) }, letters: false).frame(height: 96)
                    Wrap { ForEach(Coat.allCases) { c in Tag(text: c.label, on: coat == c, tint: Paint.collar) { coat = c } } }
                }
                Section("誕生日") {
                    Toggle("わかる", isOn: $knows)
                    if knows { DatePicker("誕生日", selection: $born, in: ...Date.now, displayedComponents: .date).environment(\.locale, Locale(identifier: "ja_JP")) }
                }
                Section { HStack { TextField("あとでも決められます", text: $ideal).keyboardType(.decimalPad).focused($typing); Text("kg") } } header: { Text("理想の体重") }
            }
            .scrollContentBackground(.hidden).background(Paint.milk)
            .navigationTitle(pup == nil ? "うちの子" : "登録を直す").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("保存") { save() }.bold().disabled(name.trimmingCharacters(in: .whitespaces).isEmpty).accessibilityIdentifier("pup-save") }
                ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("入力おわり") { typing = false } }
            }
            .alert("理想の体重は 0〜60 の数字で入れてください", isPresented: $bad) { Button("OK") {} }
        }
        .foregroundStyle(Paint.cocoa).tint(Paint.collar).fontDesign(.rounded)
        .onAppear {
            guard !ready else { return }; ready = true
            if let pup { (name, coat, knows, born) = (pup.name, pup.coat, pup.born != nil, pup.born ?? .now); ideal = pup.ideal.map { String(format: "%g", $0) } ?? "" }
        }
    }

    private func save() {
        let kg = Say.number(ideal)
        guard ideal.trimmingCharacters(in: .whitespaces).isEmpty || kg != nil else { bad = true; return }
        let p = pup ?? Pup(name: "", order: (pups.map(\.order).max() ?? -1) + 1)
        (p.name, p.coat, p.born, p.ideal) = (name.trimmingCharacters(in: .whitespaces), coat, knows ? born : nil, kg)
        if pup == nil { ctx.insert(p); chosen = p.uid.uuidString }
        try? ctx.save(); dismiss()
    }
}

struct PrefsRoom: View {
    var pups: [Pup]
    @Binding var chosen: String
    @Environment(\.modelContext) private var ctx
    @AppStorage("bellOn") private var bellOn = false
    @AppStorage("bellMinute") private var bellMinute = 20 * 60
    @State private var editing: Pup?
    @State private var adding = false
    @State private var doomed: Pup?
    @State private var file: URL?
    @State private var picking = false
    @State private var note: String?

    var body: some View {
        Form {
            Section("うちの子") {
                ForEach(pups) { p in
                    Button { editing = p } label: { HStack { Circle().fill(p.coat.tones.body).frame(width: 22, height: 22); Text(p.name).font(.headline); Spacer(); Text(p.coat.label).foregroundStyle(Paint.latte) } }
                        .swipeActions { Button("消す", role: .destructive) { doomed = p } }
                        .contextMenu { Button("この子の記録を消す", systemImage: "trash", role: .destructive) { doomed = p } }
                }
                Button("もう1匹ふやす", systemImage: "plus") { adding = true }
            }
            Section("お知らせ") {
                Toggle("毎日の記録", isOn: $bellOn)
                if bellOn { DatePicker("時刻", selection: Binding(get: { Stamp.cal.date(from: DateComponents(year: 2026, month: 1, day: 1, hour: bellMinute / 60, minute: bellMinute % 60))! }, set: { bellMinute = Stamp.cal.component(.hour, from: $0) * 60 + Stamp.cal.component(.minute, from: $0) }), displayedComponents: .hourAndMinute) }
                Text("安静の予定の日の朝9時にも知らせます。").font(.caption).foregroundStyle(Paint.latte)
            }
            Section("機種変更") {
                if let file { ShareLink("ファイルを保存・送る", item: file) } else { Button("ファイルを作る") { export() } }
                Button("ファイルからもどす") { picking = true }
                Text("記録はこの iPhone の中だけにあります。").font(.caption).foregroundStyle(Paint.latte)
            }
            Section("このアプリ") {
                SwiftUI.Link("使い方・お問い合わせ", destination: URL(string: "https://ryomasolid.github.io/support-dounaga.html")!)
                SwiftUI.Link("プライバシー", destination: URL(string: "https://ryomasolid.github.io/privacy-dounaga.html")!)
                Text("腰のサインと受診のめやすは、PDSA（英国の動物保護団体）、ACVS（米国獣医外科学会）、国内の動物病院の解説をもとにしました。診断ではありません。").font(.caption).foregroundStyle(Paint.latte)
            }
        }
        .scrollContentBackground(.hidden).background(Paint.milk).navigationTitle("設定").navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editing) { PupSheet(pup: $0) }.sheet(isPresented: $adding) { PupSheet(pup: nil) }
        .onChange(of: bellOn) {
            guard bellOn else { ring(); return }
            Task { if await WalkBell.allow() { ring() } else { bellOn = false; note = "iPhoneの「設定」で、どうなが日記の通知を許可してください。" } }
        }
        .onChange(of: bellMinute) { ring() }
        .fileImporter(isPresented: $picking, allowedContentTypes: [.json]) { r in
            guard case .success(let u) = r else { return }
            let held = u.startAccessingSecurityScopedResource(); defer { if held { u.stopAccessingSecurityScopedResource() } }
            do { try Suitcase.open(Data(contentsOf: u), into: ctx); note = "もどしました。" } catch { note = "このファイルは読めませんでした。" }
        }
        .confirmationDialog("\(doomed?.name ?? "")の記録をすべて消しますか？元にもどせません。", isPresented: Binding(get: { doomed != nil }, set: { if !$0 { doomed = nil } }), titleVisibility: .visible) {
            Button("消す", role: .destructive) { if let d = doomed { ctx.delete(d); try? ctx.save() }; doomed = nil }
        }
        .alert(note ?? "", isPresented: Binding(get: { note != nil }, set: { if !$0 { note = nil } })) { Button("OK") {} }
    }

    private func ring() { WalkBell.reset(on: bellOn, minute: bellMinute, pups: pups) }
    private func export() {
        let u = URL.temporaryDirectory.appending(path: "dounaga-\(Stamp.today).json")
        do { try Suitcase.pack(ctx).write(to: u); file = u } catch { note = "ファイルを作れませんでした。" }
    }
}
