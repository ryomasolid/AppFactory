import StoreKit
import SwiftUI

/// きょうの1枚。書いたそばから保存される。
struct TodayPage: View {
    @EnvironmentObject private var binder: Binder
    @Environment(\.scenePhase) private var phase
    @Environment(\.requestReview) private var requestReview
    @AppStorage("reviewStep") private var reviewStep = 0
    @State private var key = DayKey.of(Date())
    @State private var settings = false

    var body: some View {
        let hints = Hints.all(degus: binder.degus, leaves: Array(binder.leaves.values), today: key)
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    birthday
                    ForEach(hints) { h in
                        VStack(alignment: .leading, spacing: 6) {
                            Label(h.title, systemImage: h.strong ? "cross.circle.fill" : "info.circle.fill").font(.headline).foregroundStyle(h.strong ? Wood.stop : Wood.rust)
                            Text(h.text).font(.subheadline)
                        }
                        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                        .background((h.strong ? Wood.stop : Wood.rust).opacity(0.10), in: RoundedRectangle(cornerRadius: 14))
                    }
                    LeafEditor(key: key).id(key)
                }
                .padding(16)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Wood.paper)
            .navigationTitle(title(key))
            .toolbar { Button { settings = true } label: { Image(systemName: "house.fill") }.accessibilityLabel("設定").accessibilityIdentifier("settings") }
        }
        .sheet(isPresented: $settings) { HomePage() }
        .onChange(of: phase) { _, p in
            if p == .active { key = DayKey.of(Date()) }
        }
        .onChange(of: binder.leaves.count) { old, new in
            guard !Demo.on, new > old, let step = [45, 14, 4].first(where: { new >= $0 }), step > reviewStep, !hints.contains(where: \.strong) else { return }
            reviewStep = step
            // 書いている途中をさえぎらないよう、少し待つ。
            Task { try? await Task.sleep(for: .seconds(6)); requestReview() }
        }
    }

    @ViewBuilder private var birthday: some View {
        ForEach(binder.degus.filter { d in
            guard let b = d.born else { return false }
            return title(DayKey.of(b), "MMdd") == title(key, "MMdd") && DayKey.of(b) < key
        }) { d in
            Text("🎂 きょうは\(d.name)の誕生日です").font(.headline).padding(14).frame(maxWidth: .infinity).background(Wood.grass.opacity(0.5), in: RoundedRectangle(cornerRadius: 14))
        }
    }
}
