import SwiftUI

@main
struct ShimaShippoApp: App {
    @State private var burrow = Stage.burrow()
    @State private var ads = AdBranch()

    var body: some Scene {
        WindowGroup { Entrance().environment(burrow).environment(ads).tint(Twig.moss).foregroundStyle(Twig.bark) }
    }
}

private struct Entrance: View {
    @Environment(Burrow.self) private var burrow
    @Environment(AdBranch.self) private var ads
    @State private var tab = Stage.page

    var body: some View {
        if let c = burrow.current {
            TabView(selection: $tab) {
                page(0, "いま", "sun.max.fill") { NowPage(c: c) }
                page(1, "季節", "circle.dashed") { SeasonPage(c: c) }
                page(2, "手帳", "book.pages.fill") { NotesPage(c: c) }
                page(3, "ごはん", "basket.fill") { FoodPage(c: c) }
                page(4, "巣箱", "shippingbox.fill") { NestPage() }
            }
            .task { await ads.grow() }
        } else {
            Welcome()
        }
    }

    private func page(_ n: Int, _ t: String, _ icon: String, @ViewBuilder _ v: @escaping () -> some View) -> some View {
        NavigationStack { AdRoot(content: v()) }.tabItem { Label(t, systemImage: icon) }.tag(n)
    }
}

/// 中身と広告を縦に分ける。広告が来るまでは中身だけ。
struct AdRoot<C: View>: View {
    var content: C
    @Environment(AdBranch.self) private var ads
    var body: some View {
        VStack(spacing: 0) {
            content.frame(maxHeight: .infinity)
            if ads.unit != nil { BranchBanner().background(Twig.paper) }
        }
        .background(Twig.paper.ignoresSafeArea())
    }
}

private struct Welcome: View {
    @State private var open = false
    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            Squirrel(mood: .sweet).frame(width: 250, height: 250)
            Text("しましっぽ").font(.system(size: 42, weight: .black, design: .serif)).foregroundStyle(Twig.moss)
            Text("秋に荒ぶっても、春にはもどる。\nシマリスの1年を、輪にして残す手帳です。").multilineTextAlignment(.center)
            Spacer()
            Button("手帳をひらく") { open = true }.buttonStyle(BigLeafButton()).accessibilityIdentifier("begin")
        }
        .padding(28).frame(maxWidth: .infinity, maxHeight: .infinity).background(Twig.paper).sheet(isPresented: $open) { ProfileForm(old: nil) }
    }
}
