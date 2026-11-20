import SwiftData
import SwiftUI

/// 画面の上に出す「いまの子」の切り替え。
struct BunnyBar: View {
    let bunnies: [Bunny]
    @Binding var currentID: String

    var body: some View {
        if bunnies.count > 1 {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(bunnies) { b in
                        let on = b.key.uuidString == (Current.bunny(in: bunnies, id: currentID)?.key.uuidString ?? "")
                        Button {
                            currentID = b.key.uuidString
                        } label: {
                            HStack(spacing: 6) {
                                BunnyBadge(bunny: b, size: 26)
                                Text(b.name).font(.subheadline.weight(on ? .bold : .regular))
                            }
                            .padding(.vertical, 6)
                            .padding(.horizontal, 10)
                            .background(on ? Tone.carrot.opacity(0.2) : Tone.card, in: Capsule())
                            .foregroundStyle(Tone.cocoa)
                        }
                        .accessibilityIdentifier("pick-\(b.name)")
                    }
                }
            }
        }
    }
}
