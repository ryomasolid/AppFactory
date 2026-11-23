import SwiftUI

/// はじめて開いたとき。
struct WelcomeView: View {
    @State private var adding = false

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            HogDrawing()
                .frame(width: 170, height: 170)
                .padding(20)
                .background(Palette.panel, in: Circle())
            Text("はりぬく").font(.largeTitle.bold()).foregroundStyle(Palette.ink)
            Text("ケージの温度を朝と夜に記録して、\n擬似冬眠の冷えこみに先回り。\n体重・ゆうべのごはん・お世話もいっしょに。")
                .font(.callout)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Spacer()
            Button { adding = true } label: {
                Text("うちの子を登録する")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .padding(.horizontal, 32)
            .accessibilityIdentifier("start")
            Text("記録はこの iPhone の中だけに保存されます。")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.bottom, 14)
        }
        .frame(maxWidth: .infinity)
        .background(Palette.cream.ignoresSafeArea())
        .sheet(isPresented: $adding) { HogEditor(hog: nil) }
    }
}
