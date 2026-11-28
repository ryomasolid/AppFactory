import SwiftData
import SwiftUI

/// きょう（またはその日）の明るくした・暗くした時刻を直す。
struct LightSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    let log: LightLog
    @State private var on = Date()
    @State private var off = Date()
    @State private var hasOn = true
    @State private var hasOff = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("明るくした", isOn: $hasOn)
                    if hasOn { DatePicker("時刻", selection: $on, displayedComponents: .hourAndMinute) }
                    Toggle("暗くした（カバーをかけた）", isOn: $hasOff)
                    if hasOff { DatePicker("時刻", selection: $off, displayedComponents: .hourAndMinute) }
                } header: {
                    Text(Fmt.day(log.day))
                } footer: {
                    Text("日をまたいで暗くしたときも、その日のぶんとして数えます。")
                }
                Section {
                    Button("この日の記録を消す", role: .destructive) {
                        context.delete(log)
                        dismiss()
                    }
                }
            }
            .navigationTitle("明るい時間")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        log.onAt = hasOn ? same(day: log.day, time: on) : nil
                        log.offAt = hasOff ? same(day: log.day, time: off) : nil
                        dismiss()
                    }
                }
            }
            .onAppear {
                hasOn = log.onAt != nil
                hasOff = log.offAt != nil
                on = log.onAt ?? Days.at(minutes: Schedule.plan.on, on: log.day)
                off = log.offAt ?? Days.at(minutes: Schedule.plan.off, on: log.day)
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func same(day: Date, time: Date) -> Date { Days.at(minutes: Days.minutes(of: time), on: day) }
}

/// 卵1個を記録する・直す。
struct EggSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    let bird: Bird
    let egg: Egg?
    @State private var at = Date()
    @State private var shell = Shell.good
    @State private var note = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("産んだ日時", selection: $at, in: ...Date())
                    Picker("殻", selection: $shell) {
                        ForEach(Shell.allCases) { Text($0.label).tag($0) }
                    }
                    .accessibilityIdentifier("egg-shell")
                    TextField("メモ（どこに産んだ・ようすなど）", text: $note, axis: .vertical)
                } footer: {
                    Text("殻がやわらかい・形がへんな卵はカルシウム不足のサイン。いきんでいるのに出ない、床でうずくまるときは急いで病院へ。")
                }
                if let egg {
                    Section {
                        Button("この卵の記録を消す", role: .destructive) {
                            context.delete(egg)
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle(egg == nil ? "卵を産んだ" : "卵の記録")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        if let egg {
                            egg.at = at
                            egg.shell = shell
                            egg.note = note
                        } else {
                            context.insert(Egg(at: at, shell: shell, note: note, bird: bird))
                        }
                        dismiss()
                    }
                }
            }
            .onAppear {
                if let egg {
                    at = egg.at
                    shell = egg.shell
                    note = egg.note
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

/// 換羽・抱卵の「はじまり〜おわり」を直す。
struct SpanSheet: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    @Binding var from: Date
    @Binding var until: Date?
    let remove: () -> Void
    @State private var a = Date()
    @State private var b = Date()
    @State private var closed = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("はじまり", selection: $a, in: ...Date(), displayedComponents: .date)
                    Toggle("終わった", isOn: $closed)
                    if closed { DatePicker("おわり", selection: $b, in: a...Date(), displayedComponents: .date) }
                }
                Section {
                    Button("この記録を消す", role: .destructive) {
                        remove()
                        dismiss()
                    }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        from = a
                        until = closed ? max(a, b) : nil
                        dismiss()
                    }
                }
            }
            .onAppear {
                a = from
                b = until ?? Date()
                closed = until != nil
            }
        }
        .presentationDetents([.medium])
    }
}
