import SwiftUI

/// はじめて開いたとき。
struct Onboarding: View {
    @State private var editing = false

    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            CatFace()
                .frame(width: 150, height: 150)
                .padding(24)
                .background(Look.card, in: Circle())
            Text("ねこちっこ").font(.largeTitle.bold()).foregroundStyle(Look.text)
            Text("おしっこの回数と大きさを、\nその子の「ふだん」とくらべて。\n膀胱炎・尿石・腎臓病のサインに早く気づく。")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Spacer()
            Button { editing = true } label: {
                Text("うちの猫を登録する")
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
        .background(Look.sand.ignoresSafeArea())
        .sheet(isPresented: $editing) { CatEditor(cat: nil) }
    }
}
