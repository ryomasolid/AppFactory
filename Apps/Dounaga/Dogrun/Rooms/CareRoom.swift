import SwiftData
import SwiftUI

/// 安静の日数と、腰にやさしい家の見直し。
struct CareRoom: View {
    var pup: Pup
    var today: Int
    @Environment(\.modelContext) private var ctx
    @AppStorage("bellOn") private var bellOn = false
    @AppStorage("bellMinute") private var bellMinute = 20 * 60
    @State private var days = 28
    @State private var ending = false

    private static let home: [(String, String, String)] = [
        ("steps", "ソファ・ベッドの前にステップ", "飛びおりるしょうげきをへらす"),
        ("mat", "すべらない床", "走る場所にマットやカーペット"),
        ("gate", "階段の前にゲート", "見ていないときの上り下りを防ぐ"),
        ("harness", "首輪よりハーネス", "引っぱったときの首の負担をへらす"),
        ("nails", "つめと足うらの毛", "のびると すべりやすい"),
        ("hold", "だっこは おしりも支える", "体を水平に、両手で"),
        ("bowl", "太らせない ごはん", "おやつも1日の量に入れる"),
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if let r = pup.resting {
                    RestStrip(rest: r, today: today)
                    Paper("安静のあいだ") {
                        line("せまい場所で", "ケージやサークル。飛んだり走ったりできない広さ")
                        line("トイレだけ", "リードをつけて短く。すべらない所で")
                        line("おしっこを見る", "出ないときは、すぐ連絡")
                        Button("安静をおわりにする") { ending = true }.font(.headline).frame(maxWidth: .infinity, minHeight: 46).background(Paint.milk, in: RoundedRectangle(cornerRadius: 12)).accessibilityIdentifier("rest-end")
                    }
                } else {
                    Paper("安静の記録") {
                        Text("獣医さんに「安静に」と言われたら、日数を入れておけます。").font(.subheadline)
                        Stepper(value: $days, in: 3...90) { Text("\(days)日間").font(.title3.weight(.heavy)) }
                        Wrap { ForEach([14, 28, 42], id: \.self) { d in Tag(text: "\(d / 7)週間", on: days == d) { days = d } } }
                        Button("きょうから始める") { start() }.buttonStyle(MainButton(tint: Paint.blanket)).accessibilityIdentifier("rest-start")
                        Text("4〜6週間の安静がよくすすめられますが、期間はかならず獣医さんの指示に合わせてください。").font(.caption).foregroundStyle(Paint.latte)
                    }
                }
                Paper("腰にやさしい家", trailing: "\(pup.home.count)/\(Self.home.count)") {
                    ForEach(Self.home, id: \.0) { h in
                        let on = pup.home.contains(h.0)
                        Button { if on { pup.home.removeAll { $0 == h.0 } } else { pup.home.append(h.0) }; try? ctx.save() } label: {
                            HStack(spacing: 12) {
                                Image(systemName: on ? "checkmark.square.fill" : "square").font(.title2).foregroundStyle(on ? Paint.blanket : Paint.latte)
                                VStack(alignment: .leading, spacing: 2) { Text(h.1).font(.subheadline.weight(.bold)); Text(h.2).font(.caption).foregroundStyle(Paint.latte) }
                                Spacer(minLength: 0)
                            }.frame(minHeight: 44).contentShape(Rectangle())
                        }.buttonStyle(.plain).accessibilityIdentifier("home-\(h.0)").accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                Paper("急ぐサイン") {
                    line("すぐ", "後ろ足で立てない・おしっこが出ない・急に悪くなった")
                    line("その日に", "ふらつく・足先を引きずる・つめをこする")
                    line("早めに", "キャンと鳴く・背中を丸める・段差をいやがる")
                    Text("運ぶときは、体を水平にして下から支えます。").font(.caption).foregroundStyle(Paint.latte)
                }
                Text("このアプリは記録の手伝いをするもので、診断や治療をするものではありません。").font(.caption).foregroundStyle(Paint.latte)
                if !pup.rests.filter({ $0.ended != nil }).isEmpty {
                    Paper("これまでの安静") { ForEach(pup.rests.filter { $0.ended != nil }.sorted { $0.start > $1.start }) { r in line(Say.day(r.start), "\(Stamp.gap(r.start, r.ended!) + 1)日間") } }
                }
            }
            .padding(16)
        }
        .background(Paint.milk).navigationTitle("安静と家").navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("散歩を始めてよいと、獣医さんに確かめましたか？", isPresented: $ending, titleVisibility: .visible) {
            Button("安静をおわりにする") { pup.resting?.ended = today; done() }
        }
    }

    private func start() { let r = Rest(start: today, days: days); ctx.insert(r); r.pup = pup; done() }
    private func done() { try? ctx.save(); WalkBell.reset(on: bellOn, minute: bellMinute, pups: (try? ctx.fetch(FetchDescriptor<Pup>())) ?? [pup]) }
    private func line(_ a: String, _ b: String) -> some View {
        HStack(alignment: .top, spacing: 10) { Text(a).font(.subheadline.weight(.bold)).frame(width: 100, alignment: .leading); Text(b).font(.subheadline); Spacer(minLength: 0) }
    }
}
