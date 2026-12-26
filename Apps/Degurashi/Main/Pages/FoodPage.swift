import SwiftUI

struct FoodDot: View {
    var light: Food.Light
    var body: some View {
        Image(systemName: ["checkmark.circle.fill", "exclamationmark.triangle.fill", "xmark.octagon.fill"][light.rawValue])
            .foregroundStyle([Wood.moss, Color(red: 0.82, green: 0.56, blue: 0.10), Wood.stop][light.rawValue]).accessibilityLabel(light.title)
    }
}

/// 食べもの早見。迷ったときにすぐ探せるように。
struct FoodPage: View {
    @State private var word = ""
    var body: some View {
        NavigationStack {
            List {
                ForEach(Food.Light.allCases, id: \.self) { light in
                    let foods = Food.all.filter { $0.light == light && (word.isEmpty || $0.name.localizedStandardContains(word)) }
                    if !foods.isEmpty {
                        Section(light.title) {
                            ForEach(foods) { f in
                                HStack(alignment: .top, spacing: 12) {
                                    FoodDot(light: light).font(.title3)
                                    VStack(alignment: .leading, spacing: 3) { Text(f.name).font(.headline); Text(f.why).font(.subheadline).foregroundStyle(Wood.soft) }
                                }
                                .accessibilityElement(children: .combine)
                            }
                        }
                    }
                }
                Section { } footer: { Text("健康なおとなのデグー向けの一般的な目安です。のっていないものや持病がある子は、かかりつけの病院に確かめてください。") }
            }
            .scrollContentBackground(.hidden).background(Wood.paper)
            .searchable(text: $word, prompt: "食べものの名前")
            .navigationTitle("食べもの早見")
        }
    }
}
