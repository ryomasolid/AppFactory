import PhotosUI
import SwiftData
import SwiftUI

/// 「設定」：うちの子・水換えの日のお知らせ・目安の数字・このアプリについて。
struct SettingsView: View {
    @Query(sort: \Betta.order) private var all: [Betta]
    @AppStorage(ChangeReminder.onKey) private var reminder = false
    @AppStorage(ChangeReminder.minuteKey) private var minute = ChangeReminder.fallback
    @State private var editing: Betta?
    @State private var adding = false
    @State private var denied = false

    var body: some View {
        NavigationStack {
            List {
                Section("うちの子") {
                    ForEach(all) { b in
                        Button { editing = b } label: {
                            HStack(spacing: 12) {
                                BettaFace(betta: b, size: 40)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(b.name).foregroundStyle(Pond.text)
                                    Text(b.summary).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .onMove { from, to in
                        var list = all
                        list.move(fromOffsets: from, toOffset: to)
                        for (i, b) in list.enumerated() { b.order = i }
                    }
                    Button { adding = true } label: { Label("もう1匹ふやす", systemImage: "plus.circle") }
                }
                .listRowBackground(Pond.card)

                Section {
                    Toggle("水換えの日のお知らせ", isOn: $reminder).accessibilityIdentifier("reminder")
                    if reminder {
                        DatePicker("時刻", selection: Binding(
                            get: { Calendar.current.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: Date())! },
                            set: { d in
                                let c = Calendar.current.dateComponents([.hour, .minute], from: d)
                                minute = (c.hour ?? 9) * 60 + (c.minute ?? 0)
                            }), displayedComponents: .hourAndMinute)
                    }
                } footer: {
                    Text(denied
                        ? "通知が許可されていません。iPhone の「設定」→「通知」→「ひれとあわ」で許可してください。"
                        : "容器の水の量から決めた水換えの日に、1匹ずつお知らせします。水をかえると次の日に送りなおします。")
                }
                .listRowBackground(Pond.card)

                Section("目安にしている数字") {
                    LabeledContent("水温", value: "25〜28℃")
                    LabeledContent("水換え", value: "1Lまで2日・3Lまで4日・10Lまで7日")
                    LabeledContent("ごはん", value: "1回2〜3粒・1日\(Feeding.perDay)粒まで")
                    LabeledContent("絶食日", value: "週に1日")
                    LabeledContent("フレアリング", value: "1回5分まで")
                }
                .font(.subheadline)
                .listRowBackground(Pond.card)

                Section("このアプリについて") {
                    Link("プライバシーポリシー", destination: URL(string: "https://ryomasolid.github.io/privacy-hiretoawa.html")!)
                    Link("サポート", destination: URL(string: "https://ryomasolid.github.io/support-hiretoawa.html")!)
                    LabeledContent("バージョン", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                }
                .listRowBackground(Pond.card)

                Section {
                    Text("記録と写真はこの iPhone の中だけに保存し、外には送りません。表示する注意は飼い主さん向けの目安で、診断ではありません。ヒレがとける・うろこが立つ・何日も食べないときは、アクアショップや魚を診られる動物病院に相談してください。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .listRowBackground(Color.clear)
            }
            .scrollContentBackground(.hidden)
            .background(Pond.backdrop.ignoresSafeArea())
            .navigationTitle("設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { if all.count > 1 { EditButton() } }
            .sheet(item: $editing) { BettaForm(betta: $0) }
            .sheet(isPresented: $adding) { BettaForm(betta: nil) }
            .onChange(of: reminder) { _, on in
                Task {
                    if on, !(await ChangeReminder.ask()) {
                        reminder = false
                        denied = true
                    }
                    await ChangeReminder.apply(all)
                }
            }
            .onChange(of: minute) { _, _ in Task { await ChangeReminder.apply(all) } }
        }
    }
}

/// 1匹を登録する・直す。
struct BettaForm: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Betta.order) private var all: [Betta]
    @AppStorage(Focus.key) private var current = ""
    let betta: Betta?

    @State private var name = ""
    @State private var strain = Strain.halfmoon
    @State private var sex = Sex.male
    @State private var liters = "3"
    @State private var heater = true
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
                                    BettaArt(strain: strain, size: 96)
                                }
                                Image(systemName: "camera.circle.fill").font(.title2).foregroundStyle(Pond.water).background(Circle().fill(.white))
                            }
                        }
                        Spacer()
                    }
                }
                .listRowBackground(Color.clear)
                Section {
                    TextField("名前", text: $name).accessibilityIdentifier("betta-name")
                    Picker("品種", selection: $strain) {
                        ForEach(Strain.allCases) { Text($0.label).tag($0) }
                    }
                    Picker("性別", selection: $sex) {
                        ForEach(Sex.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                Section {
                    HStack {
                        Text("水の量")
                        Spacer()
                        TextField("3", text: $liters).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 80)
                            .accessibilityIdentifier("liters")
                        Text("L").foregroundStyle(.secondary)
                    }
                    Toggle("ヒーターあり", isOn: $heater).accessibilityIdentifier("heater")
                } header: {
                    Text("容器")
                } footer: {
                    Text("水の量で水換えの間隔の目安が変わります（1Lまで2日・3Lまで4日・10Lまで7日・それより多いと10日）。")
                }
                if let betta {
                    Section {
                        Button("この子の記録をすべて消す", role: .destructive) { asking = true }
                    }
                    .confirmationDialog("\(betta.name)の記録をすべて消しますか？", isPresented: $asking, titleVisibility: .visible) {
                        Button("消す", role: .destructive) {
                            context.delete(betta)
                            dismiss()
                        }
                    } message: {
                        Text("水換え・水温・ごはん・ひれチェックの記録も消えます。もとに戻せません。")
                    }
                }
            }
            .navigationTitle(betta == nil ? "ベタを登録" : betta!.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存", action: save).disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                guard let betta else { return }
                name = betta.name
                strain = betta.strain
                sex = betta.sex
                liters = betta.liters.formatted(.number.precision(.fractionLength(0...1)).grouping(.never))
                heater = betta.heater
                photo = betta.photo
            }
            .onChange(of: item) { _, it in
                Task {
                    guard let d = try? await it?.loadTransferable(type: Data.self), let ui = UIImage(data: d) else { return }
                    let k = min(1, 640 / max(ui.size.width, ui.size.height))
                    let size = CGSize(width: ui.size.width * k, height: ui.size.height * k)
                    photo = UIGraphicsImageRenderer(size: size).image { _ in ui.draw(in: CGRect(origin: .zero, size: size)) }.jpegData(compressionQuality: 0.8)
                }
            }
        }
    }

    private func save() {
        let b = betta ?? Betta(name: "", order: (all.map(\.order).max() ?? -1) + 1)
        b.name = name.trimmingCharacters(in: .whitespaces)
        b.strain = strain
        b.sex = sex
        if let v = Fmt.num(liters), v > 0, v < 500 { b.liters = v }
        b.heater = heater
        b.photo = photo
        if betta == nil {
            context.insert(b)
            current = b.uid.uuidString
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
            BettaArt(strain: .halfmoon, size: 140)
            Text("ひれとあわ").font(.largeTitle.bold()).foregroundStyle(Pond.text)
            Text("ベタの水換えと水温、ヒレの調子を見守る飼育ノートです。")
                .foregroundStyle(.secondary).multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: 10) {
                Label("容器の大きさから、次の水換えの日", systemImage: "drop")
                Label("水温のグラフ（目安 25〜28℃）", systemImage: "thermometer.medium")
                Label("ヒレのふち・うろこ・泳ぎかたのチェック", systemImage: "eye")
                Label("粒の数と週1の絶食日", systemImage: "circle.grid.2x2")
                Label("フレアリングと泡巣の記録", systemImage: "bubbles.and.sparkles")
            }
            .font(.subheadline).foregroundStyle(Pond.text)
            Spacer()
            Button { adding = true } label: {
                Text("ベタを登録する").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("welcome-add")
            Text("記録はこの iPhone の中だけに保存します。会員登録はありません。").font(.caption).foregroundStyle(.secondary)
        }
        .padding(28)
        .background(Pond.backdrop.ignoresSafeArea())
        .sheet(isPresented: $adding) { BettaForm(betta: nil) }
    }
}
