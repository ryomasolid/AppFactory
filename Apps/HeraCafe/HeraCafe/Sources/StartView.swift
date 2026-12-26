import SwiftUI

/// いつもの量 → 目標 → ペース。計画の作りなおしにも使う。
struct StartView: View {
    @Environment(Keeper.self) private var keeper
    @Environment(\.dismiss) private var dismiss
    var redo = false
    @State private var page = 0
    @State private var cups: [String: Int] = [:]
    @State private var goal = 100
    @State private var percent = 10

    private var base: Int { Drink.shelf.reduce(0) { $0 + $1.mg() * (cups[$1.id] ?? 0) } }
    private var plan: Stairs { Stairs(start: keeper.today, base: base, goal: min(goal, base), percent: percent) }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    switch page {
                    case 0: hello
                    case 1: usual
                    default: target
                    }
                }
                .padding(22)
            }
            foot
        }
        .background(Bean.cream.ignoresSafeArea())
    }

    private var half: Int { base / 2 / 5 * 5 }

    private var goals: [Int] {
        let all: Set<Int> = [half, 200, 100, 0]
        return all.filter { $0 < base }.sorted(by: >)
    }

    private func goalNote(_ g: Int) -> String {
        if g == half { return "いまの半分" }
        if g == 0 { return "デカフェ中心の毎日に" }
        return "コーヒー 約" + String(format: "%.1f", Double(g) / 90) + "杯"
    }

    private var hello: some View {
        VStack(spacing: 20) {
            Mug(fill: 0.62).frame(width: 190).padding(.top, 50)
            Text("へらカフェ").font(.largeTitle.bold())
            Text("カフェインを、1週間に1段ずつ。\nやめるのではなく、へらす手帳です。").multilineTextAlignment(.center).foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 16) {
                Label("いつもの量から、無理のない階段をつくる", systemImage: "stairs")
                Label("飲んだらワンタップ。きょうの残りがわかる", systemImage: "mug.fill")
                Label("頭痛や眠気がつらい週は、その段で休める", systemImage: "pause.circle.fill")
            }
            .font(.callout).tray()
            Text("記録はこの iPhone の中だけに保存します。\nこのアプリは診断や治療をするものではありません。").font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    private var usual: some View {
        Group {
            Text("ふだん、1日にどれくらい飲みますか？").font(.title2.bold())
            VStack(spacing: 4) {
                ForEach(Drink.shelf.filter { $0.id != "decaf" }) { d in
                    HStack {
                        Image(systemName: d.icon).foregroundStyle(Bean.coffee).frame(width: 28)
                        VStack(alignment: .leading) {
                            Text(d.name).font(.subheadline.weight(.semibold))
                            Text("\(d.ml)ml・\(d.mg())mg").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("\(cups[d.id] ?? 0)").font(.title3.bold()).monospacedDigit()
                        Stepper(d.name, value: Binding { cups[d.id] ?? 0 } set: { cups[d.id] = $0 }, in: 0...12).labelsHidden().accessibilityIdentifier("cup-\(d.id)")
                    }
                    .padding(.vertical, 5)
                }
            }
            .tray()
            Text("量はめやすです。いれ方や商品でかわります。").font(.caption).foregroundStyle(.secondary)
        }
    }

    private var target: some View {
        Group {
            Text("どこまで、どんなペースで？").font(.title2.bold())
            VStack(alignment: .leading, spacing: 12) {
                Heading("目標（1日）")
                ForEach(goals, id: \.self) { g in
                    choice(g == 0 ? "ゼロにする" : "\(g)mg まで", goalNote(g), goal == g) { goal = g }
                }
            }
            .tray()
            VStack(alignment: .leading, spacing: 12) {
                Heading("ペース")
                choice("ゆっくり", "1週間に10%ずつ。はじめての人に", percent == 10) { percent = 10 }
                choice("ふつう", "1週間に15%ずつ", percent == 15) { percent = 15 }
                choice("はやめ", "1週間に25%ずつ。頭痛が出やすくなります", percent == 25) { percent = 25 }
            }
            .tray()
            VStack(alignment: .leading, spacing: 8) {
                Heading("あなたの階段")
                MiniStairs(steps: plan.steps, today: plan.start).frame(height: 110)
                Text("\(base)mg から \(plan.goal)mg へ。\(DayNo.full(plan.arrival)) に目標の段へ。").font(.subheadline)
            }
            .tray()
            Text("妊娠中・授乳中の人、持病や薬がある人は、先に医師に相談してください。").font(.caption).foregroundStyle(.secondary)
        }
    }

    private func choice(_ t: String, _ sub: String, _ on: Bool, _ act: @escaping () -> Void) -> some View {
        Button(action: act) {
            HStack {
                Image(systemName: on ? "largecircle.fill.circle" : "circle").foregroundStyle(Bean.mint)
                Text(t).fontWeight(.semibold)
                Spacer()
                Text(sub).font(.caption).foregroundStyle(.secondary)
            }
            .contentShape(.rect)
            .frame(minHeight: 34)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private var foot: some View {
        VStack(spacing: 8) {
            if page == 1 { Text("いつもの量 \(base)mg").font(.title3.bold()).foregroundStyle(base > 400 ? Bean.berry : Bean.coffee) }
            HStack {
                if page > 0 || redo { Button(page > (redo ? 1 : 0) ? "もどる" : "やめる") { if page > (redo ? 1 : 0) { page -= 1 } else { dismiss() } }.frame(width: 80) }
                Button(action: go) { Text(["はじめる", "つぎへ", "この階段ではじめる"][page]).font(.headline).frame(maxWidth: .infinity, minHeight: 34) }
                    .buttonStyle(.borderedProminent)
                    .disabled(page == 1 && base < 20)
                    .accessibilityIdentifier("next")
            }
        }
        .padding(16)
        .background(Bean.milk)
        .onAppear { if redo { page = max(page, 1) } }
    }

    private func go() {
        if page == 1 { goal = half }
        if page < 2 { page += 1 } else {
            keeper.book.stairs = plan
            if redo { dismiss() }
        }
    }
}

/// 段を下りていく小さな図。
struct MiniStairs: View {
    var steps: [Stairs.Step]
    var today: Int

    var body: some View {
        let top = max(1, steps.map(\.limit).max() ?? 1)
        let now = steps.last { $0.from <= today }?.id
        GeometryReader { g in
            HStack(alignment: .bottom, spacing: 3) {
                ForEach(steps) { s in
                    UnevenRoundedRectangle(topLeadingRadius: 5, topTrailingRadius: 5)
                        .fill(s.id == now ? Bean.mint : s.id < now ?? 0 ? Bean.coffee.opacity(0.35) : Bean.foam)
                        .frame(height: 8 + (g.size.height - 8) * Double(s.limit) / Double(top))
                }
            }
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .accessibilityElement()
        .accessibilityLabel("\(steps.count)段の階段")
    }
}
