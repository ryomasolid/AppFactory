import PhotosUI
import SwiftData
import SwiftUI

/// 「設定」：うちの子・霧吹きのお知らせ・目安の数字・このアプリについて。
struct SetupScreen: View {
    @Query(sort: \Chameleon.position) private var all: [Chameleon]
    @AppStorage(MistAlarm.onKey) private var alarm = false
    @AppStorage(MistAlarm.timesKey) private var timesRaw = ""
    @AppStorage(Selected.key) private var selected = ""
    @State private var editing: Chameleon?
    @State private var adding = false
    @State private var blocked = false

    var body: some View {
        let times = MistAlarm.times
        let sp = Selected.find(all, selected)?.species ?? .veiled
        NavigationStack {
            List {
                Section("うちの子") {
                    ForEach(all) { c in
                        Button { editing = c } label: {
                            HStack(spacing: 12) {
                                ChamAvatar(cham: c, size: 40)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(c.name).foregroundStyle(Leaf.ink)
                                    Text(c.line).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .onMove { from, to in
                        var list = all
                        list.move(fromOffsets: from, toOffset: to)
                        for (i, c) in list.enumerated() { c.position = i }
                    }
                    Button { adding = true } label: { Label("もう1匹ふやす", systemImage: "plus.circle") }
                }
                .listRowBackground(Leaf.panel)

                Section {
                    Toggle("霧吹きの時間のお知らせ", isOn: $alarm).accessibilityIdentifier("alarm")
                    if alarm {
                        ForEach(Array(times.enumerated()), id: \.offset) { i, m in
                            DatePicker("\(i + 1)回目", selection: Binding(
                                get: { Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: Date())! },
                                set: { d in
                                    var t = times
                                    let c = Calendar.current.dateComponents([.hour, .minute], from: d)
                                    t[i] = (c.hour ?? 0) * 60 + (c.minute ?? 0)
                                    MistAlarm.save(t)
                                    timesRaw = UserDefaults.standard.string(forKey: MistAlarm.timesKey) ?? ""
                                }), displayedComponents: .hourAndMinute)
                        }
                        .onDelete { idx in
                            var t = times
                            t.remove(atOffsets: idx)
                            if !t.isEmpty { MistAlarm.save(t); timesRaw = UserDefaults.standard.string(forKey: MistAlarm.timesKey) ?? "" }
                        }
                        if times.count < 6 {
                            Button("時刻をふやす") {
                                MistAlarm.save(times + [min((times.max() ?? 18 * 60) + 120, 22 * 60)])
                                timesRaw = UserDefaults.standard.string(forKey: MistAlarm.timesKey) ?? ""
                            }
                        }
                    }
                } footer: {
                    Text(blocked
                        ? "通知が許可されていません。iPhone の「設定」→「通知」→「しずくとむし」で許可してください。"
                        : "毎日決まった時刻にお知らせします。ミストシステムを使っているときはオフのままで。")
                }
                .listRowBackground(Leaf.panel)

                Section("目安にしている数字（\(sp.label)）") {
                    LabeledContent("霧吹き", value: "1日\(sp.mistsPerDay)回")
                    LabeledContent("ホットスポット", value: "\(Fmt.c(sp.basking.lowerBound))〜\(Fmt.c(sp.basking.upperBound))")
                    LabeledContent("ケージの中", value: "\(Fmt.c(sp.ambient.lowerBound))〜\(Fmt.c(sp.ambient.upperBound))")
                    LabeledContent("夜", value: "\(Fmt.c(sp.night.lowerBound))〜\(Fmt.c(sp.night.upperBound))")
                    LabeledContent("ごはん", value: "6か月まで毎日・1歳まで2日・おとな3日")
                    LabeledContent("D3入り・ビタミン", value: "それぞれ2週に1回")
                    LabeledContent("体重の減り", value: "4週で −5% 注意・−10%")
                }
                .font(.subheadline)
                .listRowBackground(Leaf.panel)

                Section("このアプリについて") {
                    Link("プライバシーポリシー", destination: URL(string: "https://ryomasolid.github.io/privacy-shizukumushi.html")!)
                    Link("サポート", destination: URL(string: "https://ryomasolid.github.io/support-shizukumushi.html")!)
                    LabeledContent("バージョン", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                }
                .listRowBackground(Leaf.panel)

                Section {
                    Text("記録と写真はこの iPhone の中だけに保存し、外には送りません。表示する注意は飼い主さん向けの目安で、診断ではありません。目がくぼむ・何日も食べない・体重がどんどん減るときは、爬虫類を診られる動物病院へ。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .listRowBackground(Color.clear)
            }
            .scrollContentBackground(.hidden)
            .background(Leaf.ground.ignoresSafeArea())
            .navigationTitle("設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { if all.count > 1 { EditButton() } }
            .sheet(item: $editing) { ChamEditor(cham: $0) }
            .sheet(isPresented: $adding) { ChamEditor(cham: nil) }
            .onChange(of: alarm) { _, on in
                Task {
                    if on, !(await MistAlarm.ask()) {
                        alarm = false
                        blocked = true
                    }
                    await MistAlarm.apply()
                }
            }
            .onChange(of: timesRaw) { _, _ in Task { await MistAlarm.apply() } }
        }
    }
}

/// 1匹を登録する・直す。
struct ChamEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Chameleon.position) private var all: [Chameleon]
    @AppStorage(Selected.key) private var selected = ""
    let cham: Chameleon?

    @State private var name = ""
    @State private var species = Species.veiled
    @State private var sex = Gender.unknown
    @State private var knowsAge = false
    @State private var hatched = Calendar.current.date(byAdding: .month, value: -6, to: Date())!
    @State private var grams = ""
    @State private var item: PhotosPickerItem?
    @State private var image: Data?
    @State private var confirm = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Spacer()
                        PhotosPicker(selection: $item, matching: .images) {
                            ZStack(alignment: .bottomTrailing) {
                                if let image, let ui = UIImage(data: image) {
                                    Image(uiImage: ui).resizable().scaledToFill().frame(width: 96, height: 96).clipShape(Circle())
                                } else {
                                    ChamArt(species: species, size: 96)
                                }
                                Image(systemName: "camera.circle.fill").font(.title2).foregroundStyle(Leaf.green).background(Circle().fill(.white))
                            }
                        }
                        Spacer()
                    }
                }
                .listRowBackground(Color.clear)
                Section {
                    TextField("名前", text: $name).accessibilityIdentifier("cham-name")
                    Picker("種類", selection: $species) {
                        ForEach(Species.allCases) { Text($0.label).tag($0) }
                    }
                    Picker("性別", selection: $sex) {
                        ForEach(Gender.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Toggle("生まれた日（だいたい）", isOn: $knowsAge).accessibilityIdentifier("knows-age")
                    if knowsAge { DatePicker("生まれた日", selection: $hatched, in: ...Date(), displayedComponents: .date) }
                } footer: {
                    Text("年齢でごはんの間隔の目安が変わります（6か月まで毎日・1歳まで2日おき・おとなは3日おき）。")
                }
                if cham == nil {
                    Section {
                        TextField("いまの体重（g・あとでも）", text: $grams).keyboardType(.decimalPad).accessibilityIdentifier("first-grams")
                    }
                }
                if let cham {
                    Section {
                        Button("この子の記録をすべて消す", role: .destructive) { confirm = true }
                    }
                    .confirmationDialog("\(cham.name)の記録をすべて消しますか？", isPresented: $confirm, titleVisibility: .visible) {
                        Button("消す", role: .destructive) {
                            context.delete(cham)
                            dismiss()
                        }
                    } message: {
                        Text("霧吹き・ごはん・からだ・温度の記録も消えます。もとに戻せません。")
                    }
                }
            }
            .navigationTitle(cham == nil ? "カメレオンを登録" : cham!.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存", action: save).disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                guard let cham else { return }
                name = cham.name
                species = cham.species
                sex = cham.sex
                knowsAge = cham.hatchedOn != nil
                if let h = cham.hatchedOn { hatched = h }
                image = cham.image
            }
            .onChange(of: item) { _, it in
                Task {
                    guard let d = try? await it?.loadTransferable(type: Data.self), let ui = UIImage(data: d) else { return }
                    let k = min(1, 640 / max(ui.size.width, ui.size.height))
                    let size = CGSize(width: ui.size.width * k, height: ui.size.height * k)
                    image = UIGraphicsImageRenderer(size: size).image { _ in ui.draw(in: CGRect(origin: .zero, size: size)) }.jpegData(compressionQuality: 0.8)
                }
            }
        }
    }

    private func save() {
        let c = cham ?? Chameleon(name: "", position: (all.map(\.position).max() ?? -1) + 1)
        c.name = name.trimmingCharacters(in: .whitespaces)
        c.species = species
        c.sex = sex
        c.hatchedOn = knowsAge ? hatched : nil
        c.image = image
        if cham == nil {
            context.insert(c)
            if let g = Fmt.num(grams), g > 0 { context.insert(WeightLog(grams: g, chameleon: c)) }
            selected = c.uid.uuidString
        }
        dismiss()
    }
}

/// はじめて開いたとき。
struct Intro: View {
    @State private var adding = false

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            ChamArt(species: .veiled, size: 140)
            Text("しずくとむし").font(.largeTitle.bold()).foregroundStyle(Leaf.ink)
            Text("カメレオンが水を飲めているか、ごはんのサプリは足りているかを見守る飼育ノートです。")
                .foregroundStyle(.secondary).multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: 10) {
                Label("霧吹きの回数と、飲むのを見た日", systemImage: "drop")
                Label("尿酸の色・目のくぼみで脱水チェック", systemImage: "eye")
                Label("カルシウム・D3・ビタミンのローテーション", systemImage: "ant")
                Label("温度と体重のグラフ", systemImage: "thermometer.sun")
            }
            .font(.subheadline).foregroundStyle(Leaf.ink)
            Spacer()
            Button { adding = true } label: {
                Text("カメレオンを登録する").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("intro-add")
            Text("記録はこの iPhone の中だけに保存します。会員登録はありません。").font(.caption).foregroundStyle(.secondary)
        }
        .padding(28)
        .background(Leaf.ground.ignoresSafeArea())
        .sheet(isPresented: $adding) { ChamEditor(cham: nil) }
    }
}
