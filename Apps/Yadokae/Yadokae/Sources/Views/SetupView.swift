import PhotosUI
import SwiftData
import SwiftUI

/// 「設定」：ケースとヤドカリ・水皿のお知らせ・目安の数字・このアプリについて。
struct SetupView: View {
    @Query(sort: \Habitat.rank) private var homes: [Habitat]
    @AppStorage(DishBell.onKey) private var bell = false
    @AppStorage(DishBell.minuteKey) private var minute = DishBell.fallback
    @State private var editHome: Habitat?
    @State private var editYado: Yado?
    @State private var newYadoIn: Habitat?
    @State private var addingHome = false
    @State private var refused = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(homes) { h in
                    Section {
                        Button { editHome = h } label: {
                            LabeledContent {
                                Text("砂 \(Fmt.cm(h.sandDepth))・空き貝殻 \(h.spareShells)").font(.caption)
                            } label: {
                                Label(h.title, systemImage: "square.split.bottomrightquarter").foregroundStyle(Palette.ink)
                            }
                        }
                        ForEach(h.members) { y in
                            Button { editYado = y } label: {
                                HStack(spacing: 12) {
                                    YadoFace(yado: y, size: 38)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(y.name).foregroundStyle(Palette.ink)
                                        Text("\(y.kind.label)・\(y.size.short)").font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                        Button { newYadoIn = h } label: { Label("ヤドカリをふやす", systemImage: "plus.circle") }
                    } header: {
                        Text(h.title)
                    }
                    .listRowBackground(Palette.card)
                }
                Section {
                    Button { addingHome = true } label: { Label("ケースをふやす", systemImage: "plus.square.on.square") }
                }
                .listRowBackground(Palette.card)

                Section {
                    Toggle("水皿のお知らせ", isOn: $bell).accessibilityIdentifier("bell")
                    if bell {
                        DatePicker("時刻", selection: Binding(
                            get: { Calendar.current.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: Date())! },
                            set: { d in
                                let c = Calendar.current.dateComponents([.hour, .minute], from: d)
                                minute = (c.hour ?? 20) * 60 + (c.minute ?? 0)
                            }), displayedComponents: .hourAndMinute)
                    }
                } footer: {
                    Text(refused
                        ? "通知が許可されていません。iPhone の「設定」→「通知」→「やどかえ」で許可してください。"
                        : "その日まだ水皿をかえていなければ、決めた時刻にケースごとにお知らせします。")
                }
                .listRowBackground(Palette.card)

                Section("目安にしている数字") {
                    LabeledContent("湿度", value: "70〜80%（60% 未満は危険）")
                    LabeledContent("温度", value: "24〜28℃")
                    LabeledContent("水皿", value: "真水と海水を毎日")
                    LabeledContent("砂の深さ", value: "小 6cm・中 10cm・大 15cm")
                    LabeledContent("空き貝殻", value: "1匹に2〜3個")
                }
                .font(.subheadline)
                .listRowBackground(Palette.card)

                Section("このアプリについて") {
                    Link("プライバシーポリシー", destination: URL(string: "https://ryomasolid.github.io/privacy-yadokae.html")!)
                    Link("サポート", destination: URL(string: "https://ryomasolid.github.io/support-yadokae.html")!)
                    LabeledContent("バージョン", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                }
                .listRowBackground(Palette.card)

                Section {
                    Text("記録と写真はこの iPhone の中だけに保存し、外には送りません。表示する注意は飼い主さん向けの目安です。オカヤドカリは天然記念物です。野生の個体はとらず、正規に販売されている子を飼いましょう。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .listRowBackground(Color.clear)
            }
            .scrollContentBackground(.hidden)
            .background(Palette.sand.ignoresSafeArea())
            .navigationTitle("設定")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $editHome) { HabitatForm(home: $0) }
            .sheet(isPresented: $addingHome) { HabitatForm(home: nil) }
            .sheet(item: $editYado) { YadoForm(yado: $0, home: $0.home) }
            .sheet(item: $newYadoIn) { YadoForm(yado: nil, home: $0) }
            .onChange(of: bell) { _, on in
                Task {
                    if on, !(await DishBell.ask()) {
                        bell = false
                        refused = true
                    }
                    await DishBell.plan(homes)
                }
            }
            .onChange(of: minute) { _, _ in Task { await DishBell.plan(homes) } }
        }
    }
}

/// ケースを作る・直す。新しく作るときは1匹目もいっしょに。
struct HabitatForm: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Habitat.rank) private var homes: [Habitat]
    @AppStorage(Current.key) private var current = ""
    let home: Habitat?

    @State private var title = "ケース"
    @State private var depth = "10"
    @State private var spare = 4
    @State private var firstName = ""
    @State private var firstKind = Kind.purple
    @State private var firstSize = Size.medium
    @State private var confirming = false

    private var ready: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty && (home != nil || !firstName.trimmingCharacters(in: .whitespaces).isEmpty)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("ケースの名前", text: $title).accessibilityIdentifier("home-title")
                    HStack {
                        Text("砂の深さ")
                        Spacer()
                        TextField("10", text: $depth).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 70)
                        Text("cm").foregroundStyle(.secondary)
                    }
                    Stepper("空き貝殻 \(spare)個", value: $spare, in: 0...40)
                } footer: {
                    Text("砂は、いちばん大きい子の貝殻の3倍くらいの深さが目安です（脱皮で潜るため）。")
                }
                if home == nil {
                    Section("1匹目") {
                        TextField("名前", text: $firstName).accessibilityIdentifier("first-name")
                        Picker("種類", selection: $firstKind) {
                            ForEach(Kind.allCases) { Text($0.label).tag($0) }
                        }
                        Picker("大きさ", selection: $firstSize) {
                            ForEach(Size.allCases) { Text($0.short).tag($0) }
                        }
                        .pickerStyle(.segmented)
                    }
                }
                if let home {
                    Section {
                        Button("このケースの記録をすべて消す", role: .destructive) { confirming = true }
                    }
                    .confirmationDialog("\(home.title)をすべて消しますか？", isPresented: $confirming, titleVisibility: .visible) {
                        Button("消す", role: .destructive) {
                            context.delete(home)
                            dismiss()
                        }
                    } message: {
                        Text("中のヤドカリと、温度・湿度・水皿・ごはん・脱皮の記録も消えます。もとに戻せません。")
                    }
                }
            }
            .navigationTitle(home == nil ? "ケースを登録" : home!.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("保存", action: save).disabled(!ready) }
            }
            .onAppear {
                guard let home else { return }
                title = home.title
                depth = home.sandDepth.formatted(.number.precision(.fractionLength(0...1)).grouping(.never))
                spare = home.spareShells
            }
        }
    }

    private func save() {
        let h = home ?? Habitat(title: "", rank: (homes.map(\.rank).max() ?? -1) + 1)
        h.title = title.trimmingCharacters(in: .whitespaces)
        if let v = Fmt.number(depth), v >= 0, v < 100 { h.sandDepth = v }
        h.spareShells = spare
        if home == nil {
            context.insert(h)
            context.insert(Yado(name: firstName.trimmingCharacters(in: .whitespaces), kind: firstKind, size: firstSize, rank: 0, home: h))
            current = h.key.uuidString
        }
        dismiss()
    }
}

