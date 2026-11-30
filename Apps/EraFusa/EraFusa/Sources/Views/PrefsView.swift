import PhotosUI
import SwiftData
import SwiftUI

/// 「設定」：うちの子・ごはんの日のお知らせ・目安の数字・このアプリについて。
struct PrefsView: View {
    @Query(sort: \Upa.position) private var all: [Upa]
    @AppStorage(FeedAlarm.onKey) private var alarm = false
    @AppStorage(FeedAlarm.minuteKey) private var minute = FeedAlarm.standard
    @State private var editing: Upa?
    @State private var adding = false
    @State private var blocked = false

    var body: some View {
        NavigationStack {
            List {
                Section("うちの子") {
                    ForEach(all) { u in
                        Button { editing = u } label: {
                            HStack(spacing: 12) {
                                UpaFace(upa: u, size: 40)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(u.name).foregroundStyle(Tone.ink)
                                    Text(u.line).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .onMove { from, to in
                        var list = all
                        list.move(fromOffsets: from, toOffset: to)
                        for (i, u) in list.enumerated() { u.position = i }
                    }
                    Button { adding = true } label: { Label("もう1匹ふやす", systemImage: "plus.circle") }
                }
                .listRowBackground(Tone.sheet)

                Section {
                    Toggle("ごはんの日のお知らせ", isOn: $alarm).accessibilityIdentifier("alarm")
                    if alarm {
                        DatePicker("時刻", selection: Binding(
                            get: { Calendar.current.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: Date())! },
                            set: { d in
                                let c = Calendar.current.dateComponents([.hour, .minute], from: d)
                                minute = (c.hour ?? 19) * 60 + (c.minute ?? 0)
                            }), displayedComponents: .hourAndMinute)
                    }
                } footer: {
                    Text(blocked
                        ? "通知が許可されていません。iPhone の「設定」→「通知」→「えらふさ」で許可してください。"
                        : "全長から決めたごはんの日に、1匹ずつお知らせします。ごはんを記録すると次の日に送りなおします。")
                }
                .listRowBackground(Tone.sheet)

                Section("目安にしている数字") {
                    LabeledContent("水温", value: "15〜20℃（22℃で注意）")
                    LabeledContent("ごはん", value: "ちび毎日・わかもの2日・おとな3日")
                    LabeledContent("大きさ", value: "10cm・18cm で区切る")
                    LabeledContent("水換え", value: "週1回・1/3ずつ")
                    LabeledContent("フン取り", value: "毎日")
                }
                .font(.subheadline)
                .listRowBackground(Tone.sheet)

                Section("このアプリについて") {
                    Link("プライバシーポリシー", destination: URL(string: "https://ryomasolid.github.io/privacy-erafusa.html")!)
                    Link("サポート", destination: URL(string: "https://ryomasolid.github.io/support-erafusa.html")!)
                    LabeledContent("バージョン", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                }
                .listRowBackground(Tone.sheet)

                Section {
                    Text("記録と写真はこの iPhone の中だけに保存し、外には送りません。表示する注意は飼い主さん向けの目安で、診断ではありません。エラに白いわたがつく・赤みが出る・何日も食べないときは、両生類を診られる動物病院に相談してください。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .listRowBackground(Color.clear)
            }
            .scrollContentBackground(.hidden)
            .background(Tone.paper.ignoresSafeArea())
            .navigationTitle("設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { if all.count > 1 { EditButton() } }
            .sheet(item: $editing) { UpaForm(upa: $0) }
            .sheet(isPresented: $adding) { UpaForm(upa: nil) }
            .onChange(of: alarm) { _, on in
                Task {
                    if on, !(await FeedAlarm.allow()) {
                        alarm = false
                        blocked = true
                    }
                    await FeedAlarm.plan(all)
                }
            }
            .onChange(of: minute) { _, _ in Task { await FeedAlarm.plan(all) } }
        }
    }
}

/// 1匹を登録する・直す。
struct UpaForm: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Upa.position) private var all: [Upa]
    @AppStorage(Pick.key) private var chosen = ""
    let upa: Upa?

    @State private var name = ""
    @State private var morph = Morph.leucistic
    @State private var length = "15"
    @State private var floor = Floor.bare
    @State private var cooler = false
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
                                    UpaArt(morph: morph, size: 96)
                                }
                                Image(systemName: "camera.circle.fill").font(.title2).foregroundStyle(Tone.gill).background(Circle().fill(.white))
                            }
                        }
                        Spacer()
                    }
                }
                .listRowBackground(Color.clear)
                Section {
                    TextField("名前", text: $name).accessibilityIdentifier("upa-name")
                    Picker("色", selection: $morph) {
                        ForEach(Morph.allCases) { Text($0.label).tag($0) }
                    }
                    HStack {
                        Text("全長")
                        Spacer()
                        TextField("15", text: $length).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 80)
                            .accessibilityIdentifier("upa-length")
                        Text("cm").foregroundStyle(.secondary)
                    }
                } footer: {
                    Text("全長でごはんの間隔の目安が変わります（10cm未満は毎日・18cmまで2日・それより大きいと3日に1回）。")
                }
                Section("水槽") {
                    Picker("底", selection: $floor) {
                        ForEach(Floor.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Toggle("冷却ファン・クーラーあり", isOn: $cooler).accessibilityIdentifier("cooler")
                }
                if let upa {
                    Section {
                        Button("この子の記録をすべて消す", role: .destructive) { confirming = true }
                    }
                    .confirmationDialog("\(upa.name)の記録をすべて消しますか？", isPresented: $confirming, titleVisibility: .visible) {
                        Button("消す", role: .destructive) {
                            context.delete(upa)
                            dismiss()
                        }
                    } message: {
                        Text("水温・ごはん・水換え・エラのチェック・全長の記録も消えます。もとに戻せません。")
                    }
                }
            }
            .navigationTitle(upa == nil ? "ウーパールーパーを登録" : upa!.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存", action: save).disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                guard let upa else { return }
                name = upa.name
                morph = upa.morph
                length = upa.firstLength.formatted(.number.precision(.fractionLength(0...1)).grouping(.never))
                floor = upa.floor
                cooler = upa.cooler
                photo = upa.photo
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
        let u = upa ?? Upa(name: "", position: (all.map(\.position).max() ?? -1) + 1)
        u.name = name.trimmingCharacters(in: .whitespaces)
        u.morph = morph
        if let v = Show.number(length), v >= 1, v <= 40 { u.firstLength = v }
        u.floor = floor
        u.cooler = cooler
        u.photo = photo
        if upa == nil {
            context.insert(u)
            chosen = u.uid.uuidString
        }
        dismiss()
    }
}

