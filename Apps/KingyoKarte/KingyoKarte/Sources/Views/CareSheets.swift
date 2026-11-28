import SwiftData
import SwiftUI

/// 気になるようすを残す。考えられる病気と、治療の入り口を出す。
struct SymptomSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Goldfish.rank) private var all: [Goldfish]
    let fish: Goldfish?
    @State private var pickKey: UUID?
    private var pick: Goldfish? { all.first { $0.key == pickKey } }
    @State private var chosen: [Symptom] = []
    @State private var memo = ""
    @State private var startWith: Illness?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("金魚", selection: $pickKey) {
                        ForEach(all) { Text($0.name).tag(Optional($0.key)) }
                    }
                }
                if !chosen.isEmpty {
                    Section {
                        let ills = Suspect.illnesses(chosen)
                        ForEach(ills) { i in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(i.label).font(.headline).foregroundStyle(Ink.koi)
                                Text(i.hint).font(.footnote).foregroundStyle(.secondary)
                                Button("\(i.label)の治療をはじめる") { save(); startWith = i }
                                    .font(.footnote.bold())
                                    .accessibilityIdentifier("start-\(i.rawValue)")
                            }
                            .padding(.vertical, 2)
                        }
                        Text(Suspect.advice(chosen, round: pick?.breed.roundBody ?? false)).font(.footnote)
                    } header: {
                        Text("考えられること")
                    } footer: {
                        Text("ようすからの目安で、診断ではありません。")
                    }
                }
                Section("見えたこと（いくつでも）") {
                    ForEach(Symptom.allCases) { s in
                        Button {
                            if let i = chosen.firstIndex(of: s) { chosen.remove(at: i) } else { chosen.append(s) }
                        } label: {
                            HStack {
                                Image(systemName: chosen.contains(s) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(chosen.contains(s) ? Ink.koi : .secondary)
                                Text(s.label).foregroundStyle(Ink.text)
                            }
                        }
                        .accessibilityIdentifier("sym-\(s.rawValue)")
                    }
                    TextField("メモ（場所・数など）", text: $memo, axis: .vertical)
                }
            }
            .navigationTitle("ようすを記録")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save(); dismiss() }.disabled(chosen.isEmpty || pick == nil)
                }
            }
            .onAppear {
                pickKey = (fish ?? all.first)?.key
                if Demo.symptomSheet, chosen.isEmpty { chosen = [.whiteDots, .clamped] }
            }
            .sheet(item: $startWith, onDismiss: { dismiss() }) { StartCareSheet(fish: pick, illness: $0) }
        }
    }

    @State private var saved = false

    private func save() {
        guard !saved, let pick, !chosen.isEmpty else { return }
        context.insert(SymptomNote(symptoms: chosen, memo: memo, fish: pick))
        saved = true
    }
}

