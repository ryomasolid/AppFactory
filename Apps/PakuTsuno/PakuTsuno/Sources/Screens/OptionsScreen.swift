import PhotosUI
import SwiftData
import SwiftUI

/// 「設定」：うちの子・ごはんの日のお知らせ・目安の数字・このアプリについて。
struct OptionsScreen: View {
    @Query(sort: \Frog.slot) private var frogs: [Frog]
    @AppStorage(MealBell.onKey) private var bell = false
    @AppStorage(MealBell.minuteKey) private var minute = MealBell.fallback
    @State private var editing: Frog?
    @State private var adding = false
    @State private var blocked = false

    var body: some View {
        NavigationStack {
            List {
                Section("うちの子") {
                    ForEach(frogs) { f in
                        Button { editing = f } label: {
                            HStack(spacing: 12) {
                                FrogFace(frog: f, size: 40)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(f.name).foregroundStyle(Swatch.ink)
                                    Text("\(f.line.label)・\(f.bedding.label)").font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .onMove { from, to in
                        var list = frogs
                        list.move(fromOffsets: from, toOffset: to)
                        for (i, f) in list.enumerated() { f.slot = i }
                    }
                    Button { adding = true } label: { Label("もう1匹ふやす", systemImage: "plus.circle") }
                }
                .listRowBackground(Swatch.panel)

                Section {
                    Toggle("ごはんの日のお知らせ", isOn: $bell).accessibilityIdentifier("bell")
                    if bell {
                        DatePicker("時刻", selection: Binding(
                            get: { Calendar.current.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: Date())! },
                            set: { d in
                                let c = Calendar.current.dateComponents([.hour, .minute], from: d)
                                minute = (c.hour ?? 21) * 60 + (c.minute ?? 0)
                            }), displayedComponents: .hourAndMinute)
                    }
                } footer: {
                    Text(blocked
                        ? "通知が許可されていません。iPhone の「設定」→「通知」→「ぱくつの」で許可してください。"
                        : "体重から決めたごはんの日に、1匹ずつお知らせします。休眠中の子には送りません。")
                }
                .listRowBackground(Swatch.panel)

                Section("目安にしている数字") {
                    LabeledContent("温度", value: "25〜28℃")
                    LabeledContent("ごはん", value: "ベビー2日・ヤング4日・アダルト7日")
                    LabeledContent("体重の区切り", value: "15g・100g")
                    LabeledContent("床材の水換え", value: "水だけ毎日・水苔3日・ソイル7日")
                    LabeledContent("体重の減り", value: "1か月で1割は注意・2割は危険")
                }
                .font(.subheadline)
                .listRowBackground(Swatch.panel)

                Section("このアプリについて") {
                    Link("プライバシーポリシー", destination: URL(string: "https://ryomasolid.github.io/privacy-pakutsuno.html")!)
                    Link("サポート", destination: URL(string: "https://ryomasolid.github.io/support-pakutsuno.html")!)
                    LabeledContent("バージョン", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                }
                .listRowBackground(Swatch.panel)

                Section {
                    Text("記録と写真はこの iPhone の中だけに保存し、外には送りません。表示する注意は飼い主さん向けの目安で、診断ではありません。吐き戻しや体重の減りがつづくときは、両生類を診られる動物病院に相談してください。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .listRowBackground(Color.clear)
            }
            .scrollContentBackground(.hidden)
            .background(Swatch.ground.ignoresSafeArea())
            .navigationTitle("設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { if frogs.count > 1 { EditButton() } }
            .sheet(item: $editing) { FrogForm(frog: $0) }
            .sheet(isPresented: $adding) { FrogForm(frog: nil) }
            .onChange(of: bell) { _, on in
                Task {
                    if on, !(await MealBell.request()) {
                        bell = false
                        blocked = true
                    }
                    await MealBell.plan(frogs)
                }
            }
            .onChange(of: minute) { _, _ in Task { await MealBell.plan(frogs) } }
        }
    }
}

/// 1匹を登録する・直す。体重は登録のときに入れておくと、すぐごはんの間隔がわかる。
struct FrogForm: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Frog.slot) private var frogs: [Frog]
    @AppStorage(Focus.key) private var focus = ""
    let frog: Frog?

    @State private var name = ""
    @State private var line = Line.bell
    @State private var bedding = Bedding.moss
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
                                    FrogArt(line: line, size: 96)
                                }
                                Image(systemName: "camera.circle.fill").font(.title2).foregroundStyle(Swatch.leaf).background(Circle().fill(.white))
                            }
                        }
                        Spacer()
                    }
                }
                .listRowBackground(Color.clear)
                Section {
                    TextField("名前", text: $name).accessibilityIdentifier("frog-name")
                    Picker("品種", selection: $line) {
                        ForEach(Line.allCases) { Text($0.label).tag($0) }
                    }
                    Picker("床材", selection: $bedding) {
                        ForEach(Bedding.allCases) { Text($0.label).tag($0) }
                    }
                    if frog == nil {
                        HStack {
                            Text("いまの体重")
                            Spacer()
                            TextField("任意", text: $grams).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 80)
                                .accessibilityIdentifier("frog-grams")
                            Text("g").foregroundStyle(.secondary)
                        }
                    }
                } footer: {
                    Text("床材で水換えの間隔が、体重でごはんの間隔が変わります。")
                }
                if let frog {
                    Section {
                        Button("この子の記録をすべて消す", role: .destructive) { asking = true }
                    }
                    .confirmationDialog("\(frog.name)の記録をすべて消しますか？", isPresented: $asking, titleVisibility: .visible) {
                        Button("消す", role: .destructive) {
                            context.delete(frog)
                            dismiss()
                        }
                    } message: {
                        Text("ごはん・体重・床材・温度・脱皮・休眠の記録も消えます。もとに戻せません。")
                    }
                }
            }
            .navigationTitle(frog == nil ? "ツノガエルを登録" : frog!.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存", action: save).disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                guard let frog else { return }
                name = frog.name
                line = frog.line
                bedding = frog.bedding
                photo = frog.photo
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
        let f = frog ?? Frog(name: "", slot: (frogs.map(\.slot).max() ?? -1) + 1)
        f.name = name.trimmingCharacters(in: .whitespaces)
        f.line = line
        f.bedding = bedding
        f.photo = photo
        if frog == nil {
            context.insert(f)
            if let g = Fmt.read(grams), g > 0, g < 2000 { context.insert(WeighRec(grams: g, frog: f)) }
            focus = f.tag.uuidString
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
            FrogArt(line: .bell, size: 140)
            Text("ぱくつの").font(.largeTitle.bold()).foregroundStyle(Swatch.ink)
            Text("ツノガエルのごはんと体重、床材の水換えを見守る飼育ノートです。")
                .foregroundStyle(.secondary).multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: 10) {
                Label("体重から、次のごはんの日", systemImage: "fork.knife")
                Label("食べた・食べない・吐き戻しの記録", systemImage: "checklist")
                Label("体重のグラフと1か月の変化", systemImage: "scalemass")
                Label("床材ごとの水換えの間隔と温度", systemImage: "drop.circle")
                Label("脱皮と休眠（繭）の記録", systemImage: "moon.zzz")
            }
            .font(.subheadline).foregroundStyle(Swatch.ink)
            Spacer()
            Button { adding = true } label: {
                Text("ツノガエルを登録する").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("intro-add")
            Text("記録はこの iPhone の中だけに保存します。会員登録はありません。").font(.caption).foregroundStyle(.secondary)
        }
        .padding(28)
        .background(Swatch.ground.ignoresSafeArea())
        .sheet(isPresented: $adding) { FrogForm(frog: nil) }
    }
}
