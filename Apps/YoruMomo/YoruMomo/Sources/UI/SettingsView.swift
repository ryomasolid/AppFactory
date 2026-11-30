import PhotosUI
import SwiftData
import SwiftUI

/// 「設定」：うちの子・夜ごはんのお知らせ・目安の数字・このアプリについて。
struct SettingsView: View {
    @Query(sort: \Glider.order) private var all: [Glider]
    @AppStorage(SupperBell.onKey) private var bell = false
    @AppStorage(SupperBell.minuteKey) private var minute = SupperBell.fallback
    @State private var editing: Glider?
    @State private var adding = false
    @State private var denied = false

    var body: some View {
        NavigationStack {
            List {
                Section("うちの子") {
                    ForEach(all) { g in
                        Button { editing = g } label: {
                            HStack(spacing: 12) {
                                GliderFace(glider: g, size: 40)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(g.name).foregroundStyle(Ink.text)
                                    Text("\(g.coat.label)・\(g.sex.label)").font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .onMove { from, to in
                        var list = all
                        list.move(fromOffsets: from, toOffset: to)
                        for (i, g) in list.enumerated() { g.order = i }
                    }
                    Button { adding = true } label: { Label("もう1匹ふやす", systemImage: "plus.circle") }
                }
                .listRowBackground(Ink.sheet)

                Section {
                    Toggle("夜ごはんのお知らせ", isOn: $bell).accessibilityIdentifier("bell")
                    if bell {
                        DatePicker("時刻", selection: Binding(
                            get: { Calendar.current.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: Date())! },
                            set: { d in
                                let c = Calendar.current.dateComponents([.hour, .minute], from: d)
                                minute = (c.hour ?? 20) * 60 + (c.minute ?? 0)
                            }), displayedComponents: .hourAndMinute)
                    }
                } footer: {
                    Text(denied
                        ? "通知が許可されていません。iPhone の「設定」→「通知」→「よるモモ」で許可してください。"
                        : "その日まだ夜ごはんを記録していなければ、決めた時刻にお知らせします。")
                }
                .listRowBackground(Ink.sheet)

                Section("目安にしている数字") {
                    LabeledContent("室温", value: "24〜28℃（20℃未満は危険）")
                    LabeledContent("体重の変化", value: "2週間で5%は注意・10%は相談")
                    LabeledContent("ごはんの割合", value: "果物3・野菜3・たんぱく質3・ネクター1")
                    LabeledContent("カルシウム", value: "毎日ひとふり")
                    LabeledContent("ふれあい", value: "毎日少しずつ")
                }
                .font(.subheadline)
                .listRowBackground(Ink.sheet)

                Section("このアプリについて") {
                    Link("プライバシーポリシー", destination: URL(string: "https://ryomasolid.github.io/privacy-yorumomo.html")!)
                    Link("サポート", destination: URL(string: "https://ryomasolid.github.io/support-yorumomo.html")!)
                    LabeledContent("バージョン", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                }
                .listRowBackground(Ink.sheet)

                Section {
                    Text("記録と写真はこの iPhone の中だけに保存し、外には送りません。表示する注意は飼い主さん向けの目安で、診断ではありません。体重が急にへる・毛をかじる・後ろ脚に力が入らないときは、エキゾチックアニマルを診られる動物病院に相談してください。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .listRowBackground(Color.clear)
            }
            .scrollContentBackground(.hidden)
            .background(Ink.dusk.ignoresSafeArea())
            .navigationTitle("設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { if all.count > 1 { EditButton() } }
            .sheet(item: $editing) { GliderForm(glider: $0) }
            .sheet(isPresented: $adding) { GliderForm(glider: nil) }
            .onChange(of: bell) { _, on in
                Task {
                    if on, !(await SupperBell.ask()) {
                        bell = false
                        denied = true
                    }
                    await SupperBell.plan(all)
                }
            }
            .onChange(of: minute) { _, _ in Task { await SupperBell.plan(all) } }
        }
    }
}

/// 1匹を登録する・直す。
struct GliderForm: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Glider.order) private var all: [Glider]
    @AppStorage(Chosen.key) private var chosen = ""
    let glider: Glider?

    @State private var name = ""
    @State private var coat = Coat.normal
    @State private var sex = Gender.male
    @State private var grams = ""
    @State private var item: PhotosPickerItem?
    @State private var photo: Data?
    @State private var asking = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Spacer()
                        PhotosPicker(selection: $item, matching: .images) {
                            ZStack(alignment: .bottomTrailing) {
                                if let photo, let ui = UIImage(data: photo) {
                                    Image(uiImage: ui).resizable().scaledToFill().frame(width: 96, height: 96).clipShape(Circle())
                                } else {
                                    GliderArt(coat: coat, size: 96)
                                }
                                Image(systemName: "camera.circle.fill").font(.title2).foregroundStyle(Ink.moon).background(Circle().fill(.white))
                            }
                        }
                        Spacer()
                    }
                }
                .listRowBackground(Color.clear)
                Section {
                    TextField("名前", text: $name).accessibilityIdentifier("glider-name")
                    Picker("毛色", selection: $coat) {
                        ForEach(Coat.allCases) { Text($0.label).tag($0) }
                    }
                    Picker("性別", selection: $sex) {
                        ForEach(Gender.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    if glider == nil {
                        HStack {
                            Text("いまの体重")
                            Spacer()
                            TextField("任意", text: $grams).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 80)
                                .accessibilityIdentifier("glider-grams")
                            Text("g").foregroundStyle(.secondary)
                        }
                    }
                }
                if let glider {
                    Section {
                        Button("この子の記録をすべて消す", role: .destructive) { asking = true }
                    }
                    .confirmationDialog("\(glider.name)の記録をすべて消しますか？", isPresented: $asking, titleVisibility: .visible) {
                        Button("消す", role: .destructive) {
                            context.delete(glider)
                            dismiss()
                        }
                    } message: {
                        Text("体重・ごはん・室温・ようす・ふれあいの記録も消えます。もとに戻せません。")
                    }
                }
            }
            .navigationTitle(glider == nil ? "フクロモモンガを登録" : glider!.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存", action: save).disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                guard let glider else { return }
                name = glider.name
                coat = glider.coat
                sex = glider.sex
                photo = glider.photo
            }
            .onChange(of: item) { _, it in
                Task {
                    guard let d = try? await it?.loadTransferable(type: Data.self), let ui = UIImage(data: d) else { return }
                    let k = min(1, 640 / max(ui.size.width, ui.size.height))
                    let sz = CGSize(width: ui.size.width * k, height: ui.size.height * k)
                    photo = UIGraphicsImageRenderer(size: sz).image { _ in ui.draw(in: CGRect(origin: .zero, size: sz)) }.jpegData(compressionQuality: 0.8)
                }
            }
        }
    }

