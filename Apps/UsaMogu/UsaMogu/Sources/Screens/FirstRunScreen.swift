import SwiftUI

/// はじめて開いたとき。
struct FirstRunScreen: View {
    @State private var showForm = false

    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            BunnyFace(lop: true)
                .frame(width: 160, height: 160)
                .padding(20)
                .background(Tone.card, in: Circle())
            Text("うさもぐ")
                .font(.largeTitle.bold())
                .foregroundStyle(Tone.cocoa)
            Text("ペレット・牧草・うんちを朝夜チェックして、\nうっ滞のサインを早めに。\n体重・換毛期・爪切りもいっしょに。")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Spacer()
            Button {
                showForm = true
            } label: {
                Text("うちの子を登録する")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .padding(.horizontal, 28)
            Text("記録はこの iPhone の中だけに保存されます。")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.bottom, 12)
        }
        .frame(maxWidth: .infinity)
        .background(Tone.cream.ignoresSafeArea())
        .sheet(isPresented: $showForm) { BunnyForm(bunny: nil) }
    }
}
