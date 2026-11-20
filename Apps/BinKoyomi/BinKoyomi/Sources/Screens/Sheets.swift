import SwiftData
import SwiftUI

/// ビンを替えたとき。体重もいっしょに。
struct SwapSheet: View {
    let grub: Grub
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var on = Date()
    @State private var medium = Medium.fungus
    @State private var size = 800
    @State private var gramsText = ""
    @State private var memo = ""

    static let sizes = [500, 800, 1100, 1400, 2300, 3000, 5000, 10000]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("交換した日", selection: $on, in: ...Date(), displayedComponents: .date)
                    Picker("新しいエサ", selection: $medium) {
                        ForEach(Medium.allCases) { Text($0.label).tag($0) }
                    }
                    Picker("容器", selection: $size) {
                        ForEach(Self.sizes, id: \.self) { Text("\($0.formatted())cc").tag($0) }
                    }
                }
                Section {
                    HStack {
                        TextField("体重", text: $gramsText)
                            .keyboardType(.decimalPad)
                            .accessibilityIdentifier("swap-grams")
                        Text("g")
                    }
                    if let best = grub.bestGrams {
                        Text("これまでの最大 \(Num.one(best))g").font(.caption).foregroundStyle(.secondary)
                    }
                } header: {
                    Text("幼虫の体重")
                } footer: {
                    Text("取り出したときに量っておくと、成長のグラフになります。")
                }
                Section {
                    TextField("メモ（食痕・ビンのようすなど）", text: $memo, axis: .vertical)
                }
            }
            .navigationTitle("\(grub.code) のビン交換")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let s = BottleSwap(on: on, medium: medium, sizeCC: size, grams: Num.parse(gramsText), grub: grub)
                        s.memo = memo
                        context.insert(s)
                        grub.medium = medium
                        dismiss()
                    }
                }
            }
            .onAppear {
                medium = grub.medium
                size = SwapPlan.suggestedSize(stage: grub.stage, species: grub.species, gender: grub.gender)
            }
        }
    }
}

/// ビンの外からの見回り。
struct PatrolSheet: View {
    let grub: Grub
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var eaten = 30
    @State private var water = false
    @State private var mushroom = false
    @State private var wandering = false
    @State private var chamber = false
    @State private var pests = false
    @State private var memo = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("食痕", selection: $eaten) {
                        ForEach([0, 30, 50, 70, 90], id: \.self) { Text("\($0)%").tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("eaten")
                } header: {
                    Text("食痕（食べたあと）がビンのどれくらいか")
                }
                Section("気づいたこと") {
                    Toggle("水が出ている", isOn: $water).accessibilityIdentifier("flag-water")
                    Toggle("暴れている（表面に出てくる）", isOn: $wandering).accessibilityIdentifier("flag-wander")
                    Toggle("蛹室が見える", isOn: $chamber).accessibilityIdentifier("flag-chamber")
                    Toggle("キノコが生えた", isOn: $mushroom)
                    Toggle("ダニ・コバエがいる", isOn: $pests)
                    TextField("メモ", text: $memo, axis: .vertical)
                }
                let reading = PatrolReading(eatenPercent: eaten, water: water, mushroom: mushroom, wandering: wandering, chamber: chamber, pests: pests)
                let near = SwapPlan.nearPupation(stage: grub.stage, species: grub.species, hatchedOn: grub.hatchedOn, now: Date())
                let result = PatrolRules.notices(reading, stage: grub.stage, nearPupation: near)
                if !result.isEmpty {
                    Section("こうしましょう") {
                        ForEach(result) { NoticeLine(notice: $0) }
                            .listRowInsets(EdgeInsets(top: 6, leading: 8, bottom: 6, trailing: 8))
                    }
                }
            }
            .navigationTitle("\(grub.code) の見回り")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let p = Patrol(on: Date(), eatenPercent: eaten, grub: grub)
                        p.water = water
                        p.mushroom = mushroom
                        p.wandering = wandering
                        p.chamber = chamber
                        p.pests = pests
                        p.memo = memo
                        context.insert(p)
                        dismiss()
                    }
                }
            }
        }
    }
}

/// 段階を進める（3齢→前蛹→蛹→成虫…）。成虫では羽化日・大きさ・後食も。
struct StageSheet: View {
    @Bindable var grub: Grub
    @Environment(\.dismiss) private var dismiss
    @State private var stage = Stage.l2
    @State private var on = Date()
    @State private var lengthText = ""
    @State private var eating = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("段階", selection: $stage) {
                        ForEach(Stage.allCases) { Text($0.label).tag($0) }
                    }
                    .accessibilityIdentifier("stage-picker")
                    DatePicker(stage == .adult ? "羽化した日" : "その段階になった日", selection: $on, in: ...Date(), displayedComponents: .date)
                }
                if stage == .adult {
                    Section("成虫") {
                        HStack {
                            TextField("大きさ", text: $lengthText).keyboardType(.decimalPad)
                            Text("mm")
                        }
                        Toggle("エサ（ゼリー）を食べはじめた", isOn: $eating)
                    }
                }
                if stage == .pupa {
                    Section {
                        Text("羽化の予定日：\(Dates.full(Emergence.eclosionDate(pupaSince: on, species: grub.species)))")
                    }
                }
            }
            .navigationTitle("段階を進める")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("保存", action: save) }
            }
            .onAppear {
                stage = grub.stage.next ?? grub.stage
                lengthText = grub.lengthMM.map(Num.one) ?? ""
                eating = grub.startedEatingOn != nil
            }
        }
    }

    private func save() {
        let changed = stage != grub.stage
        if changed {
            grub.stage = stage
            grub.stageSince = on
        }
        if stage == .adult {
            if changed || grub.eclosedOn == nil { grub.eclosedOn = on }
            grub.lengthMM = Num.parse(lengthText)
            if eating, grub.startedEatingOn == nil { grub.startedEatingOn = Date() }
            if !eating { grub.startedEatingOn = nil }
        }
        dismiss()
    }
}
