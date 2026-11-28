import PhotosUI
import SwiftData
import SwiftUI

/// 「金魚・水槽」：水槽ごとの金魚 → 水槽の一覧。
struct FishListView: View {
    @Query(sort: \Goldfish.rank) private var fish: [Goldfish]
    @Query(sort: \Tank.rank) private var tanks: [Tank]
    var watch = Watch()
    @State private var editFish: Goldfish?
    @State private var addFish = false
    @State private var editTank: Tank?
    @State private var addTank = false
    @State private var noteFor: Goldfish?

    var body: some View {
        let _ = watch.tick
        NavigationStack {
            List {
                ForEach(tanks) { t in
                    let mine = fish.filter { $0.tank?.key == t.key }
                    Section {
                        ForEach(mine) { row($0) }
                    } header: {
                        Text("\(t.title)（\(Dosing.amount(t.liters, "L"))）")
                    }
                    .listRowBackground(Ink.sheet)
                }
                let loose = fish.filter { $0.tank == nil }
                if !loose.isEmpty {
                    Section("水槽なし") { ForEach(loose) { row($0) } }.listRowBackground(Ink.sheet)
                }
                Section {
                    Button { addFish = true } label: { Label("金魚をふやす", systemImage: "plus.circle") }
                }
                .listRowBackground(Ink.sheet)

                Section("水槽・バケツ") {
                    ForEach(tanks) { t in
                        Button { editTank = t } label: {
                            HStack {
                                Image(systemName: t.forCare ? "cross.case" : "drop").foregroundStyle(t.forCare ? Ink.koi : Ink.water)
                                Text(t.title).foregroundStyle(Ink.text)
                                Spacer()
                                Text("\(Dosing.amount(t.liters, "L"))・水換え \(t.lastChange.map { Show.ago($0) } ?? "—")")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    Button { addTank = true } label: { Label("水槽をふやす", systemImage: "plus.circle") }
                }
                .listRowBackground(Ink.sheet)
            }
            .scrollContentBackground(.hidden)
            .background(Ink.pond.ignoresSafeArea())
            .navigationTitle("金魚・水槽")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $editFish) { FishEditor(fish: $0) }
            .sheet(isPresented: $addFish) { FishEditor(fish: nil) }
            .sheet(item: $editTank) { TankEditor(tank: $0) }
            .sheet(isPresented: $addTank) { TankEditor(tank: nil) }
            .sheet(item: $noteFor) { SymptomSheet(fish: $0) }
        }
    }

    private func row(_ f: Goldfish) -> some View {
        let notes = (f.notes ?? []).sorted { $0.at > $1.at }
        return VStack(alignment: .leading, spacing: 6) {
            Button { editFish = f } label: {
                HStack(spacing: 12) {
                    FishFace(fish: f, size: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(f.name).font(.headline).foregroundStyle(Ink.text)
                        Text(f.breed.label + (f.openTreatment.map { "・\($0.illness.label)の治療中" } ?? ""))
                            .font(.caption).foregroundStyle(f.openTreatment == nil ? .secondary : Ink.koi)
                    }
                    Spacer()
                }
            }
            .buttonStyle(.plain)
            if let n = notes.first {
                Text("\(Show.date(n.at))：\(n.symptoms.map(\.label).joined(separator: "・"))\(n.memo.isEmpty ? "" : "（\(n.memo)）")")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Button("ようすを記録") { noteFor = f }.font(.caption.bold()).buttonStyle(.bordered)
        }
        .padding(.vertical, 2)
    }
}

/// 金魚を登録する・直す。水槽がなければここで1つ作る。
struct FishEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Tank.rank) private var tanks: [Tank]
    @Query(sort: \Goldfish.rank) private var all: [Goldfish]
    let fish: Goldfish?

    @State private var name = ""
    @State private var breed = Breed.ryukin
    @State private var tankKey: UUID?
    @State private var newTank = "メイン水槽"
    @State private var newLiters = ""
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
                                    FishArt(breed: breed, size: 96)
                                }
                                Image(systemName: "camera.circle.fill").font(.title2).foregroundStyle(Ink.koi).background(Circle().fill(.white))
                            }
                        }
                        Spacer()
                    }
                }
                .listRowBackground(Color.clear)
                Section {
                    TextField("名前", text: $name).accessibilityIdentifier("fish-name")
                    Picker("品種", selection: $breed) {
                        ForEach(Breed.allCases) { Text($0.label).tag($0) }
                    }
                }
                if tanks.isEmpty {
                    Section {
                        TextField("水槽の名前", text: $newTank)
                        HStack {
                            Text("水の量")
                            Spacer()
                            TextField("30", text: $newLiters).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 70)
                                .accessibilityIdentifier("tank-liters")
                            Text("L")
                        }
                    } header: {
                        Text("いる水槽")
                    } footer: {
                        Text("60cm水槽はおよそ57L、45cmは35L、30cmは12Lほどです。")
                    }
                } else {
                    Section {
                        Picker("いる水槽", selection: $tankKey) {
                            Text("なし").tag(UUID?.none)
                            ForEach(tanks) { Text($0.title).tag(Optional($0.key)) }
                        }
                    } footer: {
                        Text("治療のために隔離したら、ここを治療用の容器に変えます。")
                    }
                }
                if let fish {
                    Section {
                        Button("この子の記録をすべて消す", role: .destructive) { asking = true }
                    }
                    .confirmationDialog("\(fish.name)の記録をすべて消しますか？", isPresented: $asking, titleVisibility: .visible) {
                        Button("消す", role: .destructive) {
                            context.delete(fish)
                            dismiss()
                        }
                    } message: {
                        Text("治療とようすの記録も消えます。もとに戻せません。")
                    }
                }
            }
            .navigationTitle(fish == nil ? "金魚を登録" : fish!.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存", action: save).disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let fish {
                    name = fish.name
                    breed = fish.breed
                    tankKey = fish.tank?.key
                    photo = fish.photo
                } else {
                    tankKey = (tanks.first { !$0.forCare } ?? tanks.first)?.key
                }
            }
            .onChange(of: item) { _, it in
                Task {
                    guard let d = try? await it?.loadTransferable(type: Data.self), let ui = UIImage(data: d) else { return }
                    photo = Thumb.jpeg(ui)
                }
            }
        }
    }

    private func save() {
        let f = fish ?? Goldfish(name: "", rank: (all.map(\.rank).max() ?? -1) + 1)
        f.name = name.trimmingCharacters(in: .whitespaces)
        f.breed = breed
        f.photo = photo
        if tanks.isEmpty {
            let t = Tank(title: newTank.isEmpty ? "メイン水槽" : newTank, liters: Dosing.read(newLiters) ?? 30)
            context.insert(t)
            f.tank = t
        } else {
            f.tank = tanks.first { $0.key == tankKey }
        }
        if fish == nil { context.insert(f) }
        dismiss()
    }
}

