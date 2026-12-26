import SwiftData
import SwiftUI

struct ChoreLine: View {
    let chore: Chore

    var body: some View {
        let left = chore.daysLeft()
        HStack(spacing: 12) {
            Image(systemName: chore.symbol).foregroundStyle(Ink.plum).frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(chore.title).font(.subheadline.bold()).foregroundStyle(Ink.text)
                Text(chore.lastDone.map { "前回 \($0.short)・\(chore.everyDays)日ごと" } ?? "まだ記録なし・\(chore.everyDays)日ごと").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if let left {
                Text(left > 0 ? "あと\(left)日" : left == 0 ? "きょう" : "\(-left)日すぎ").font(.caption.bold())
                    .foregroundStyle(left < 0 ? Ink.red : left <= 3 ? Ink.honey : Color.secondary)
            }
            Button("した") { chore.lastDone = Date() }
                .buttonStyle(.bordered).font(.caption.bold())
                .accessibilityLabel("\(chore.title)をした")
                .accessibilityIdentifier("done-\(chore.position)")
        }
    }
}

/// お世話：くり返す予定。「した」で前回の日が今日になる。
struct ChoreScreen: View {
    let ferret: Ferret
    @Query private var chores: [Chore]
    @State private var editing: Chore?
    @State private var adding = false

    init(ferret: Ferret) {
        self.ferret = ferret
        let id = ferret.id
        _chores = Query(filter: #Predicate<Chore> { $0.ferretID == id }, sort: \.position)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if chores.isEmpty { ContentUnavailableView("お世話の予定がありません", systemImage: "checklist", description: Text("右上の＋から足せます。")) }
                    ForEach(chores) { c in
                        VStack(alignment: .leading, spacing: 8) {
                            ChoreLine(chore: c)
                            Button("日付・間隔をなおす") { editing = c }.font(.caption).padding(.leading, 40)
                        }
                        .slip()
                    }
                    Text("間隔ははじめの目安です。ワクチンや予防薬の時期は、かかりつけの病院の指示に合わせてください。").font(.caption).foregroundStyle(.secondary)
                }
                .padding(16)
            }
            .desk()
            .navigationTitle("\(ferret.name)のお世話")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("お世話を足す", systemImage: "plus") { adding = true } }
            .sheet(item: $editing) { ChoreEditor(ferretID: ferret.id, chore: $0, position: $0.position) }
            .sheet(isPresented: $adding) { ChoreEditor(ferretID: ferret.id, chore: nil, position: (chores.last?.position ?? -1) + 1) }
        }
    }
}

struct ChoreEditor: View {
    let ferretID: UUID
    let chore: Chore?
    let position: Int
    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @State private var title: String
    @State private var every: Int
    @State private var hasLast: Bool
    @State private var last: Date

    init(ferretID: UUID, chore: Chore?, position: Int) {
        self.ferretID = ferretID
        self.chore = chore
        self.position = position
        _title = State(initialValue: chore?.title ?? "")
        _every = State(initialValue: chore?.everyDays ?? 30)
        _hasLast = State(initialValue: chore?.lastDone != nil)
        _last = State(initialValue: chore?.lastDone ?? Date())
    }

    private var clean: String { title.trimmingCharacters(in: .whitespaces) }

    var body: some View {
        NavigationStack {
            Form {
                TextField("名前（シャンプー、薬など）", text: $title)
                Stepper("\(every)日ごと", value: $every, in: 1...730)
                HStack {
                    ForEach([7, 14, 30, 90, 365], id: \.self) { n in
                        Button("\(n)日") { every = n }.buttonStyle(.bordered).font(.caption).frame(maxWidth: .infinity)
                    }
                }
                Toggle("前回の日を入れる", isOn: $hasLast)
                if hasLast { DatePicker("前回", selection: $last, in: ...Date(), displayedComponents: .date) }
                if let chore {
                    Button("このお世話を消す", role: .destructive) {
                        dismiss()
                        ctx.delete(chore)
                        try? ctx.save()
                    }
                }
            }
            .navigationTitle(chore == nil ? "お世話を足す" : "お世話をなおす")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let c = chore ?? Chore(ferretID: ferretID, title: clean, symbol: "checklist", everyDays: every, position: position)
                        if chore == nil { ctx.insert(c) }
                        c.title = clean
                        c.everyDays = every
                        c.lastDone = hasLast ? last : nil
                        try? ctx.save()
                        dismiss()
                    }
                    .disabled(clean.isEmpty)
                }
            }
        }
    }
}
