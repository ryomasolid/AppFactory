import SwiftUI

/// はじめて開いたとき。
struct IntroScreen: View {
    @State private var adding = false

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            HStack(spacing: 14) {
                GrubGlyph(stage: .l3).frame(width: 84, height: 84)
                Image(systemName: "arrow.right").foregroundStyle(.secondary)
                GrubGlyph(stage: .pupa).frame(width: 84, height: 84)
                Image(systemName: "arrow.right").foregroundStyle(.secondary)
                GrubGlyph(stage: .adult).frame(width: 84, height: 84)
            }
            .padding(18)
            .background(Palette.sheet, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            Text("ビンこよみ").font(.largeTitle.bold()).foregroundStyle(Palette.soil)
            Text("クワガタ・カブトムシの幼虫を1頭ずつ。\n菌糸ビン・マットの交換日、体重の伸び、\n羽化と後食の予定日まで。")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Spacer()
            Button {
                adding = true
            } label: {
                Text("幼虫を登録する")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .padding(.horizontal, 28)
            Text("記録はこの iPhone の中にだけ保存されます。")
                .font(.footnote).foregroundStyle(.secondary)
                .padding(.bottom, 12)
        }
        .frame(maxWidth: .infinity)
        .background(Palette.floor.ignoresSafeArea())
        .sheet(isPresented: $adding) { GrubForm(grub: nil) }
    }
}
