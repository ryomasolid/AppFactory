import PhotosUI
import SwiftData
import SwiftUI

/// 「設定」：うちの子・ペレット・ビタミンCのお知らせ・目安の数字・このアプリについて。
struct SettingsView: View {
    @Query(sort: \Cavy.order) private var herd: [Cavy]
    @AppStorage(VitaBell.onKey) private var bell = false
    @AppStorage(VitaBell.minuteKey) private var minute = VitaBell.standard
    @AppStorage(Pellet.mgKey) private var pelletMg = 0.0
    @AppStorage(Pellet.openedKey) private var opened = 0.0
    @State private var editing: Cavy?
    @State private var adding = false
    @State private var denied = false
    @State private var mgText = ""

    var body: some View {
        NavigationStack {
            List {
                Section("うちの子") {
                    ForEach(herd) { c in
                        Button { editing = c } label: {
                            HStack(spacing: 12) {
                                CavyFace(cavy: c, size: 40)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(c.name).foregroundStyle(Tone.ink)
                                    Text("\(c.breed.short)・\(c.paint.label)・\(c.sex.label)\(c.boost ? "・ビタミンC多め" : "")").font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .onMove { from, to in
                        var list = herd
                        list.move(fromOffsets: from, toOffset: to)
                        for (i, c) in list.enumerated() { c.order = i }
                    }
                    Button { adding = true } label: { Label("もう1匹ふやす", systemImage: "plus.circle") }
                }
                .listRowBackground(Tone.card)

                Section {
                    HStack {
                        Text("100gあたりのビタミンC")
                        Spacer()
                        TextField("袋の表示", text: $mgText).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 90)
                            .accessibilityIdentifier("pellet-mg")
                        Text("mg").foregroundStyle(.secondary)
                    }
                    Toggle("開けた日を記録する", isOn: Binding(get: { opened > 0 }, set: { opened = $0 ? Day.top(Date()).timeIntervalSince1970 : 0 }))
                    if opened > 0 {
                        DatePicker("開けた日", selection: Binding(
                            get: { Date(timeIntervalSince1970: opened) },
                            set: { opened = Day.top($0).timeIntervalSince1970 }), in: ...Date(), displayedComponents: .date)
                    }
                } header: {
                    Text("ペレット")
                } footer: {
                    Text("袋の成分表の「ビタミンC」を 100g あたりに直して入れてください（1kg あたり 800mg なら 80）。開けて\(Vita.pelletDays)日たつとお知らせします。")
                }
                .listRowBackground(Tone.card)

                Section {
                    Toggle("ビタミンCのお知らせ", isOn: $bell).accessibilityIdentifier("bell")
                    if bell {
                        DatePicker("時刻", selection: Binding(
                            get: { Calendar.current.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: Date())! },
                            set: { d in
                                let c = Calendar.current.dateComponents([.hour, .minute], from: d)
                                minute = (c.hour ?? 19) * 60 + (c.minute ?? 0)
                            }), displayedComponents: .hourAndMinute)
                    }
                } footer: {
                    Text(denied
                        ? "通知が許可されていません。iPhone の「設定」→「通知」→「もるビタ」で許可してください。"
                        : "その日まだビタミンCを記録していなければ、決めた時刻にお知らせします。")
                }
                .listRowBackground(Tone.card)

                Section("目安にしている数字") {
                    LabeledContent("ビタミンC", value: "体重1kgあたり1日10mg（多め30mg）")
                    LabeledContent("体重の変化", value: "2週間で5%は注意・10%は相談")
                    LabeledContent("室温", value: "18〜26℃（28℃をこえると危険）")
                    LabeledContent("湿度", value: "40〜60%")
                    LabeledContent("ペレット", value: "開けてから\(Vita.pelletDays)日まで")
                }
                .font(.subheadline)
                .listRowBackground(Tone.card)

                Section("このアプリについて") {
                    Link("プライバシーポリシー", destination: URL(string: "https://ryomasolid.github.io/privacy-moruvita.html")!)
                    Link("サポート", destination: URL(string: "https://ryomasolid.github.io/support-moruvita.html")!)
                    LabeledContent("バージョン", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                }
                .listRowBackground(Tone.card)

                Section {
                    Text("記録と写真はこの iPhone の中だけに保存し、外には送りません。表示する注意や目安は飼い主さん向けの一般的なもので、診断ではありません。食べない・よだれ・体重が急にへる・足をかばうときは、小動物を診られる動物病院に相談してください。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .listRowBackground(Color.clear)
            }
            .scrollContentBackground(.hidden)
            .background(Tone.straw.ignoresSafeArea())
            .navigationTitle("設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { if herd.count > 1 { EditButton() } }
            .sheet(item: $editing) { CavyForm(cavy: $0) }
            .sheet(isPresented: $adding) { CavyForm(cavy: nil) }
            .onAppear { mgText = pelletMg > 0 ? Fmt.num(pelletMg) : "" }
            .onChange(of: mgText) { _, s in
                if let v = Fmt.read(s), v >= 0, v < 2000 { pelletMg = v } else if s.isEmpty { pelletMg = 0 }
            }
            .onChange(of: bell) { _, on in
                Task {
                    if on, !(await VitaBell.requestPermission()) {
                        bell = false
                        denied = true
                    }
                    await VitaBell.schedule(herd)
                }
            }
            .onChange(of: minute) { _, _ in Task { await VitaBell.schedule(herd) } }
        }
    }
}

/// 1匹を登録する・直す。
struct CavyForm: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Cavy.order) private var herd: [Cavy]
    @AppStorage(Focus.key) private var focus = ""
    let cavy: Cavy?

    @State private var name = ""
    @State private var breed = Breed.english
    @State private var paint = Paint.brownWhite
    @State private var sex = CavySex.boar
    @State private var boost = false
    @State private var grams = ""
    @State private var item: PhotosPickerItem?
    @State private var photo: Data?
    @State private var confirming = false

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
                                    CavyArt(paint: paint, size: 96)
                                }
                                Image(systemName: "camera.circle.fill").font(.title2).foregroundStyle(Tone.leaf).background(Circle().fill(.white))
                            }
                        }
                        Spacer()
                    }
                }
                .listRowBackground(Color.clear)
                Section {
                    TextField("名前", text: $name).accessibilityIdentifier("cavy-name")
                    Picker("品種", selection: $breed) {
                        ForEach(Breed.allCases) { Text($0.label).tag($0) }
                    }
                    Picker("毛の色", selection: $paint) {
                        ForEach(Paint.allCases) { Text($0.label).tag($0) }
                    }
                    Picker("性別", selection: $sex) {
                        ForEach(CavySex.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    if cavy == nil {
                        HStack {
                            Text("いまの体重")
                            Spacer()
                            TextField("任意", text: $grams).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 90)
                                .accessibilityIdentifier("cavy-grams")
                            Text("g").foregroundStyle(.secondary)
                        }
                    }
                }
                Section {
                    Toggle("ビタミンCを多めにする", isOn: $boost)
                } footer: {
                    Text("妊娠中・授乳中・成長期・病気のときは、ふだん（1kgあたり10mg）より多い30mgを目安にします。")
                }
                if let cavy {
                    Section {
                        Button("この子の記録をすべて消す", role: .destructive) { confirming = true }
                    }
                    .confirmationDialog("\(cavy.name)の記録をすべて消しますか？", isPresented: $confirming, titleVisibility: .visible) {
                        Button("消す", role: .destructive) {
                            context.delete(cavy)
                            dismiss()
                        }
                    } message: {
                        Text("体重・ビタミンC・部屋・ようすの記録も消えます。もとに戻せません。")
                    }
                }
            }
            .navigationTitle(cavy == nil ? "モルモットを登録" : cavy!.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存", action: save).disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                guard let cavy else { return }
                name = cavy.name
                breed = cavy.breed
                paint = cavy.paint
                sex = cavy.sex
                boost = cavy.boost
                photo = cavy.photo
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
        let c = cavy ?? Cavy(name: "", order: (herd.map(\.order).max() ?? -1) + 1)
        c.name = name.trimmingCharacters(in: .whitespaces)
        c.breed = breed
        c.paint = paint
        c.sex = sex
        c.boost = boost
        c.photo = photo
        if cavy == nil {
            context.insert(c)
            if let v = Fmt.read(grams), v > 50, v < 3000 { context.insert(BodyCheck(grams: v, cavy: c)) }
            focus = c.ident.uuidString
        }
        dismiss()
    }
}

