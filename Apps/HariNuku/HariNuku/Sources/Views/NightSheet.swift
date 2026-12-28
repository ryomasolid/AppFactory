import SwiftData
import SwiftUI

/// ゆうべの様子をつける（1晩に1件。あれば直す）。
struct NightSheet: View {
    let hog: Hedgehog
    let night: Date
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var served = ""
    @State private var left = ""
    @State private var worms = 0
    @State private var wheel = WheelRun.some
    @State private var poop = Dropping.normal
    @State private var wobbly = false
    @State private var chilly = false
    @State private var quills = false
    @State private var memo = ""
    @State private var photo: Data?
    var onSaved: () -> Void = {}

    private var existing: NightNote? {
        (hog.nights ?? []).first { Calendar.current.isDate($0.night, inSameDayAs: night) }
    }

    var body: some View {
        NavigationStack {
            Form {
                NightPhotoField(data: $photo)
                Section {
                    LabeledContent("あげた量") {
                        HStack {
                            TextField("25", text: $served).keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                                .accessibilityIdentifier("served")
                            Text("g").foregroundStyle(.secondary)
                        }
                    }
                    LabeledContent("残った量") {
                        HStack {
                            TextField("0", text: $left).keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                                .accessibilityIdentifier("left")
                            Text("g").foregroundStyle(.secondary)
                        }
                    }
                    Stepper("ミルワームなどの虫 \(worms)匹", value: $worms, in: 0...50)
                } header: {
                    Text("フード")
                } footer: {
                    if let ate = eaten { Text("食べた量 \(Fmt.g(ate))") }
                }
                Section("回し車") {
                    Picker("回し車", selection: $wheel) {
                        ForEach(WheelRun.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                Section("うんち") {
                    Picker("うんち", selection: $poop) {
                        ForEach(Dropping.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                Section {
                    Toggle("ふらつく・まっすぐ歩けない", isOn: $wobbly).accessibilityIdentifier("wobbly")
                    Toggle("体がつめたい・丸まって動かない", isOn: $chilly).accessibilityIdentifier("chilly")
                    Toggle("針がたくさん抜けた", isOn: $quills)
                } header: {
                    Text("気になること")
                }
                Section("メモ") {
                    TextField("例：新しいフードを少し混ぜた", text: $memo, axis: .vertical)
                }
            }
            .navigationTitle("\(night.formatted(.dateTime.month().day()))の夜")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("保存", action: save) }
            }
            .onAppear(perform: load)
        }
    }

    private var eaten: Double? {
        guard let s = Fmt.parse(served) else { return nil }
        return max(s - (Fmt.parse(left) ?? 0), 0)
    }

    private func load() {
        if let n = existing {
            served = Fmt.g(n.servedGrams).replacingOccurrences(of: "g", with: "")
            left = Fmt.g(n.leftGrams).replacingOccurrences(of: "g", with: "")
            worms = n.worms
            wheel = n.wheel
            poop = n.poop
            wobbly = n.wobbly
            chilly = n.chilly
            quills = n.quillsOut
            memo = n.memo
            photo = n.photo
        } else if let prev = (hog.nights ?? []).max(by: { $0.night < $1.night }) {
            // あげる量と虫の数はたいてい毎晩同じ。
            served = Fmt.g(prev.servedGrams).replacingOccurrences(of: "g", with: "")
            worms = prev.worms
        }
    }

    private func save() {
        let note = existing ?? {
            let n = NightNote(night: night, served: 0, left: 0, hog: hog)
            context.insert(n)
            return n
        }()
        note.servedGrams = Fmt.parse(served) ?? 0
        note.leftGrams = min(Fmt.parse(left) ?? 0, note.servedGrams)
        note.worms = worms
        note.wheel = wheel
        note.poop = poop
        note.wobbly = wobbly
        note.chilly = chilly
        note.quillsOut = quills
        note.memo = memo
        note.photo = photo
        dismiss()
        onSaved()
    }
}
