import SwiftUI

/// ふ化。あたためはじめてから17〜18日の道のり。
struct HatchRoom: View {
    @Environment(CoopBook.self) private var coop
    @State private var starting = false
    @State private var finishing: Clutch?
    @State private var gone: Clutch?

    var body: some View {
        let live = coop.data.clutches.filter { $0.born == nil }, past = coop.data.clutches.filter { $0.born != nil }
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if live.isEmpty {
                        VStack(spacing: 14) { EggArt(kind: .good, seed: 91).frame(width: 84, height: 108); Text("あたためているたまごは ありません").font(.headline); Text("はじめた日を入れると、検卵やふ化の日がわかります。").font(.subheadline).foregroundStyle(Straw.quiet).multilineTextAlignment(.center) }.frame(maxWidth: .infinity).padding(.vertical, 20).sheetlet()
                    }
                    ForEach(live) { path($0) }
                    Button("あたためはじめる") { starting = true }.buttonStyle(YolkButton()).accessibilityIdentifier("hatch-start")
                    if !past.isEmpty {
                        Head(text: "これまでのふ化")
                        ForEach(past) { c in
                            HStack { VStack(alignment: .leading) { Text(c.start.say("yyyy年M月d日〜")).font(.headline); Text("\(c.eggs)このうち \(c.born ?? 0)羽が生まれました").font(.subheadline).foregroundStyle(Straw.quiet) }; Spacer(); Button("消す", systemImage: "trash") { gone = c }.labelStyle(.iconOnly).frame(width: 44, height: 44) }.sheetlet()
                        }
                    }
                }
                .padding(16)
            }
            .background(Straw.mist).navigationTitle("ふ化").navigationBarTitleDisplayMode(.inline)
        }
        .sheet(isPresented: $starting) { StartSheet() }
        .sheet(item: $finishing) { FinishSheet(clutch: $0) }
        .confirmationDialog("このふ化の記録を消しますか？", isPresented: Binding(get: { gone != nil }, set: { if !$0 { gone = nil } }), titleVisibility: .visible, presenting: gone) { c in
            Button("消す", role: .destructive) { coop.change { $0.clutches.removeAll { $0.id == c.id } }; Chirp.reset(coop.data) }
        }
    }

    private func path(_ c: Clutch) -> some View {
        let w = Warmth(clutch: c)
        return VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 18) {
                ZStack {
                    Circle().stroke(Straw.mist, lineWidth: 14)
                    Circle().trim(from: 0, to: w.ratio).stroke(Straw.yolk, style: StrokeStyle(lineWidth: 14, lineCap: .round)).rotationEffect(.degrees(-90))
                    EggArt(kind: .good, seed: 91).frame(width: 52, height: 67)
                }
                .frame(width: 124, height: 124)
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(w.day)日目").font(.title2.weight(.black)).accessibilityIdentifier("hatch-day")
                    Text(w.left > 0 ? "ふ化まで あと\(w.left)日" : "いつ生まれてもいいころ").font(.headline)
                    Text("\(w.due.say("M月d日"))〜\(c.start.plus(18).say("d日")) ごろ・\(c.eggs)こ").font(.subheadline).foregroundStyle(Straw.quiet)
                }
            }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Warmth.steps) { s in
                    HStack(alignment: .top, spacing: 12) {
                        VStack(spacing: 0) { Image(systemName: w.day >= s.day ? "checkmark.circle.fill" : "circle").foregroundStyle(w.day >= s.day ? Straw.indigo : Straw.pulp); if s.day != 17 { Rectangle().fill(Straw.pulp.opacity(0.5)).frame(width: 2, height: 34) } }
                        VStack(alignment: .leading, spacing: 2) { Text("\(s.title)（\(c.start.plus(s.day).say("M/d"))）").font(.subheadline.bold()); Text(s.text).font(.caption).foregroundStyle(Straw.quiet) }
                    }
                }
            }
            HStack {
                Button("やめる・消す", role: .destructive) { gone = c }.font(.subheadline)
                Spacer()
                Button("生まれた数を入れる") { finishing = c }.font(.subheadline.bold()).accessibilityIdentifier("hatch-finish")
            }
        }
        .sheetlet()
    }
}

private struct StartSheet: View {
    @Environment(CoopBook.self) private var coop
    @Environment(\.dismiss) private var dismiss
    @State private var date = Date()
    @State private var eggs = 6
    var body: some View {
        NavigationStack {
            Form { DatePicker("はじめた日", selection: $date, in: ...Date(), displayedComponents: .date); Stepper("たまご \(eggs)こ", value: $eggs, in: 1...200) }
                .navigationTitle("あたためはじめる").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) { Button("はじめる") { coop.change { $0.clutches.insert(Clutch(start: date.dawn, eggs: eggs), at: 0) }; Chirp.reset(coop.data); dismiss() }.bold().accessibilityIdentifier("hatch-go") }
                }
        }
        .presentationDetents([.medium])
    }
}

private struct FinishSheet: View {
    var clutch: Clutch
    @Environment(CoopBook.self) private var coop
    @Environment(\.dismiss) private var dismiss
    @State private var born = 0
    var body: some View {
        NavigationStack {
            Form { Section { Stepper("生まれた数 \(born)羽", value: $born, in: 0...clutch.eggs).accessibilityIdentifier("born") } footer: { Text("\(clutch.eggs)このうち、ひなになった数です。") } }
                .navigationTitle("ふ化の記録").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) { Button("保存") { coop.change { d in if let i = d.clutches.firstIndex(where: { $0.id == clutch.id }) { d.clutches[i].born = born } }; Chirp.reset(coop.data); dismiss() }.bold().accessibilityIdentifier("born-save") }
                }
        }
        .presentationDetents([.medium])
    }
}
