import SwiftData
import SwiftUI

/// 「ごはん」：12週の食べた・食べないの並び → 数字 → ぜんぶの記録。
struct MealsScreen: View {
    @Query(sort: \Snake.order) private var snakes: [Snake]
    @AppStorage(Chosen.key) private var chosen = ""
    @Environment(\.modelContext) private var context
    @State private var editing: Meal?
    @State private var adding = false

    private var snake: Snake? { Chosen.find(snakes, chosen) }

    var body: some View {
        NavigationStack {
            List {
                if let snake {
                    let meals = (snake.meals ?? []).sorted { $0.on > $1.on }
                    Section {
                        SnakePicker(all: snakes, chosen: $chosen)
                        WeeksStrip(tries: snake.tries)
                        summary(snake.tries)
                    }
                    .listRowBackground(Theme.card)
                    Section("記録") {
                        if meals.isEmpty {
                            Text("「きょう」の 食べた／食べなかった から記録できます。").font(.footnote).foregroundStyle(.secondary)
                        }
                        ForEach(meals) { m in
                            Button { editing = m } label: { MealLine(meal: m) }
                        }
                        .onDelete { idx in idx.map { meals[$0] }.forEach(context.delete) }
                    }
                    .listRowBackground(Theme.card)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.sand.ignoresSafeArea())
            .navigationTitle("ごはん")
            .toolbar {
                Button { adding = true } label: { Image(systemName: "plus") }.accessibilityLabel("ごはんを記録")
            }
            .sheet(item: $editing) { m in
                if let snake { MealSheet(snake: snake, editing: m) }
            }
            .sheet(isPresented: $adding) {
                if let snake { MealSheet(snake: snake) }
            }
        }
    }

    private func summary(_ tries: [FeedTry]) -> some View {
        let recent = tries.suffix(10)
        let ate = recent.filter { $0.outcome == .ate }.count
        let lastAte = tries.last { $0.outcome == .ate }?.on
        return HStack(spacing: 0) {
            figure("直近10回で食べた", recent.isEmpty ? "—" : "\(ate)/\(recent.count)回")
            figure("最後に食べた", lastAte.map { "\(Days.between($0, Date()))日前" } ?? "—")
            figure("吐き戻し（90日）", "\(tries.filter { $0.outcome == .regurgitated && Days.between($0.on, Date()) <= 90 }.count)回")
        }
    }

    private func figure(_ label: String, _ value: String) -> some View {
        VStack(spacing: 3) {
            Text(value).font(.headline).foregroundStyle(Theme.bark)
            Text(label).font(.caption2).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }
}

/// 12週を1列＝1週で並べ、あげた日に印をつける。
struct WeeksStrip: View {
    let tries: [FeedTry]
    private let weeks = 12

    var body: some View {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let start = Days.add(-(weeks * 7 - 1), to: today)
        let byDay = Dictionary(tries.map { (cal.startOfDay(for: $0.on), $0.outcome) }, uniquingKeysWith: { a, b in a == .ate || b == .ate ? .ate : b })
        VStack(alignment: .leading, spacing: 6) {
            Text("この12週").font(.caption.bold()).foregroundStyle(.secondary)
            HStack(spacing: 3) {
                ForEach(0..<weeks, id: \.self) { w in
                    VStack(spacing: 3) {
                        ForEach(0..<7, id: \.self) { d in
                            let day = Days.add(w * 7 + d, to: start)
                            cell(byDay[day], future: day > today)
                        }
                    }
                }
            }
            HStack(spacing: 12) {
                legend(.ate); legend(.refused); legend(.regurgitated)
            }
            .font(.caption2).foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func cell(_ o: Outcome?, future: Bool) -> some View {
        RoundedRectangle(cornerRadius: 3)
            .fill(color(o).opacity(future ? 0 : 1))
            .frame(maxWidth: .infinity)
            .aspectRatio(1, contentMode: .fit)
    }

    private func color(_ o: Outcome?) -> Color {
        switch o {
        case .ate: Theme.moss
        case .refused: Theme.honey.opacity(0.55)
        case .regurgitated: Theme.rust
        case nil: Theme.bark.opacity(0.07)
        }
    }

    private func legend(_ o: Outcome) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 2).fill(color(o)).frame(width: 10, height: 10)
            Text(o.label)
        }
    }
}

struct MealLine: View {
    let meal: Meal

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: meal.outcome.symbol)
                .foregroundStyle(meal.outcome == .refused ? Color.secondary : Theme.tone(meal.outcome))
                .font(.title3)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(Num.date(meal.on))　\(meal.outcome.label)").font(.subheadline.bold()).foregroundStyle(Theme.bark)
                Text(meal.memo.isEmpty ? meal.preyText : "\(meal.preyText)・\(meal.memo)").font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
        }
    }
}
