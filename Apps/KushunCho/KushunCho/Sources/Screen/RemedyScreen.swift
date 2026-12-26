import SwiftData
import SwiftUI

struct RemedyScreen: View {
    var today: Int
    @Query(sort: \Remedy.made) private var remedies: [Remedy]
    @State private var adding = false
    @State private var editing: Remedy?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if remedies.isEmpty {
                        ContentUnavailableView("くすりを登録しましょう", systemImage: "pills",
                                               description: Text("飲み薬・点鼻薬・目薬・舌下の薬。使った日と残りの日数がわかります。"))
                            .padding(.top, 40)
                    }
                    ForEach(remedies.filter { !$0.resting } + remedies.filter(\.resting)) { r in card(r) }
                    Button { adding = true } label: { Label("くすりを追加", systemImage: "plus").frame(maxWidth: .infinity).padding(.vertical, 6) }
                        .buttonStyle(.borderedProminent)
                        .accessibilityIdentifier("remedy-add")
                    Text("使う量や回数は、医師・薬剤師の指示や説明書にしたがってください。").font(.caption).foregroundStyle(.secondary)
                }
                .padding(16)
            }
            .background(Hue.paper.ignoresSafeArea())
            .navigationTitle("くすり")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $adding) { RemedySheet(remedy: nil) }
            .sheet(item: $editing) { RemedySheet(remedy: $0) }
        }
    }

    private func card(_ r: Remedy) -> some View {
        Sheetlet(title: nil) {
            HStack {
                Image(systemName: r.form.symbol).foregroundStyle(Hue.sea)
                VStack(alignment: .leading) {
                    Text(r.name).font(.headline)
                    Text("\(r.form.title)・1日\(r.perDay)回" + (r.resting ? "・お休み中" : "")).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button("編集") { editing = r }.font(.subheadline)
            }
            // 2週間ぶんの使った回数。
            HStack(spacing: 4) {
                ForEach(0..<14) { i in
                    let k = Ymd.add(today, i - 13)
                    let n = r.count(on: k)
                    VStack(spacing: 3) {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(n == 0 ? Hue.faint : Hue.sea.opacity(n >= r.perDay ? 1 : 0.45)).frame(height: 24)
                        Text("\(k % 100)").font(.system(size: 9)).foregroundStyle(.secondary)
                    }
                    .accessibilityElement()
                    .accessibilityLabel("\(Ymd.long(k)) \(n)回")
                }
            }
            if let left = r.left, let d = r.daysLeft {
                HStack {
                    Text("残り \(left)回分").font(.subheadline)
                    Spacer()
                    Text("あと約\(d)日").font(.subheadline.bold()).foregroundStyle(d <= 7 ? Hue.blush : .primary)
                }
            }
        }
        .opacity(r.resting ? 0.6 : 1)
    }
}

struct RemedySheet: View {
    var remedy: Remedy?
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var form = Form.pill
    @State private var perDay = 1
    @State private var constrictor = false
    @State private var counts = false
    @State private var stock = ""
    @State private var firstStock = ""
    @State private var bell = false
    @State private var minutes = 480
    @State private var resting = false
    @State private var asking = false

    var body: some View {
        NavigationStack {
            SwiftUI.Form {
                Section {
                    TextField("くすりの名前", text: $name).accessibilityIdentifier("remedy-name")
                    Picker("種類", selection: $form) { ForEach(KushunCho.Form.allCases) { Text($0.title).tag($0) } }
                    Stepper("1日 \(perDay)回", value: $perDay, in: 1...6)
                }
                if form == .nasal {
                    Section {
                        Toggle("血管収縮剤が入っている", isOn: $constrictor)
                    } footer: {
                        Text("市販の点鼻薬に多い成分です（ナファゾリン、オキシメタゾリンなど）。1週間つづけて使うとお知らせします。箱や説明書で確かめてください。")
                    }
                }
                Section {
                    Toggle("残りを数える", isOn: $counts)
                    if counts {
                        HStack {
                            Text("いまの残り")
                            TextField("28", text: $stock).keyboardType(.numberPad).multilineTextAlignment(.trailing).accessibilityIdentifier("remedy-stock")
                            Text("回分")
                        }
                    }
                } footer: {
                    Text("使った記録をつけるたびに1回分ずつへり、残り1週間でお知らせします。")
                }
                Section {
                    Toggle("毎日お知らせ", isOn: $bell)
                    if bell { DatePicker("時刻", selection: Clock.binding($minutes), displayedComponents: .hourAndMinute) }
                }
                if let remedy {
                    Section {
                        Toggle("いまはお休み", isOn: $resting)
                        Button("このくすりを消す", role: .destructive) { asking = true }
                            .confirmationDialog("\(remedy.name)を消しますか？", isPresented: $asking, titleVisibility: .visible) {
                                Button("記録ごと消す", role: .destructive) {
                                    context.delete(remedy)
                                    try? context.save()
                                    dismiss()
                                }
                            } message: { Text("使った記録も消えます。使わなくなっただけなら「いまはお休み」がおすすめです。") }
                    }
                }
            }
            .navigationTitle(remedy == nil ? "くすりを追加" : "くすりの編集")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存", action: save).disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear(perform: load)
            .onChange(of: bell) { _, on in
                if on { Task { if await !Bells.ask() { bell = false } } }
            }
        }
    }

    private func load() {
        guard let r = remedy else { return }
        name = r.name
        form = r.form
        perDay = r.perDay
        constrictor = r.constrictor
        counts = r.stock >= 0
        stock = r.left.map(String.init) ?? ""
        firstStock = stock
        bell = r.bell
        minutes = r.bellMinutes
        resting = r.resting
    }

    private func save() {
        let r = remedy ?? Remedy(name: "", form: form, perDay: perDay)
        r.name = name.trimmingCharacters(in: .whitespaces)
        r.formRaw = form.rawValue
        r.perDay = perDay
        r.constrictor = form == .nasal && constrictor
        if !counts {
            r.stock = -1
        } else if stock != firstStock || r.stock < 0 {
            // 数を直したときだけ、そこから数えなおす。
            r.stock = min(9999, Int(stock) ?? 0)
            r.stockAt = Date()
        }
        r.bell = bell
        r.bellMinutes = minutes
        r.resting = resting
        if remedy == nil { context.insert(r) }
        try? context.save()
        dismiss()
    }
}