/// 治療をはじめる：病気を選ぶと塩・加温・日数の目安が入る。
struct StartCareSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Goldfish.rank) private var all: [Goldfish]
    let fish: Goldfish?
    let illness: Illness?

    @State private var pickKey: UUID?
    private var pick: Goldfish? { all.first { $0.key == pickKey } }
    @State private var ill = Illness.unknown
    @State private var liters = "10"
    @State private var salt = 0.5
    @State private var medicine = ""
    @State private var dose = ""
    @State private var unit = "mL"
    @State private var heats = false
    @State private var heat = 26.0
    @State private var fasting = true

    var body: some View {
        let l = Dosing.read(liters) ?? 0
        NavigationStack {
            Form {
                Section {
                    Picker("金魚", selection: $pickKey) {
                        ForEach(all) { Text($0.name).tag(Optional($0.key)) }
                    }
                    Picker("病気（見立て）", selection: $ill) {
                        ForEach(Illness.allCases) { Text($0.label).tag($0) }
                    }
                    .onChange(of: ill) { _, i in fill(i) }
                } footer: {
                    Text(ill.hint)
                }
                Section {
                    HStack {
                        Text("治療に使う水")
                        Spacer()
                        TextField("10", text: $liters).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 70)
                            .accessibilityIdentifier("cure-liters")
                        Text("L")
                    }
                    Picker("塩", selection: $salt) {
                        Text("なし").tag(0.0)
                        ForEach([0.3, 0.5, 0.6], id: \.self) { Text(Dosing.pct($0)).tag($0) }
                    }
                    if salt > 0, l > 0 {
                        ForEach(Dosing.steps(liters: l, percent: salt), id: \.day) { s in
                            LabeledContent("\(s.day)日目（\(Dosing.pct(s.percent))まで）", value: "塩 \(Dosing.g(s.addGrams))")
                        }
                    }
                } header: {
                    Text("塩水浴")
                } footer: {
                    Text("塩はいちどに入れず、2日に分けると金魚の負担が少なくなります。")
                }
                Section {
                    TextField("薬の名前（なければ空のまま）", text: $medicine)
                    HStack {
                        Text("10Lあたり")
                        Spacer()
                        TextField("0", text: $dose).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 70)
                        Picker("", selection: $unit) {
                            ForEach(["mL", "g", "滴"], id: \.self) { Text($0) }
                        }
                        .labelsHidden().fixedSize()
                    }
                    if let d = Dosing.read(dose), d > 0, l > 0 {
                        LabeledContent("入れる量", value: Dosing.amount(Dosing.medicine(liters: l, per10L: d), unit))
                    }
                } header: {
                    Text("薬浴")
                } footer: {
                    Text("10Lあたりの量は、薬の説明書きのとおりに入れてください。")
                }
                Section {
                    Toggle("加温する", isOn: $heats)
                    if heats {
                        Stepper("目標 \(Temp.text(heat))", value: $heat, in: 20...30, step: 0.5)
                    }
                    Toggle("絶食する", isOn: $fasting)
                }
            }
            .navigationTitle("治療をはじめる")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("はじめる") {
                        guard let pick, l > 0 else { return }
                        context.insert(Treatment(illness: ill, saltPercent: salt, medicine: medicine.trimmingCharacters(in: .whitespaces),
                                                 dosePer10L: Dosing.read(dose) ?? 0, doseUnit: unit,
                                                 targetTemp: heats ? heat : nil, fasting: fasting, liters: l, fish: pick))
                        dismiss()
                    }
                    .disabled(pick == nil || l <= 0)
                }
            }
            .onAppear {
                pickKey = (fish ?? all.first)?.key
                if let t = pick?.tank, t.forCare { liters = Dosing.amount(t.liters, "") }
                ill = illness ?? .unknown
                fill(ill)
            }
        }
    }

    private func fill(_ i: Illness) {
        salt = i.salt
        heats = i.heat != nil
        heat = i.heat ?? 26
        fasting = true
    }
}

/// 治療を終える。
struct EndCareSheet: View {
    @Environment(\.dismiss) private var dismiss
    let cure: Treatment
    @State private var result = Outcome.cured
    @State private var on = Date()

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("結果", selection: $result) {
                        ForEach(Outcome.allCases) { Text($0.label).tag($0) }
                    }
                    DatePicker("終えた日", selection: $on, in: cure.startedOn...Date(), displayedComponents: .date)
                }
                if cure.saltPercent > 0 {
                    Section {
                        ForEach(Array(Dosing.taper(from: cure.saltPercent).enumerated()), id: \.offset) { i, v in
                            LabeledContent("\(i + 1)日目", value: "約 \(Dosing.pct((v * 100).rounded() / 100))")
                        }
                    } header: {
                        Text("塩を抜く（もどし）")
                    } footer: {
                        Text("毎日1/3ずつ真水（カルキ抜き・同じ水温）に換えると、このくらいの濃さになります。0.1%を切ったら元の水槽へ。")
                    }
                }
            }
            .navigationTitle("治療を終える")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("終える") {
                        cure.endedOn = on
                        cure.result = result
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
