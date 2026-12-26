import SwiftData
import SwiftUI

struct TodayScreen: View {
    var today: Int
    var openBrief: () -> Void
    @Environment(\.modelContext) private var context
    @Query(sort: \DayPage.key) private var pages: [DayPage]
    @Query(sort: \Remedy.made) private var remedies: [Remedy]
    @Query(sort: \Visit.date) private var visits: [Visit]
    @State private var back = 0
    @State private var settings = false
    @FocusState private var writing: Bool

    private var key: Int { Ymd.add(today, -back) }
    private var page: DayPage? { pages.last { $0.key == key } }
    private var mark: Mark { page?.mark ?? Mark(key: key) }

    /// 書くときだけページを作る。
    private func edit(_ change: (DayPage) -> Void) {
        if let page { change(page) } else {
            let p = DayPage(key: key)
            context.insert(p)
            change(p)
        }
        try? context.save()
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if back == 0 {
                        ForEach(hints) { HintCard(hint: $0) }
                    }
                    counters
                    symptoms
                    if remedies.contains(where: { !$0.resting }) { medicines }
                    living
                    Sheetlet(title: "ひとことメモ") {
                        TextField("夜中に起きた、外で長くすごした など", text: Binding { page?.memo ?? "" } set: { t in
                            if !(t.isEmpty && page == nil) { edit { $0.memo = t } }
                        }, axis: .vertical)
                        .lineLimit(1...4)
                        .focused($writing)
                        .accessibilityIdentifier("memo")
                    }
                }
                .padding(16)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Hue.paper.ignoresSafeArea())
            .navigationTitle(back == 0 ? "きょう" : Ymd.long(key))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarLeading) {
                    Button { back += 1 } label: { Image(systemName: "chevron.left") }.accessibilityLabel("前の日")
                    Button { back -= 1 } label: { Image(systemName: "chevron.right") }.disabled(back == 0).accessibilityLabel("次の日")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { settings = true } label: { Image(systemName: "gearshape") }.accessibilityLabel("設定")
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("完了") { writing = false }
                }
            }
            .sheet(isPresented: $settings) { SettingsSheet() }
            .onChange(of: today) { _, _ in back = 0 }
        }
    }

    private var hints: [Hint] {
        let marks = pages.map(\.mark)
        return Hints.all(today: today, marks: marks, remedies: remedies.filter { !$0.resting }.map(\.fact),
                         onset: Season.next(today: today, marks: marks, manual: Pref.manualOnset),
                         hasVisit: visits.contains { $0.date > Date() })
    }

    private var counters: some View {
        Sheetlet(title: nil) {
            HStack(spacing: 14) {
                Sneezer(level: max(0, mark.nose)).frame(width: 74, height: 74)
                VStack(alignment: .leading, spacing: 3) {
                    Text(Ymd.long(key)).font(.subheadline).foregroundStyle(.secondary)
                    Text(mood).font(.system(.title3, design: .rounded).bold())
                }
            }
            HStack(spacing: 12) {
                counter("くしゃみ", "wind", page?.sneezeTaps ?? 0, "sneeze",
                        plus: { edit { $0.sneezeTaps += 1 } }, minus: { edit { $0.sneezeTaps = max(0, $0.sneezeTaps - 1) } })
                counter("鼻をかんだ", "nose.fill", page?.blowTaps ?? 0, "blow",
                        plus: { edit { $0.blowTaps += 1 } }, minus: { edit { $0.blowTaps = max(0, $0.blowTaps - 1) } })
            }
        }
    }

    private var mood: String {
        switch mark.nose {
        case 0: "すっきりした日"
        case 1: "少し気になる日"
        case 2: "むずむずする日"
        case 3: "つらい日"
        case 4: "とてもつらい日"
        default: "まだ記録がありません"
        }
    }

    private func counter(_ title: String, _ icon: String, _ n: Int, _ tag: String, plus: @escaping () -> Void, minus: @escaping () -> Void) -> some View {
        VStack(spacing: 6) {
            Button(action: plus) {
                VStack(spacing: 4) {
                    Label(title, systemImage: icon).font(.subheadline.bold())
                    Text("\(n)").font(.system(size: 46, weight: .heavy, design: .rounded)).contentTransition(.numericText())
                    Text("押して +1").font(.caption2).opacity(0.85)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 14)
                .background(tag == "sneeze" ? Color(red: 0.12, green: 0.48, blue: 0.55) : Color(red: 0.72, green: 0.42, blue: 0.08),
                            in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .buttonStyle(.plain)
            .sensoryFeedback(.impact, trigger: n)
            .accessibilityLabel("\(title) \(n)回、1回ふやす")
            .accessibilityIdentifier("\(tag)-plus")
            Button("1回へらす", action: minus).font(.caption).disabled(n == 0)
        }
    }

    private var symptoms: some View {
        Sheetlet(title: "症状") {
            StepBar(title: "くしゃみ", labels: Scale.times, value: mark.sneeze, tag: "s") { v in
                edit { if v < 0 { $0.sneezePick = -1; $0.sneezeTaps = 0 } else { $0.pickSneeze(v) } }
            }
            StepBar(title: "鼻をかんだ回数", labels: Scale.times, value: mark.blow, tag: "b") { v in
                edit { if v < 0 { $0.blowPick = -1; $0.blowTaps = 0 } else { $0.pickBlow(v) } }
            }
            StepBar(title: "鼻づまり", labels: Scale.stuffy, value: mark.stuffy, tag: "n") { v in edit { $0.stuffy = v } }
            StepBar(title: "目のかゆみ", labels: Scale.eye, value: mark.eye, tag: "e") { v in edit { $0.eye = v } }
            StepBar(title: "生活への支障", labels: Scale.trouble, value: mark.trouble, tag: "t") { v in edit { $0.trouble = v } }
            Text("数えなくても、だいたいの回数を選べば記録できます。").font(.caption).foregroundStyle(.secondary)
            HStack {
                chip("黄色っぽい鼻水", "drop.fill", mark.yellow) { $0.yellow.toggle() }
                chip("熱がある", "thermometer.medium", mark.fever) { $0.fever.toggle() }
            }
        }
    }

    private var medicines: some View {
        Sheetlet(title: "くすり") {
            ForEach(remedies.filter { !$0.resting }) { DoseRow(remedy: $0, key: key) }
        }
    }

    private var living: some View {
        Sheetlet(title: "すごし方") {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                chip("外に出た", "figure.walk", mark.out) { $0.out.toggle() }
                chip("マスクした", "facemask.fill", mark.mask) { $0.mask.toggle() }
                chip("洗濯を外干し", "tshirt.fill", mark.laundry) { $0.laundry.toggle() }
                chip("窓をあけた", "window.vertical.open", mark.window) { $0.window.toggle() }
            }
        }
    }

    private func chip(_ title: String, _ icon: String, _ on: Bool, _ flip: @escaping (DayPage) -> Void) -> some View {
        Button { edit(flip) } label: {
            Label(title, systemImage: icon).font(.footnote.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity).padding(.vertical, 11)
                .foregroundStyle(on ? Color.white : .primary)
                .background(on ? Color(red: 0.12, green: 0.48, blue: 0.55) : Hue.faint, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// 1日の回数ぶんの丸。押すと1回分ふえ、ついた丸を押すと1回分もどす。
struct DoseRow: View {
    var remedy: Remedy
    var key: Int
    @Environment(\.modelContext) private var context

    var body: some View {
        let n = remedy.count(on: key)
        HStack(spacing: 10) {
            Image(systemName: remedy.form.symbol).foregroundStyle(Hue.sea).frame(width: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text(remedy.name).font(.subheadline.weight(.semibold))
                if let d = remedy.daysLeft { Text("残り 約\(d)日分").font(.caption).foregroundStyle(d <= 7 ? Hue.blush : .secondary) }
            }
            Spacer(minLength: 4)
            ForEach(0..<max(remedy.perDay, n), id: \.self) { i in
                Button { i < n ? undo() : take() } label: {
                    Image(systemName: i < n ? "checkmark.circle.fill" : "circle").font(.title2)
                        .foregroundStyle(i < n ? Hue.sea : Color.secondary)
                        .frame(minWidth: 30, minHeight: 40)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(remedy.name) \(i + 1)回目")
                .accessibilityValue(i < n ? "使った" : "まだ")
            }
        }
    }

    private func take() {
        let at = key == Ymd.key(Date()) ? Date() : Ymd.date(key)
        context.insert(Dose(key: key, at: at, remedy: remedy))
        try? context.save()
    }

    private func undo() {
        guard let last = remedy.doses.filter({ $0.key == key }).max(by: { $0.at < $1.at }) else { return }
        context.delete(last)
        try? context.save()
    }
}
