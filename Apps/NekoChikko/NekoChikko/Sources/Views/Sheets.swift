import SwiftData
import SwiftUI

/// トイレ1回をくわしく（大きさ・血・力み・トイレ以外・時刻）。
struct VisitSheet: View {
    let cat: Cat
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var deposit: Deposit
    @State private var at = Date()
    @State private var blood = false
    @State private var straining = false
    @State private var outside = false
    @State private var memo = ""

    init(cat: Cat, deposit: Deposit) {
        self.cat = cat
        _deposit = State(initialValue: deposit)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(deposit.isPee ? "おしっこの大きさ" : "うんちのようす") {
                    Picker("", selection: $deposit) {
                        ForEach(Deposit.allCases.filter { $0.isPee == deposit.isPee }) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
                Section("気づいたこと") {
                    Toggle(deposit.isPee ? "赤い・ピンクの色がついている" : "血がまじっている", isOn: $blood)
                        .accessibilityIdentifier("flag-blood")
                    if deposit.isPee {
                        Toggle("何度も力むのに少ししか出ない", isOn: $straining)
                            .accessibilityIdentifier("flag-strain")
                    }
                    Toggle("トイレ以外の場所でした", isOn: $outside)
                }
                Section {
                    DatePicker("時刻", selection: $at, in: ...Date())
                    TextField("メモ", text: $memo, axis: .vertical)
                }
                if deposit.isPee, straining, cat.sex == .male {
                    Section {
                        FlagCard(flag: Flag(urgency: .vet, title: "オスで出ないときは急いで", advice: "尿道がつまると半日〜1日で命にかかわります。保存したら、すぐ動物病院に連絡を。"))
                            .listRowInsets(EdgeInsets(top: 6, leading: 8, bottom: 6, trailing: 8))
                    }
                }
            }
            .navigationTitle(deposit.isPee ? "おしっこ" : "うんち")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let v = ToiletVisit(at: at, deposit: deposit, cat: cat)
                        v.blood = blood
                        v.straining = straining
                        v.outside = outside
                        v.memo = memo
                        context.insert(v)
                        Task { await Reminder.refresh(context) }
                        dismiss()
                    }
                }
            }
        }
    }
}

/// 吐いたとき。
struct VomitSheet: View {
    let cat: Cat
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var kind = Vomit.hairball
    @State private var at = Date()
    @State private var memo = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("吐いたもの") {
                    Picker("", selection: $kind) {
                        ForEach(Vomit.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
                Section {
                    DatePicker("時刻", selection: $at, in: ...Date())
                    TextField("メモ（ごはんのすぐあと など）", text: $memo, axis: .vertical)
                }
            }
            .navigationTitle("吐いた")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let t = Throwup(at: at, kind: kind, cat: cat)
                        t.memo = memo
                        context.insert(t)
                        dismiss()
                    }
                }
            }
        }
    }
}
