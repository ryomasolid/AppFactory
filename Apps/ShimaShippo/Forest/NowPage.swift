import SwiftUI

struct NowPage: View {
    var c: Chipmunk
    @State private var writing = false

    var body: some View {
        let today = Date.now, n = c.note(on: today)
        ScrollView {
            VStack(spacing: 16) {
                hero(n)
                Button(n == nil ? "きょうを つける" : "きょうを 書きなおす", systemImage: "pencil") { writing = true }.buttonStyle(BigLeafButton()).accessibilityIdentifier("today")
                ForEach(SeasonRing.words(for: c, today: today)) { WordCard(word: $0) }
                HStack(spacing: 12) {
                    let r = c.notes.last { $0.room != nil }
                    tile("部屋の温度", r?.room.map { Num.show($0) + "℃" } ?? "—", r?.room.map { SeasonRing.Room($0).label } ?? "まだ", r?.room.map { Twig.of(SeasonRing.Room($0)) } ?? Twig.dim, r?.day)
                    let w = c.notes.last { $0.grams != nil }
                    tile("体重", w?.grams.map { Num.show($0) + "g" } ?? "—", change(), Twig.acorn, w?.day)
                }
                if let n, !n.memo.isEmpty || n.photo != nil { NoteBody(n: n).leaf() }
                nextStep
            }
            .padding(18)
        }
        .background(Twig.paper).navigationTitle(c.name).navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $writing) { NoteForm(c: c, day: today) }
    }

    private func hero(_ n: Note?) -> some View {
        let m = n?.mood ?? c.notes.last { $0.mood != nil }?.mood ?? .normal
        return HStack(spacing: 14) {
            Squirrel(mood: m, asleep: n?.sleep == .nested || n?.sleep == .cold).frame(width: 142, height: 142)
            VStack(alignment: .leading, spacing: 8) {
                Text(n?.mood == nil ? "さいごの きげん" : "きょうの きげん").font(.caption.bold()).foregroundStyle(Twig.dim)
                Text(m.label).font(.system(.title, design: .serif, weight: .black))
                if let s = n?.sleep { Label(s.label, systemImage: s == .lively ? "hare.fill" : s == .cold ? "snowflake" : "zzz").font(.subheadline) }
                if let b = c.birthday { let d = Cal.g.dateComponents([.year, .month], from: b, to: .now); Text("\(d.year ?? 0)歳 \(d.month ?? 0)か月").font(.subheadline).foregroundStyle(Twig.dim) }
            }
            Spacer(minLength: 0)
        }.leaf(Twig.leaf)
    }

    private func tile(_ t: String, _ v: String, _ s: String, _ col: Color, _ d: Date?) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(t).font(.caption.bold()).foregroundStyle(Twig.dim)
            Text(v).font(.system(size: 30, weight: .black, design: .rounded)).lineLimit(1).minimumScaleFactor(0.6)
            Text(s).font(.subheadline.bold()).foregroundStyle(col)
            Text(d.map(Cal.text) ?? " ").font(.caption2).foregroundStyle(Twig.dim)
        }.leaf()
    }

    private func change() -> String {
        let w = c.notes.compactMap(\.grams).suffix(2)
        guard w.count == 2, let a = w.first, let b = w.last else { return c.notes.contains { $0.grams != nil } ? "1回目" : "まだ" }
        return a == b ? "前と同じ" : "前より \(b > a ? "+" : "−")\(Num.show(abs(b - a)))g"
    }

    private var nextStep: some View {
        let m = Cal.g.component(.month, from: .now)
        let t: (String, String) = switch m {
        case 9...11: ("秋：ためこみの季節", "食べものを 運ぶ量が ふえ、気が荒くなる子がいます。朝晩の 室温に注意。")
        case 12, 1, 2: ("冬：あたたかく 明るく", "20℃以上と、昼の明るさを たもつと 冬眠しかけを防げます。夜中と明け方の 室温を いちど確かめて。")
        case 3...5: ("春：おだやかに もどるころ", "荒ぶる時期が おわる子が 多い季節。手からの おやつを、もう一度 すこしずつ。")
        default: ("夏：28℃をこえない工夫", "風の通る場所へ。生ものは とくに 早く いたみます。")
        }
        return VStack(alignment: .leading, spacing: 8) { Text(t.0).heading(); Text(t.1).font(.subheadline) }.leaf()
    }
}

struct NoteBody: View {
    var n: Note
    @Environment(Burrow.self) private var burrow
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                if let m = n.mood { Label(m.label, systemImage: m.face).foregroundStyle(m == .prickly ? Twig.acorn : m == .normal ? Twig.moss : Twig.of(m)) }
                if let r = n.room { Text("\(Num.show(r))℃") }
                if let g = n.grams { Text("\(Num.show(g))g") }
                if n.tidied { Image(systemName: "sparkles").accessibilityLabel("巣箱を片づけた") }
            }.font(.subheadline.bold())
            if let s = n.sleep, s != .lively { Text(s.label).font(.subheadline) }
            if !n.memo.isEmpty { Text(n.memo) }
            if let i = burrow.picture(n.photo) { Image(uiImage: i).resizable().scaledToFill().frame(maxWidth: .infinity).frame(height: 190).clipShape(RoundedRectangle(cornerRadius: 12)).accessibilityLabel("写真") }
        }
    }
}
