import SwiftData
import SwiftUI

/// 1日1ページを書く・なおす。日付を変えると、その日のページを読みこむ。
struct PageEditor: View {
    let ferret: Ferret
    @State var date: Date
    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss

    @State private var grams = ""
    @State private var meal: Meal?
    @State private var poop: Poop?
    @State private var pee: Pee?
    @State private var energy: Energy?
    @State private var gagging = false
    @State private var play = 0
    @State private var memo = ""
    @State private var photo: Data?
    @State private var checkedFur = false
    @State private var fur = FurMap()
    @State private var badWeight = false
    @State private var loaded = false
    /// 読みこんだときの内容。いまの内容と違えば書きかけ。
    @State private var original = Draft()
    /// 書きかけのまま、すでにページのある日へ移ろうとした。
    @State private var asking: Move?
    @State private var returning = false
    @FocusState private var typing: Bool

    struct Draft: Equatable {
        var grams = "", meal: Meal?, poop: Poop?, pee: Pee?, energy: Energy?
        var gagging = false, play = 0, memo = "", photo: Data?, checkedFur = false
        var fur = FurMap()
        var isBlank: Bool { self == Draft(fur: fur) }
    }

    struct Move { let from: Date, to: Date }

    private var draft: Draft {
        Draft(grams: grams, meal: meal, poop: poop, pee: pee, energy: energy, gagging: gagging, play: play, memo: memo, photo: photo, checkedFur: checkedFur, fur: fur)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    DatePicker("日付", selection: $date, in: ...Date(), displayedComponents: .date).slip()
                    photoCard
                    VStack(alignment: .leading, spacing: 8) {
                        Heading(text: "ひとこと", symbol: "pencil")
                        TextField("きょうはどんな日でしたか？", text: $memo, axis: .vertical).lineLimit(3...8).focused($typing)
                            .accessibilityIdentifier("page-memo")
                    }
                    .slip()
                    VStack(alignment: .leading, spacing: 12) {
                        Heading(text: "体調", symbol: "heart.text.square.fill")
                        HStack {
                            Text("体重").foregroundStyle(Ink.text)
                            Spacer()
                            TextField("量った日だけ", text: $grams).keyboardType(.decimalPad).multilineTextAlignment(.trailing).focused($typing).frame(width: 130)
                                .accessibilityIdentifier("page-grams")
                            Text("g").foregroundStyle(.secondary)
                        }
                        WordRow(title: "ごはん", choice: $meal, tag: "meal")
                        WordRow(title: "うんち", choice: $poop, tag: "poop")
                        WordRow(title: "おしっこ", choice: $pee, tag: "pee")
                        WordRow(title: "元気", choice: $energy, tag: "energy")
                        Toggle("吐いた・口をしきりにかく", isOn: $gagging).font(.subheadline)
                        Stepper("ケージの外で遊んだ \(Phrase.minutes(play))", value: $play, in: 0...1440, step: 10).font(.subheadline)
                    }
                    .slip()
                    VStack(alignment: .leading, spacing: 10) {
                        Toggle(isOn: $checkedFur) { Heading(text: "毛の地図", symbol: "sparkles") }.accessibilityIdentifier("page-fur")
                        if checkedFur {
                            FurCanvas(map: $fur)
                            Text("さわるたびに「うすい」「はげている」に変わります。月に1〜2回で十分です。").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .slip()
                }
                .padding(16)
            }
            .scrollDismissesKeyboard(.interactively)
            .desk()
            .navigationTitle("\(ferret.name)のページ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("保存") { save() }.accessibilityIdentifier("page-save") }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("閉じる") { typing = false }
                }
            }
            .alert("体重をたしかめてください", isPresented: $badWeight) {} message: { Text("50〜5000g の数字で入れてください。") }
            .onAppear { if !loaded { load(); loaded = true } }
            .onChange(of: date) { old, new in if old.midnight != new.midnight { moved(from: old, to: new) } }
            .alert("書きかけの内容があります", isPresented: Binding(get: { asking != nil }, set: { if !$0 { asking = nil } }), presenting: asking) { m in
                Button("捨てて開く", role: .destructive) { load() }
                Button("もどる", role: .cancel) {
                    returning = true
                    date = m.from
                }
            } message: { m in Text("捨てて、\(m.to.short)のページを開きますか？") }
            .interactiveDismissDisabled(draft != original)
        }
    }

    private var photoCard: some View {
        VStack(spacing: 10) {
            if let photo, let ui = UIImage(data: photo) {
                Image(uiImage: ui).resizable().scaledToFit().frame(maxHeight: 260).clipShape(RoundedRectangle(cornerRadius: 10))
                HStack {
                    PhotoPick(data: $photo) { Label("えらびなおす", systemImage: "photo") }
                    Spacer()
                    Button("はずす", systemImage: "trash", role: .destructive) { self.photo = nil }
                }
                .font(.subheadline)
            } else {
                PhotoPick(data: $photo) {
                    Label("写真をはる", systemImage: "photo").frame(maxWidth: .infinity, minHeight: 90)
                        .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(Ink.plum.opacity(0.4), style: StrokeStyle(lineWidth: 1.5, dash: [6, 5])) }
                }
            }
        }
        .slip()
    }

    /// 新しく書きはじめた内容は、空いている日へならそのまま持っていく。
    private func moved(from old: Date, to new: Date) {
        if returning { returning = false; return }
        guard draft != original else { return load() }
        if original.isBlank, stored(new) == nil { return }
        asking = Move(from: old, to: new)
    }

    private func stored(_ date: Date) -> DiaryPage? {
        let id = ferret.id, day = date.midnight
        return try? ctx.fetch(FetchDescriptor<DiaryPage>(predicate: #Predicate { $0.ferretID == id && $0.day == day })).first
    }

    private func load() {
        let day = date.midnight
        let p = stored(date)
        grams = p?.grams.map { $0.formatted(.number.precision(.fractionLength(0...1)).grouping(.never)) } ?? ""
        meal = p?.meal
        poop = p?.poop
        pee = p?.pee
        energy = p?.energy
        gagging = p?.gagging ?? false
        play = p?.playMinutes ?? 0
        memo = p?.memo ?? ""
        photo = p?.photo
        checkedFur = p?.fur != nil
        // はじめてつける日は、前回の地図から始める。
        fur = p?.fur ?? lastFur(before: day)
        original = draft
    }

    private func lastFur(before day: Date) -> FurMap {
        let id = ferret.id
        var q = FetchDescriptor<DiaryPage>(predicate: #Predicate { $0.ferretID == id && $0.day < day && $0.furRaw != nil }, sortBy: [SortDescriptor(\.day, order: .reverse)])
        q.fetchLimit = 1
        return (try? ctx.fetch(q).first?.fur) ?? FurMap()
    }

    private func save() {
        var weight: Double?
        if !grams.trimmingCharacters(in: .whitespaces).isEmpty {
            guard let v = Phrase.number(grams), (50...5000).contains(v) else { badWeight = true; return }
            weight = v
        }
        let p = ctx.page(for: ferret.id, on: date)
        p.grams = weight
        p.meal = meal
        p.poop = poop
        p.pee = pee
        p.energy = energy
        p.gagging = gagging
        p.playMinutes = play
        p.memo = memo.trimmingCharacters(in: .whitespacesAndNewlines)
        p.photo = photo
        p.fur = checkedFur ? fur : nil
        if p.isBlank { ctx.delete(p) }
        try? ctx.save()
        dismiss()
    }
}

/// ふらつきの記録。先に「いますぐ病院」の目安を出す。
struct WobbleEditor: View {
    let ferret: Ferret
    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @State private var at = Date()
    @State private var signs: Set<WobbleSign> = []
    @State private var knowsMeal = false
    @State private var hours = 3
    @State private var seconds = 30
    @State private var note = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Label("けいれん・意識がないときは、口に物を入れず、すぐに病院へ連絡してください。", systemImage: "cross.case.fill")
                        .font(.subheadline).foregroundStyle(Ink.red)
                }
                Section("どんなようす？") {
                    ForEach(WobbleSign.allCases) { s in
                        Button { signs.formSymmetricDifference([s]) } label: {
                            HStack {
                                Text(s.label).foregroundStyle(Ink.text)
                                Spacer()
                                if signs.contains(s) { Image(systemName: "checkmark.circle.fill").foregroundStyle(Ink.level(s.level)) }
                            }
                            .contentShape(Rectangle())
                        }
                        .accessibilityAddTraits(signs.contains(s) ? .isSelected : [])
                        .accessibilityIdentifier("sign-\(s.rawValue)")
                    }
                }
                Section("いつ・どのくらい") {
                    DatePicker("時刻", selection: $at, in: ...Date())
                    Picker("つづいた長さ", selection: $seconds) {
                        ForEach([10, 30, 60, 180, 300, 600, 1800], id: \.self) { Text(Self.length($0)).tag($0) }
                    }
                    Toggle("最後のごはんの時刻がわかる", isOn: $knowsMeal)
                    if knowsMeal { Stepper("ごはんから約\(hours)時間", value: $hours, in: 0...24) }
                }
                Section("メモ") { TextField("直前にしていたこと、おさまり方など", text: $note, axis: .vertical).lineLimit(2...6) }
            }
            .navigationTitle("ふらつきの記録")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        ctx.insert(Wobble(ferretID: ferret.id, at: at, signs: signs, hoursSinceMeal: knowsMeal ? hours : nil, seconds: seconds, note: note))
                        try? ctx.save()
                        dismiss()
                    }
                    .disabled(signs.isEmpty)
                    .accessibilityIdentifier("wobble-save")
                }
            }
        }
    }

    static func length(_ s: Int) -> String {
        s < 60 ? "\(s)秒くらい" : s >= 1800 ? "30分以上" : "\(s / 60)分くらい"
    }
}
