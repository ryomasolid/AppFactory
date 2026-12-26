import SwiftUI

struct CupView: View {
    var goStairs: () -> Void
    @Environment(Keeper.self) private var keeper
    @State private var back = 0
    @State private var size = 1.0

    private var day: Int { keeper.today - back }

    var body: some View {
        let b = keeper.book
        let step = b.stairs?.step(on: day)
        let total = b.total(day)
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    picker
                    if back == 0 {
                        ForEach(Advice.make(b, today: day)) { a in advice(a) }
                    }
                    if let step { cup(total, step) } else {
                        Text("合計 \(total)mg（計画の前の日）").font(.headline).tray()
                    }
                    bar
                    sips
                    condition
                }
                .padding(16)
            }
            .background(Bean.cream.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
        .onChange(of: keeper.today) { _, _ in back = 0 }
    }

    private var picker: some View {
        HStack {
            Button { back += 1 } label: { Image(systemName: "chevron.left").frame(width: 44, height: 36) }.accessibilityLabel("前の日")
            Spacer()
            Text(back == 0 ? "きょう \(DayNo.full(day))" : DayNo.full(day)).font(.headline)
            Spacer()
            Button { back -= 1 } label: { Image(systemName: "chevron.right").frame(width: 44, height: 36) }.disabled(back == 0).accessibilityLabel("次の日")
        }
    }

    private func advice(_ a: Advice) -> some View {
        let c = a.tone == .care ? Bean.berry : a.tone == .slow ? Bean.amber : Bean.mint
        return VStack(alignment: .leading, spacing: 5) {
            Text(a.title).font(.subheadline.bold()).foregroundStyle(c)
            Text(a.text).font(.footnote)
            if a.id == "stay" { Button("階段を見る", action: goStairs).font(.footnote.bold()) }
        }
        .tray()
        .overlay(alignment: .leading) { c.frame(width: 5).clipShape(.capsule).padding(.vertical, 14) }
    }

    private func cup(_ total: Int, _ step: Stairs.Step) -> some View {
        let left = step.limit - total
        return HStack(spacing: 18) {
            Mug(fill: step.limit > 0 ? Double(total) / Double(step.limit) : total > 0 ? 1.1 : 0).frame(width: 142)
            VStack(alignment: .leading, spacing: 4) {
                Text(left >= 0 ? "あと" : "こえた量").font(.subheadline).foregroundStyle(.secondary)
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text("\(abs(left))").font(.system(size: 50, weight: .heavy, design: .rounded)).contentTransition(.numericText())
                    Text("mg").font(.headline)
                }
                .foregroundStyle(left >= 0 ? Bean.mint : Bean.berry)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("left")
                Text("\(total) / \(step.limit)mg").font(.subheadline.bold()).monospacedDigit()
                Text(left >= 45 ? "コーヒー 約\(String(format: "%.1f", Double(left) / 90))杯ぶん" : left >= 0 ? "つぎはデカフェがおすすめ" : "あしたまた、この段から").font(.caption).foregroundStyle(.secondary)
            }
        }
        .tray()
        .animation(.snappy, value: total)
    }

    private var bar: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Heading("飲んだら押す")
                Spacer()
                Picker("量", selection: $size) {
                    Text("半分").tag(0.5)
                    Text("1杯").tag(1.0)
                    Text("2杯").tag(2.0)
                }
                .pickerStyle(.segmented).frame(width: 160)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                ForEach(keeper.book.drinks) { d in
                    Button {
                        keeper.drink(d, size: size, on: day)
                        size = 1
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: d.icon).font(.title3).frame(height: 26).foregroundStyle(d.id == "decaf" ? Bean.mint : Bean.coffee)
                            Text(d.name).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                            Text("\(d.mg(size))mg").font(.caption2).foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, minHeight: 78)
                        .background(Bean.foam.opacity(0.7), in: .rect(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("pour-\(d.id)")
                }
            }
            .sensoryFeedback(.success, trigger: keeper.book.sips.count)
        }
        .tray()
    }

    private var sips: some View {
        let list = keeper.book.sips.filter { $0.day == day }.sorted { $0.minute < $1.minute }
        return VStack(alignment: .leading, spacing: 10) {
            Heading("飲んだもの")
            if list.isEmpty {
                Button { keeper.note(day) { $0.none.toggle() } } label: {
                    Label("1杯も飲まなかった", systemImage: keeper.book.notes[day]?.none == true ? "checkmark.circle.fill" : "circle")
                }
                .font(.subheadline)
            }
            ForEach(list) { s in
                HStack {
                    Text(TimeText.of(s.minute)).font(.caption).monospacedDigit().foregroundStyle(s.minute > keeper.book.cutoff && s.mg >= 20 ? Bean.amber : .secondary).frame(width: 42, alignment: .leading)
                    Image(systemName: s.icon).foregroundStyle(Bean.coffee).frame(width: 24)
                    Text(s.name).font(.subheadline)
                    Spacer()
                    Text("\(s.mg)mg").font(.subheadline.bold()).monospacedDigit()
                    Menu {
                        ForEach([-120, -60, -30, 30, 60], id: \.self) { m in
                            Button(m < 0 ? "\(-m)分 早くする" : "\(m)分 遅くする") { shift(s, m) }
                        }
                        Button("取り消す", role: .destructive) { keeper.book.sips.removeAll { $0.id == s.id } }
                    } label: { Image(systemName: "ellipsis").frame(width: 34, height: 30) }
                    .accessibilityLabel("\(s.name)を直す")
                }
            }
        }
        .tray()
    }

    private func shift(_ s: Sip, _ m: Int) {
        guard let i = keeper.book.sips.firstIndex(where: { $0.id == s.id }) else { return }
        keeper.book.sips[i].minute = min(1439, max(0, s.minute + m))
    }

    private var condition: some View {
        let n = keeper.book.notes[day]
        return VStack(alignment: .leading, spacing: 10) {
            Heading("体のようす")
            ForEach(Sign.allCases) { s in
                FourWay(title: s.title, words: Sign.words, value: n?.level(s), id: s.rawValue) { v in keeper.note(day) { $0.signs[s.rawValue] = v } }
            }
            FourWay(title: "ゆうべ", words: ["ぐっすり", "ふつう", "浅い", "眠れない"], value: n?.night, id: "night") { v in keeper.note(day) { $0.night = v } }
            Text("頭痛薬やかぜ薬には、カフェインが入っているものがあります。飲むときは成分を確かめてください。").font(.caption).foregroundStyle(.secondary)
        }
        .tray()
    }
}
