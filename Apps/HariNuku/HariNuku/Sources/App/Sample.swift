import Foundation
import SwiftData
import SwiftUI

/// スクショ用の見本データ。
/// `-sample` 見本を入れる／`-tab N` 最初に開くタブ／`-sampleAlert` くりのケージが明け方 19.5℃／`-second` もなかを選ぶ
enum Sample {
    private static var args: [String] { ProcessInfo.processInfo.arguments }
    static var isOn: Bool { args.contains("-sample") }
    /// `-openAlbum` アルバムを開いて始める／`-openCard` 絵はがきまで開く（どちらも `-sample -samplePhotos` と使う）
    static var opensAlbum: Bool { isOn && (args.contains("-openAlbum") || args.contains("-openCard")) }
    static var opensCard: Bool { isOn && args.contains("-openCard") }

    static var startTab: Int {
        guard let i = args.firstIndex(of: "-tab"), i + 1 < args.count else { return 0 }
        return Int(args[i + 1]) ?? 0
    }

    @MainActor
    static func fill(_ ctx: ModelContext, now: Date = Date()) {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        func at(_ back: Int, _ hour: Int, _ minute: Int = 0) -> Date {
            let day = cal.date(byAdding: .day, value: -back, to: today)!
            return cal.date(bySettingHour: hour, minute: minute, second: 0, of: day)!
        }
        let cold = args.contains("-sampleAlert")

        let kuri = Hedgehog(name: "くり", sex: .male, birthday: cal.date(byAdding: .month, value: -20, to: today), position: 0)
        let monaka = Hedgehog(name: "もなか", sex: .female, birthday: cal.date(byAdding: .month, value: -7, to: today), position: 1)
        ctx.insert(kuri)
        ctx.insert(monaka)
        UserDefaults.standard.set((args.contains("-second") ? monaka : kuri).uid.uuidString, forKey: Current.key)

        // 温度：朝6時ごろ・夜22時ごろの2回。明け方のほうが1〜2℃低い。
        for back in 1...14 {
            let wobble = Double((back * 7) % 5) * 0.3
            ctx.insert(RoomReading(at: at(back, 6, 10), celsius: 24.6 + wobble, humidity: 52 + Double(back % 4), hog: kuri))
            ctx.insert(RoomReading(at: at(back, 22, 5), celsius: 26.4 + wobble * 0.6, humidity: 48 + Double(back % 3), hog: kuri))
            ctx.insert(RoomReading(at: at(back, 6, 30), celsius: 25.2 + wobble * 0.5, humidity: 55, hog: monaka))
            ctx.insert(RoomReading(at: at(back, 21, 40), celsius: 26.8, humidity: 50, hog: monaka))
        }
        if cold {
            ctx.insert(RoomReading(at: at(0, 5, 40), celsius: 19.5, humidity: 44, hog: kuri))
        } else {
            ctx.insert(RoomReading(at: at(0, 6, 20), celsius: 25.4, humidity: 53, hog: kuri))
            // 夜に開いたら、寝る前の1回も入れておく。
            if cal.component(.hour, from: now) >= 18 {
                ctx.insert(RoomReading(at: now.addingTimeInterval(-900), celsius: 25.8, humidity: 52, hog: kuri))
            }
        }
        ctx.insert(RoomReading(at: at(0, 6, 45), celsius: 25.8, humidity: 54, hog: monaka))

        // ゆうべまでの14晩。
        for back in 1...14 {
            let wheel: WheelRun = back % 3 == 0 ? .some : .lots
            let ate = 17.0 + Double((back * 5) % 4)
            if !(cold && back == 1) {
                ctx.insert(NightNote(night: at(back, 0), served: 25, left: 25 - ate, worms: 4, wheel: wheel, hog: kuri))
            }
            let n = NightNote(night: at(back, 0), served: 20, left: 20 - (13 + Double(back % 3)), worms: 3, wheel: .lots, hog: monaka)
            if back == 2 { n.quillsOut = true }
            ctx.insert(n)
        }
        if cold {
            // 冷えた夜は食べる量が落ちる。
            ctx.insert(NightNote(night: at(1, 0), served: 25, left: 17, worms: 2, wheel: .none, hog: kuri))
        }
        if args.contains("-samplePhotos") {
            let memos = ["毛布にもぐってごきげん", "回し車を5分も走っていた", "はじめて手の上で寝た", "おやつを見つけた顔", "おふろのあと", "まんまるになって寝ている"]
            for (i, n) in (kuri.nights ?? []).sorted(by: { $0.night > $1.night }).prefix(memos.count).enumerated() {
                n.photo = picture(i)
                n.memo = memos[i]
            }
        }

        // 体重：2〜3日おき・2か月。くりはほぼ横ばい、もなかは育ち盛り。
        for back in stride(from: 60, through: 0, by: -3) {
            let kuriG = 418 + Double((back / 3 * 5) % 9) - (cold && back == 0 ? 14 : 0)
            ctx.insert(Weighing(on: at(back, 8), grams: kuriG, hog: kuri))
            ctx.insert(Weighing(on: at(back, 8, 20), grams: 330 - Double(back) * 0.9, hog: monaka))
        }

        // お世話。
        let done: [(CareKind, Int)] = [(.nails, 26), (.bath, 31), (.bedding, 5), (.wheelWash, 1), (.checkup, 120)]
        for (k, back) in done {
            ctx.insert(CareDone(on: at(back, 20), kind: k, hog: kuri))
            ctx.insert(CareDone(on: at(back + 3, 20), kind: k, hog: monaka))
        }
    }

    /// アルバムの見本の絵（写真の代わり）。
    @MainActor
    private static func picture(_ i: Int) -> Data? {
        let sky: [UInt32] = [0xF6D9B8, 0xCFE3F2, 0xDDEBCF, 0xF3CFCB, 0xE2D7EF, 0xF7E6A9]
        let floor: [UInt32] = [0xD9A877, 0x9FC2DB, 0xAFCB93, 0xDDA29B, 0xB9A5D3, 0xE0C060]
        let size: [CGFloat] = [330, 270, 380, 300, 350, 290]
        let art = ZStack(alignment: .bottom) {
            Color(light: sky[i], dark: sky[i])
            Color(light: floor[i], dark: floor[i]).frame(height: 120)
            HogDrawing().frame(width: size[i], height: size[i]).scaleEffect(x: i % 2 == 0 ? 1 : -1).padding(.bottom, 10)
        }
        .frame(width: 440, height: 440).clipped()
        let r = ImageRenderer(content: art.environment(\.colorScheme, .light))
        r.scale = 2
        return r.uiImage?.jpegData(compressionQuality: 0.85)
    }
}