/// ヤドカリ1匹を登録する・直す。
struct YadoForm: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    let yado: Yado?
    let home: Habitat?

    @State private var name = ""
    @State private var kind = Kind.purple
    @State private var size = Size.medium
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
                                    Image(uiImage: ui).resizable().scaledToFill().frame(width: 92, height: 92).clipShape(Circle())
                                } else {
                                    YadoArt(kind: kind, size: 92)
                                }
                                Image(systemName: "camera.circle.fill").font(.title2).foregroundStyle(Palette.coral).background(Circle().fill(.white))
                            }
                        }
                        Spacer()
                    }
                }
                .listRowBackground(Color.clear)
                Section {
                    TextField("名前", text: $name).accessibilityIdentifier("yado-name")
                    Picker("種類", selection: $kind) {
                        ForEach(Kind.allCases) { Text($0.label).tag($0) }
                    }
                    Picker("大きさ", selection: $size) {
                        ForEach(Size.allCases) { Text($0.label).tag($0) }
                    }
                }
                if let yado {
                    Section {
                        Button("この子の記録をすべて消す", role: .destructive) { confirming = true }
                    }
                    .confirmationDialog("\(yado.name)の記録をすべて消しますか？", isPresented: $confirming, titleVisibility: .visible) {
                        Button("消す", role: .destructive) {
                            context.delete(yado)
                            dismiss()
                        }
                    } message: {
                        Text("脱皮・引っ越し・ようすの記録も消えます。もとに戻せません。")
                    }
                }
            }
            .navigationTitle(yado == nil ? "ヤドカリを登録" : yado!.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存", action: save).disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                guard let yado else { return }
                name = yado.name
                kind = yado.kind
                size = yado.size
                photo = yado.photo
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
        let y = yado ?? Yado(name: "", rank: ((home?.yados ?? []).map(\.rank).max() ?? -1) + 1, home: home)
        y.name = name.trimmingCharacters(in: .whitespaces)
        y.kind = kind
        y.size = size
        y.photo = photo
        if yado == nil { context.insert(y) }
        dismiss()
    }
}

/// はじめて開いたとき。
struct FirstRun: View {
    @State private var adding = false

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            YadoArt(kind: .purple, size: 140)
            Text("やどかえ").font(.largeTitle.bold()).foregroundStyle(Palette.ink)
            Text("オカヤドカリの湿度と脱皮、貝殻の引っ越しを見守る飼育ノートです。")
                .foregroundStyle(.secondary).multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: 10) {
                Label("湿度・温度のグラフ（目安 70〜80%・24〜28℃）", systemImage: "humidity")
                Label("真水と海水、2つの水皿の交換", systemImage: "drop")
                Label("脱皮で潜った日数と、これまでの平均", systemImage: "arrow.down.to.line")
                Label("貝殻の引っ越しと空き貝殻の数", systemImage: "arrow.triangle.swap")
                Label("ごはんのかたよりが見える表", systemImage: "leaf")
            }
            .font(.subheadline).foregroundStyle(Palette.ink)
            Spacer()
            Button { adding = true } label: {
                Text("ケースとヤドカリを登録する").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("first-add")
            Text("記録はこの iPhone の中だけに保存します。会員登録はありません。").font(.caption).foregroundStyle(.secondary)
        }
        .padding(28)
        .background(Palette.sand.ignoresSafeArea())
        .sheet(isPresented: $adding) { HabitatForm(home: nil) }
    }
}