/// はじめて開いたとき。
struct FirstRun: View {
    @State private var adding = false

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            CavyArt(paint: .brownWhite, size: 140)
            Text("もるビタ").font(.largeTitle.bold()).foregroundStyle(Tone.ink)
            Text("モルモットのビタミンCと体重、毎日のようすを見守る飼育ノートです。")
                .foregroundStyle(.secondary).multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: 10) {
                Label("野菜を選ぶだけでビタミンCを計算", systemImage: "leaf")
                Label("体重から1日の目安を出して、足りないとお知らせ", systemImage: "chart.bar")
                Label("体重のグラフと2週間の変化", systemImage: "scalemass")
                Label("牧草・食べ方・毛・動きのようす", systemImage: "pawprint")
                Label("室温と湿度", systemImage: "thermometer.medium")
            }
            .font(.subheadline).foregroundStyle(Tone.ink)
            Spacer()
            Button { adding = true } label: {
                Text("モルモットを登録する").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("first-add")
            Text("記録はこの iPhone の中だけに保存します。会員登録はありません。").font(.caption).foregroundStyle(.secondary)
        }
        .padding(28)
        .background(Tone.straw.ignoresSafeArea())
        .sheet(isPresented: $adding) { CavyForm(cavy: nil) }
    }
}
