import PhotosUI
import SwiftData
import SwiftUI

/// 「設定」：うちの子・ふだんの明るい時間・おやすみのお知らせ・目安の数字。
struct SetupTab: View {
    @Query(sort: \Bird.order) private var birds: [Bird]
    @AppStorage(Schedule.onKey) private var onMin = 7 * 60
    @AppStorage(Schedule.offKey) private var offMin = 19 * 60
    @AppStorage(Bedtime.onKey) private var remind = false
    @State private var editing: Bird?
    @State private var adding = false
    @State private var denied = false

    var body: some View {
        NavigationStack {
            List {
                Section("うちの子") {
                    ForEach(birds) { b in
                        Button { editing = b } label: {
                            HStack(spacing: 12) {
                                BirdIcon(bird: b, size: 40)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(b.name).foregroundStyle(Palette.ink)
                                    Text(b.caption).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .onMove { from, to in
                        var list = birds
                        list.move(fromOffsets: from, toOffset: to)
                        for (i, b) in list.enumerated() { b.order = i }
                    }
                    Button { adding = true } label: { Label("もう1羽ふやす", systemImage: "plus.circle") }
                        .accessibilityIdentifier("add-bird")
                }
                .listRowBackground(Palette.paper)

                Section {
                    DatePicker("明るくする", selection: minutes($onMin), displayedComponents: .hourAndMinute)
                    DatePicker("暗くする（カバー）", selection: minutes($offMin), displayedComponents: .hourAndMinute)
                    LabeledContent("明るい時間", value: Daylight.text(Daylight.Plan(on: onMin, off: offMin).hours))
                } header: {
                    Text("ふだんの明るい時間")
                } footer: {
                    Text("「おはよう」「おやすみ」を押し忘れた日は、この時刻で数えます。発情をおさえたいときは12時間までが目安です。")
                }
                .listRowBackground(Palette.paper)

                Section {
                    Toggle("おやすみの時間のお知らせ", isOn: $remind).accessibilityIdentifier("bedtime")
                } footer: {
                    Text(denied
                        ? "通知が許可されていません。iPhone の「設定」→「通知」→「ぶんたま」で許可してください。"
                        : "毎日「暗くする」時刻に1回。カバーのかけ忘れを防ぎます。")
                }
                .listRowBackground(Palette.paper)

                Section("目安にしている数字") {
                    LabeledContent("明るい時間", value: "12時間まで（13時間超は長い）")
                    LabeledContent("発情の強さ", value: "7日のうちサインの日数")
                    LabeledContent("ひと続きの卵", value: "4〜6個（7個から多め）")
                    LabeledContent("1年の卵", value: "15個から多め")
                    LabeledContent("抱卵", value: "21日すぎたら下げる目安")
                    LabeledContent("体重の減り", value: "ふだんの −6% で注意・−10%")
                    LabeledContent("換羽", value: "60日をこえたら長め")
                }
                .font(.subheadline)
                .listRowBackground(Palette.paper)

                Section("このアプリについて") {
                    Link("プライバシーポリシー", destination: URL(string: "https://ryomasolid.github.io/privacy-buntama.html")!)
                    Link("サポート", destination: URL(string: "https://ryomasolid.github.io/support-buntama.html")!)
                    LabeledContent("バージョン", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                }
                .listRowBackground(Palette.paper)

                Section {
                    Text("記録と写真はこの iPhone の中だけに保存し、外には送りません。表示する注意は飼い主さん向けの目安で、診断ではありません。卵が出ない・ふくらんで動かない・体重がどんどん減るときは、鳥を診られる動物病院へ。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .listRowBackground(Color.clear)
            }
            .scrollContentBackground(.hidden)
            .background(Palette.shell.ignoresSafeArea())
            .navigationTitle("設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { if birds.count > 1 { EditButton() } }
            .sheet(item: $editing) { BirdEditor(bird: $0) }
            .sheet(isPresented: $adding) { BirdEditor(bird: nil) }
            .onChange(of: remind) { _, on in
                Task {
                    if on, !(await Bedtime.ask()) {
                        remind = false
                        denied = true
                    }
                    await Bedtime.schedule()
                }
            }
            .onChange(of: offMin) { _, _ in Task { await Bedtime.schedule() } }
        }
    }

    private func minutes(_ m: Binding<Int>) -> Binding<Date> {
        Binding(get: { Days.at(minutes: m.wrappedValue, on: Date()) }, set: { m.wrappedValue = Days.minutes(of: $0) })
    }
}

/// 1羽を登録する・直す。
struct BirdEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Bird.order) private var birds: [Bird]
    @AppStorage(Current.key) private var current = ""
    let bird: Bird?

    @State private var name = ""
    @State private var color = Plumage.sakura
    @State private var sex = BirdSex.unknown
    @State private var knowsAge = false
    @State private var hatched = Calendar.current.date(byAdding: .year, value: -1, to: Date())!
    @State private var nest = false
    @State private var firstGrams = ""
    @State private var picked: PhotosPickerItem?
    @State private var picture: Data?
    @State private var confirmWipe = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Spacer()
                        PhotosPicker(selection: $picked, matching: .images) {
                            ZStack(alignment: .bottomTrailing) {
                                if let picture, let img = UIImage(data: picture) {
                                    Image(uiImage: img).resizable().scaledToFill().frame(width: 96, height: 96).clipShape(Circle())
                                } else {
                                    BirdFace(color: color, size: 96)
                                }
                                Image(systemName: "camera.circle.fill").font(.title2).foregroundStyle(Palette.beak).background(Circle().fill(.white))
                            }
                        }
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                }
                Section {
                    TextField("名前", text: $name).accessibilityIdentifier("bird-name")
                    Picker("羽の色", selection: $color) {
                        ForEach(Plumage.allCases) { Text($0.label).tag($0) }
                    }
                    Picker("性別", selection: $sex) {
                        ForEach(BirdSex.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Toggle("生まれた日（だいたい）", isOn: $knowsAge)
                    if knowsAge { DatePicker("生まれた日", selection: $hatched, in: ...Date(), displayedComponents: .date) }
                }
                Section {
                    Toggle("つぼ巣・巣箱を入れている", isOn: $nest)
                } footer: {
                    Text("巣があると発情しやすくなります。発情が強いときのヒントに使います。")
                }
                if bird == nil {
                    Section {
                        TextField("いまの体重（g・あとでも）", text: $firstGrams)
                            .keyboardType(.decimalPad)
                            .accessibilityIdentifier("first-grams")
                    } footer: {
                        Text("文鳥のおとなは 24〜30g ほどの子が多いです。")
                    }
                }
                if let bird {
                    Section {
                        Button("この子の記録をすべて消す", role: .destructive) { confirmWipe = true }
                    }
                    .confirmationDialog("\(bird.name)の記録をすべて消しますか？", isPresented: $confirmWipe, titleVisibility: .visible) {
                        Button("消す", role: .destructive) {
                            context.delete(bird)
                            dismiss()
                        }
                    } message: {
                        Text("卵・発情・体重・換羽の記録もすべて消えます。もとに戻せません。")
                    }
                }
            }
            .navigationTitle(bird == nil ? "文鳥を登録" : bird!.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存", action: save).disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear(perform: load)
            .onChange(of: picked) { _, item in
                Task {
                    guard let data = try? await item?.loadTransferable(type: Data.self), let img = UIImage(data: data) else { return }
                    picture = Shrink.jpeg(img)
                }
            }
        }
    }

    private func load() {
        guard let bird else { return }
        name = bird.name
        color = bird.color
        sex = bird.sex
        knowsAge = bird.hatchedOn != nil
        if let h = bird.hatchedOn { hatched = h }
        nest = bird.hasNest
        picture = bird.picture
    }

    private func save() {
        let clean = name.trimmingCharacters(in: .whitespaces)
        let b = bird ?? Bird(name: clean, order: (birds.map(\.order).max() ?? -1) + 1)
        b.name = clean
        b.color = color
        b.sex = sex
        b.hatchedOn = knowsAge ? hatched : nil
        b.hasNest = nest
        b.picture = picture
        if bird == nil {
            context.insert(b)
            if let g = Grams.parse(firstGrams) { context.insert(Scale(grams: g, bird: b)) }
            current = b.uid.uuidString
        }
        dismiss()
    }
}

/// 写真を小さくして JPEG にする。
enum Shrink {
    static func jpeg(_ img: UIImage, side: CGFloat = 600) -> Data? {
        let s = min(1, side / max(img.size.width, img.size.height))
        let size = CGSize(width: img.size.width * s, height: img.size.height * s)
        let out = UIGraphicsImageRenderer(size: size).image { _ in img.draw(in: CGRect(origin: .zero, size: size)) }
        return out.jpegData(compressionQuality: 0.8)
    }
}

/// はじめて開いたとき。
struct Welcome: View {
    @State private var adding = false

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            ZStack(alignment: .bottomTrailing) {
                BirdFace(color: .sakura, size: 140)
                Image(systemName: "oval.portrait.fill").font(.system(size: 38)).foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.15), radius: 3)
            }
            Text("ぶんたま").font(.largeTitle.bold()).foregroundStyle(Palette.ink)
            Text("文鳥の発情と産卵を、明るい時間といっしょに見守るノートです。")
                .font(.body).foregroundStyle(.secondary).multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: 10) {
                Label("おはよう・おやすみで、明るい時間を記録", systemImage: "sun.max")
                Label("発情のサインをタップで残して、強さを見る", systemImage: "heart")
                Label("卵の数・殻・抱卵の日数、産みすぎの注意", systemImage: "oval.portrait")
                Label("体重と換羽のグラフ", systemImage: "scalemass")
            }
            .font(.subheadline).foregroundStyle(Palette.ink)
            Spacer()
            Button { adding = true } label: {
                Text("文鳥を登録する").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("begin")
            Text("記録はこの iPhone の中だけに保存します。会員登録はありません。")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(28)
        .background(Palette.shell.ignoresSafeArea())
        .sheet(isPresented: $adding) { BirdEditor(bird: nil) }
    }
}
