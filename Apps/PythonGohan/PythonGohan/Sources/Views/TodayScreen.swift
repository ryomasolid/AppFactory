import SwiftData
import SwiftUI

/// 「きょう」：気づき → 次のごはん → 拒食の見守り → 脱皮 → 体重 → ケージ。
struct TodayScreen: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Snake.order) private var snakes: [Snake]
    @AppStorage(Chosen.key) private var chosen = ""

    @State private var mealPreset: Outcome?
    @State private var shedOpen = false
    @State private var climateOpen = false
    @State private var gramsText = ""
    @State private var toast: String?
    @FocusState private var typing: Bool

    private var snake: Snake? { Chosen.find(snakes, chosen) }

    var body: some View {
        NavigationStack {
            ScrollView {
                if let snake {
                    let fast = Fasting.read(snake.tries, snake.masses)
                    let blue = Molting.open(snake.sheds) != nil
                    VStack(spacing: 14) {
                        SnakePicker(all: snakes, chosen: $chosen)
                        signs(snake, fast: fast, blue: blue)
                        // 拒食中は見守りをいちばん上に。
                        if let fast, fast.isOn { fastingBox(fast) }
                        nextMeal(snake, blue: blue)
                        moltBox(snake)
                        weightBox(snake)
                        climateBox(snake)
                    }
                    .padding(16)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.sand.ignoresSafeArea())
            .navigationTitle(snake?.name ?? "きょう")
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("閉じる") { typing = false }
                }
            }
            .overlay(alignment: .bottom) {
                if let toast {
                    Text(toast)
                        .font(.subheadline.bold())
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        .background(.regularMaterial, in: Capsule())
                        .padding(.bottom, 12)
                        .transition(.opacity)
                }
            }
            .sheet(item: $mealPreset) { o in
                if let snake { MealSheet(snake: snake, preset: o) }
            }
            .sheet(isPresented: $shedOpen) {
                if let snake {
                    let open = (snake.molts ?? []).first { $0.shedOn == nil && $0.blueOn != nil }
                    ShedSheet(snake: snake, open: open)
                }
            }
            .sheet(isPresented: $climateOpen) {
                if let snake { ClimateSheet(snake: snake) }
            }
        }
    }

    private func say(_ s: String) {
        withAnimation { toast = s }
        Task {
            try? await Task.sleep(for: .seconds(2))
            withAnimation { if toast == s { toast = nil } }
        }
    }

    // MARK: 気づき

    @ViewBuilder
    private func signs(_ s: Snake, fast: Fasting?, blue: Bool) -> some View {
        let grams = s.masses.last?.g
        let list = ((fast?.signs ?? [])
            + Feeding.signs(s.tries, grams: grams)
            + Molting.signs(s.sheds)
            + Habitat.signs(s.airs, blue: blue)
            + Mass.signs(s.masses, fasting: fast?.isOn == true)).byWeight()
        if list.isEmpty {
            Box {
                Label("気になることはありません", systemImage: "checkmark.seal.fill")
                    .font(.subheadline.bold()).foregroundStyle(Theme.moss)
            }
        } else {
            VStack(spacing: 8) { ForEach(list) { SignRow(sign: $0) } }
        }
    }

    // MARK: 次のごはん

    private func nextMeal(_ s: Snake, blue: Bool) -> some View {
        let grams = s.masses.last?.g
        let plan = Feeding.plan(s.tries, grams: grams)
        let left = Days.between(Date(), plan.due)
        return Box(title: "次のごはん", icon: "fork.knife") {
            HStack(alignment: .firstTextBaseline) {
                Text(plan.why == .first ? "いつでも" : Num.date(plan.due)).font(.title2.bold()).foregroundStyle(Theme.bark)
                if plan.why != .first {
                    Text(Num.until(left)).font(.subheadline.bold()).foregroundStyle(left <= 0 ? Theme.caramel : .secondary)
                }
                Spacer()
                Text("\(plan.every)日おき").font(.footnote).foregroundStyle(.secondary)
            }
            if plan.why == .afterRegurgitation {
                Text("吐き戻したので2週間あけています。").font(.footnote).foregroundStyle(Theme.rust)
            }
            if blue {
                Text("いまは脱皮前。食べないことが多いので、脱皮が終わってからがおすすめです。").font(.footnote).foregroundStyle(Theme.sky)
            }
            if let g = grams {
                let r = Feeding.preyRange(grams: g)
                Text("餌の目安 \(Int(r.lowerBound))〜\(Int(r.upperBound))g（\(Feeding.stageHint(preyGrams: (r.lowerBound + r.upperBound) / 2))くらい）")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            HStack(spacing: 8) {
                ForEach(Outcome.allCases) { o in
                    Button { mealPreset = o } label: {
                        VStack(spacing: 4) {
                            Image(systemName: o.symbol).font(.title3)
                            Text(o.label).font(.caption.bold()).lineLimit(1).minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                    }
                    .buttonStyle(.bordered)
                    .tint(o == .refused ? Theme.bark : Theme.tone(o))
                    .accessibilityIdentifier("meal-\(o.rawValue)")
                }
            }
            if let last = (s.meals ?? []).max(by: { $0.on < $1.on }) {
                Text("前回 \(Num.date(last.on))・\(last.preyText)・\(last.outcome.label)")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    // MARK: 拒食

    private func fastingBox(_ f: Fasting) -> some View {
        Box(title: "拒食の見守り", icon: "hourglass") {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(f.days)").font(.system(size: 40, weight: .bold, design: .rounded)).foregroundStyle(Theme.bark)
                Text("日 食べていない").font(.subheadline).foregroundStyle(.secondary)
                Spacer()
                Text("\(f.misses)回つづけて").font(.footnote).foregroundStyle(.secondary)
            }
            if let loss = f.loss, let a = f.startGrams, let b = f.nowGrams {
                let shown = min(max(loss, 0), 0.15)
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("体重 \(Num.g(a)) → \(Num.g(b))").font(.subheadline.bold()).foregroundStyle(Theme.bark)
                        Spacer()
                        Text(loss > 0 ? "−\(Int((loss * 100).rounded()))%" : "減っていない")
                            .font(.subheadline.bold())
                            .foregroundStyle(loss >= 0.1 ? Theme.rust : loss >= 0.05 ? Theme.honey : Theme.moss)
                    }
                    ProgressView(value: shown, total: 0.15)
                        .tint(loss >= 0.1 ? Theme.rust : loss >= 0.05 ? Theme.honey : Theme.moss)
                    HStack {
                        Text("0%"); Spacer(); Text("5%"); Spacer(); Text("10%"); Spacer(); Text("15%")
                    }
                    .font(.caption2).foregroundStyle(.secondary)
                    Text("体重の減りが 1割までなら見守り、それを超えたら病院へ相談するのが目安です。").font(.caption).foregroundStyle(.secondary)
                }
            } else {
                Text("体重をはかると、拒食で何%減ったかを出します。").font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    // MARK: 脱皮

    private func moltBox(_ s: Snake) -> some View {
        Box(title: "脱皮", icon: "sparkles") {
            switch Molting.phase(s.sheds) {
            case .blue(let day, let since):
                HStack(alignment: .firstTextBaseline) {
                    Text("目が青い \(day)日目").font(.title3.bold()).foregroundStyle(Theme.sky)
                    Spacer()
                    Text("むけるのは \(Num.date(Days.add(Molting.blueToShed, to: since)))ごろ").font(.footnote).foregroundStyle(.secondary)
                }
                Button { shedOpen = true } label: {
                    Label("脱皮した", systemImage: "checkmark").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("shed-done")
            case .clear(let next, let every):
                if let next {
                    HStack(alignment: .firstTextBaseline) {
                        Text(Days.between(Date(), next) < 0 ? "そろそろ脱皮の時期" : "次は \(Num.date(next))ごろ").font(.title3.bold()).foregroundStyle(Theme.bark)
                        Spacer()
                        if let every { Text("ふだん \(every)日おき").font(.footnote).foregroundStyle(.secondary) }
                    }
                } else {
                    Text("脱皮を2回記録すると、次の脱皮の時期を出します。").font(.footnote).foregroundStyle(.secondary)
                }
                HStack(spacing: 8) {
                    Button {
                        context.insert(Molt(blueOn: Date(), snake: s))
                        say("目が青くなった日を記録しました")
                    } label: {
                        Label("目が青くなった", systemImage: "eye").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("went-blue")
                    Button { shedOpen = true } label: {
                        Label("脱皮した", systemImage: "checkmark").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
            }
            if let last = s.sheds.last(where: { $0.shedOn != nil }), let d = last.shedOn {
                Text("前回 \(Num.date(d))\(last.quality.map { "・\($0.short)" } ?? "")").font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    // MARK: 体重

    private func weightBox(_ s: Snake) -> some View {
        Box(title: "体重", icon: "scalemass") {
            if let last = s.masses.last {
                HStack(alignment: .firstTextBaseline) {
                    Text(Num.g(last.g)).font(.title2.bold()).foregroundStyle(Theme.bark)
                    Text(Num.date(last.on)).font(.footnote).foregroundStyle(.secondary)
                    Spacer()
                    if let c = Mass.monthChange(s.masses) {
                        Text("1か月 \(Num.pct(c))").font(.footnote.bold()).foregroundStyle(c <= -0.05 ? Theme.rust : .secondary)
                    }
                }
            }
            HStack {
                TextField("きょうの体重", text: $gramsText)
                    .keyboardType(.numberPad)
                    .focused($typing)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("grams")
                Text("g").foregroundStyle(.secondary)
                Button("記録") {
                    guard let g = Num.read(gramsText), g > 10, g < 10000 else { return }
                    context.insert(Weigh(grams: g, snake: s))
                    gramsText = ""
                    typing = false
                    say("体重 \(Num.g(g)) を記録しました")
                }
                .buttonStyle(.borderedProminent)
                .disabled(Num.read(gramsText) == nil)
                .accessibilityIdentifier("save-grams")
            }
        }
    }

    // MARK: ケージ

    private func climateBox(_ s: Snake) -> some View {
        Box(title: "ケージの温度", icon: "thermometer.medium") {
            if let a = s.airs.last {
                HStack(spacing: 0) {
                    reading("ホット側", Num.c(a.hot), Habitat.hotRange.contains(a.hot))
                    reading("クール側", Num.c(a.cool), Habitat.coolRange.contains(a.cool))
                    reading("湿度", a.humidity.map { "\(Int($0))%" } ?? "—", a.humidity.map { Habitat.humidRange.contains($0) } ?? true)
                }
                Text("\(Num.date(a.at))にはかった").font(.caption).foregroundStyle(.secondary)
            }
            Button { climateOpen = true } label: {
                Label("温度と湿度を記録", systemImage: "square.and.pencil").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("open-climate")
        }
    }

    private func reading(_ label: String, _ value: String, _ ok: Bool) -> some View {
        VStack(spacing: 2) {
            Text(label).font(.caption2).foregroundStyle(.secondary)
            Text(value).font(.headline).foregroundStyle(ok ? Theme.bark : Theme.honey)
        }
        .frame(maxWidth: .infinity)
    }
}