    private func save() {
        let g = glider ?? Glider(name: "", order: (all.map(\.order).max() ?? -1) + 1)
        g.name = name.trimmingCharacters(in: .whitespaces)
        g.coat = coat
        g.sex = sex
        g.photo = photo
        if glider == nil {
            context.insert(g)
            if let v = Say.parse(grams), v > 10, v < 400 { context.insert(WeighIn(grams: v, glider: g)) }
            chosen = g.ident.uuidString
        }
        dismiss()
    }
}

/// はじめて開いたとき。
struct Welcome: View {
    @State private var adding = false

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            GliderArt(coat: .normal, size: 140)
            Text("よるモモ").font(.largeTitle.bold()).foregroundStyle(Ink.text)
            Text("フクロモモンガの体重と夜ごはん、夜のようすを見守る飼育ノートです。")
                .foregroundStyle(.secondary).multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: 10) {
                Label("体重のグラフと2週間の変化", systemImage: "scalemass")
                Label("夜ごはんの割合（果物・野菜・たんぱく質）", systemImage: "carrot")
                Label("カルシウムのかけ忘れのお知らせ", systemImage: "c.circle")
                Label("鳴き声・動き・毛のようす", systemImage: "moon.zzz")
                Label("ふれあいの時間と室温", systemImage: "heart")
            }
            .font(.subheadline).foregroundStyle(Ink.text)
            Spacer()
            Button { adding = true } label: {
                Text("フクロモモンガを登録する").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("welcome-add")
            Text("記録はこの iPhone の中だけに保存します。会員登録はありません。").font(.caption).foregroundStyle(.secondary)
        }
        .padding(28)
        .background(Ink.dusk.ignoresSafeArea())
        .sheet(isPresented: $adding) { GliderForm(glider: nil) }
    }
}
