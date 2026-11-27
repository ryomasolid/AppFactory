import SwiftData
import SwiftUI

/// ごはんの記録（新しく・直す）。
struct MealSheet: View {
    let snake: Snake
    var editing: Meal?
    var preset: Outcome = .ate
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var on = Date()
    @State private var outcome = Outcome.ate
    @State private var prey = Prey.mouse
    @State private var stage = PreyStage.adult
    @State private var gramsText = ""
    @State private var memo = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("どうだった？", selection: $outcome) {
                        ForEach(Outcome.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("outcome")
                    DatePicker("日にち", selection: $on, in: ...Date(), displayedComponents: [.date, .hourAndMinute])
                }
                Section {
                    Picker("餌", selection: $prey) {
                        ForEach(Prey.allCases) { Text($0.label).tag($0) }
                    }
                    Picker("大きさ", selection: $stage) {
                        ForEach(PreyStage.allCases) { Text($0.label).tag($0) }
                    }
                    HStack {
                        TextField("餌の重さ（なくてもOK）", text: $gramsText)
                            .keyboardType(.decimalPad)
                            .accessibilityIdentifier("prey-grams")
                        Text("g").foregroundStyle(.secondary)
                    }
                } header: {
                    Text("あげた餌")
                } footer: {
                    if let g = snake.masses.last?.g {
                        let r = Feeding.preyRange(grams: g)
                        Text("体重 \(Num.g(g)) なら、餌は \(Int(r.lowerBound))〜\(Int(r.upperBound))g（体重の10〜15%）が目安です。")
                    }
                }
                Section("メモ") {
                    TextField("例：ピンセットで。夜9時。", text: $memo, axis: .vertical)
                }
                if let editing {
                    Section {
                        Button("この記録を消す", role: .destructive) {
                            context.delete(editing)
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle(editing == nil ? "ごはんの記録" : "ごはんを直す")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("保存", action: save) }
            }
            .onAppear(perform: load)
        }
    }

    private func load() {
        if let m = editing {
            on = m.on; outcome = m.outcome; prey = m.prey; stage = m.stage; memo = m.memo
            gramsText = m.preyGrams.map { String(Int($0.rounded())) } ?? ""
            return
        }
        outcome = preset
        // 前回と同じ餌から始める。
        if let last = (snake.meals ?? []).max(by: { $0.on < $1.on }) {
            prey = last.prey
            stage = last.stage
            gramsText = last.preyGrams.map { String(Int($0.rounded())) } ?? ""
        }
    }

    private func save() {
        let g = Num.read(gramsText).flatMap { $0 > 0 ? $0 : nil }
        let m = editing ?? Meal(prey: prey, stage: stage, grams: g, outcome: outcome, snake: snake)
        if editing == nil { context.insert(m) }
        m.on = on; m.prey = prey; m.stage = stage; m.preyGrams = g; m.outcome = outcome; m.memo = memo
        dismiss()
    }
}

/// ケージの温度と湿度。
struct ClimateSheet: View {
    let snake: Snake
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var hot = 31.0
    @State private var cool = 26.0
    @State private var humidity = 60.0
    @State private var withHumidity = true

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Stepper(value: $hot, in: 20...42, step: 0.5) {
                        LabeledContent("ホット側", value: Num.c(hot))
                    }
                    .accessibilityIdentifier("hot")
                    Stepper(value: $cool, in: 15...35, step: 0.5) {
                        LabeledContent("クール側", value: Num.c(cool))
                    }
                    .accessibilityIdentifier("cool")
                } footer: {
                    Text("目安はホット側 30〜33℃・クール側 25〜28℃。")
                }
                Section {
                    Toggle("湿度もはかった", isOn: $withHumidity)
                    if withHumidity {
                        Stepper(value: $humidity, in: 20...100, step: 5) {
                            LabeledContent("湿度", value: "\(Int(humidity))%")
                        }
                    }
                } footer: {
                    Text("ふだんは 50〜70%、脱皮前は 60〜70% が目安です。")
                }
            }
            .navigationTitle("ケージの温度")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        context.insert(Climate(hot: hot, cool: cool, humidity: withHumidity ? humidity : nil, snake: snake))
                        dismiss()
                    }
                }
            }
            .onAppear {
                // 前回の数字から始める。
                guard let a = snake.airs.last else { return }
                hot = a.hot
                cool = a.cool
                if let h = a.humidity { humidity = h } else { withHumidity = false }
            }
        }
    }
}

/// 脱皮した日とむけ方。
struct ShedSheet: View {
    let snake: Snake
    let open: Molt?
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var on = Date()
    @State private var quality = ShedQuality.whole

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("脱皮した日", selection: $on, in: ...Date(), displayedComponents: .date)
                Section("むけ方") {
                    Picker("むけ方", selection: $quality) {
                        ForEach(ShedQuality.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
            }
            .navigationTitle("脱皮した")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        if let open {
                            open.shedOn = on
                            open.quality = quality
                        } else {
                            context.insert(Molt(shedOn: on, quality: quality, snake: snake))
                        }
                        dismiss()
                    }
                }
            }
        }
    }
}