/// 水槽を登録する・直す。
struct TankEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Tank.rank) private var all: [Tank]
    let tank: Tank?
    @State private var title = ""
    @State private var liters = "30"
    @State private var forCare = false
    @State private var every = 7

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("名前（60cm水槽・治療用バケツなど）", text: $title)
                    HStack {
                        Text("水の量")
                        Spacer()
                        TextField("30", text: $liters).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 70)
                        Text("L")
                    }
                    Toggle("治療用（隔離・薬浴）", isOn: $forCare)
                    Stepper("水換えの目安 \(every)日ごと", value: $every, in: 2...30)
                }
                if let tank {
                    let list = (tank.changes ?? []).sorted { $0.at > $1.at }
                    Section("水換えの記録") {
                        ForEach(list) { c in
                            LabeledContent(Show.date(c.at), value: c.share >= 0.99 ? "全部" : c.share >= 0.5 ? "半分" : c.share >= 0.3 ? "1/3" : "1/4")
                        }
                        .onDelete { idx in idx.map { list[$0] }.forEach { context.delete($0) } }
                    }
                    Section {
                        Button("この水槽を消す", role: .destructive) {
                            context.delete(tank)
                            dismiss()
                        }
                    } footer: {
                        Text("中の金魚は消えず、「水槽なし」になります。")
                    }
                }
            }
            .navigationTitle(tank == nil ? "水槽を登録" : tank!.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let t = tank ?? Tank(title: "", liters: 30, rank: (all.map(\.rank).max() ?? -1) + 1)
                        t.title = title.trimmingCharacters(in: .whitespaces)
                        t.liters = Dosing.read(liters) ?? t.liters
                        t.forCare = forCare
                        t.everyDays = every
                        if tank == nil { context.insert(t) }
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty || (Dosing.read(liters) ?? 0) <= 0)
                }
            }
            .onAppear {
                guard let tank else { return }
                title = tank.title
                liters = Dosing.amount(tank.liters, "")
                forCare = tank.forCare
                every = tank.everyDays
            }
        }
    }
}

enum Thumb {
    static func jpeg(_ ui: UIImage, edge: CGFloat = 640) -> Data? {
        let k = min(1, edge / max(ui.size.width, ui.size.height))
        let size = CGSize(width: ui.size.width * k, height: ui.size.height * k)
        return UIGraphicsImageRenderer(size: size).image { _ in ui.draw(in: CGRect(origin: .zero, size: size)) }.jpegData(compressionQuality: 0.8)
    }
}