/// はじめて開いたとき。
struct Hello: View {
    @State private var adding = false

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            UpaArt(morph: .leucistic, size: 140)
            Text("えらふさ").font(.largeTitle.bold()).foregroundStyle(Tone.ink)
            Text("ウーパールーパーの水温とエラ、ごはんを見守る飼育ノートです。")
                .foregroundStyle(.secondary).multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: 10) {
                Label("水温のグラフ（目安 15〜20℃・夏の暑さに注意）", systemImage: "thermometer.snowflake")
                Label("エラ・からだ・ようすのチェック", systemImage: "eye")
                Label("全長から次のごはんの日", systemImage: "fork.knife")
                Label("週1の水換えと毎日のフン取り", systemImage: "drop.triangle")
                Label("全長の成長グラフ", systemImage: "chart.line.uptrend.xyaxis")
            }
            .font(.subheadline).foregroundStyle(Tone.ink)
            Spacer()
            Button { adding = true } label: {
                Text("ウーパールーパーを登録する").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("hello-add")
            Text("記録はこの iPhone の中だけに保存します。会員登録はありません。").font(.caption).foregroundStyle(.secondary)
        }
        .padding(28)
        .background(Tone.paper.ignoresSafeArea())
        .sheet(isPresented: $adding) { UpaForm(upa: nil) }
    }
}
