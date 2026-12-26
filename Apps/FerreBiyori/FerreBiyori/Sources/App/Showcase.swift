import SwiftData
import SwiftUI
import UIKit

/// スクショ用の見本。`-demo` で保存せずに起動する。
/// `-tab N` 最初のタブ／`-worry` あんずの体調が気になる状態／`-share` シェアの画面を開く
@MainActor
enum Showcase {
    nonisolated private static var args: [String] { ProcessInfo.processInfo.arguments }
    nonisolated static var on: Bool { args.contains("-demo") }
    nonisolated static var tab: Int { args.firstIndex(of: "-tab").flatMap { args.indices.contains($0 + 1) ? Int(args[$0 + 1]) : nil } ?? 0 }

    static func fill(_ ctx: ModelContext, now: Date = Date()) {
        let worry = args.contains("-worry")
        let a = Ferret(name: "あんず", coat: .sable, isMale: false, position: 0)
        a.birthday = now.adding(days: -365 * 4 - 70)
        a.welcomed = now.adding(days: -365 * 4 + 20)
        let b = Ferret(name: "こむぎ", coat: .butter, isMale: true, position: 1)
        b.birthday = now.adding(days: -500)
        ctx.insert(a)
        ctx.insert(b)
        UserDefaults.standard.set(a.id.uuidString, forKey: "chosenFerret")

        // 1年ぶんの体重：2月ごろ重く、8月ごろ軽い。
        for f in [a, b] {
            for n in stride(from: 360, through: 0, by: -10) {
                let day = now.adding(days: -n)
                let angle = Double(Calendar.current.ordinality(of: .day, in: .year, for: day)! - 35) / 365 * 2 * .pi
                var g = (f.isMale ? 1450.0 : 860) * (1 + 0.13 * cos(angle)) + Double(n * 7 % 13)
                if worry, f === a, n < 30 { g *= 1 - 0.035 * Double(3 - n / 10) }
                ctx.page(for: f.id, on: day).grams = g.rounded()
            }
        }

        let memos = ["ハンモックから半分落ちたまま寝ていた。", "トンネルを何往復も。最後はへそ天。", "靴下をソファの下に運んでいた。3足目。",
                     "ダンスが止まらない日。", "お風呂場までついてきた。", "爪切り、おやつでなんとか成功。"]
        for n in 0..<21 {
            let p = ctx.page(for: a.id, on: now.adding(days: -n))
            p.meal = .plenty
            p.poop = n == 9 ? .soft : .good
            p.pee = .good
            p.energy = .lively
            p.playMinutes = 90 + (n * 37) % 100
            if n % 2 == 0 { p.memo = memos[(n / 2) % memos.count] }
            if n % 4 == 0 { p.photo = scene(n / 4) }
        }
        var before = FurMap()
        before[.tail] = 1
        ctx.page(for: a.id, on: now.adding(days: -40)).fur = before
        let todayPage = ctx.page(for: a.id, on: now)
        if worry {
            before[.tail] = 2
            before[.rump] = 1
            todayPage.fur = before
            todayPage.energy = .sleepy
            ctx.insert(Wobble(ferretID: a.id, at: now.adding(days: -1), signs: [.stare, .hindLegs], hoursSinceMeal: 6, seconds: 90, note: "起きぬけ。ごはんのあと落ち着いた。"))
            ctx.insert(Wobble(ferretID: a.id, at: now.adding(days: -8), signs: [.stagger], hoursSinceMeal: 5, seconds: 40))
        } else {
            todayPage.fur = FurMap()
        }
        for f in [a, b] {
            for (i, c) in Chore.starters(for: f.id).enumerated() {
                c.lastDone = now.adding(days: -[13, 12, 7, 21, 200, 90][i])
                ctx.insert(c)
            }
        }
    }

    /// 写真のかわりの絵。
    private static func scene(_ i: Int) -> Data? {
        let hues: [Double] = [0.09, 0.45, 0.78, 0.58, 0.02, 0.3]
        let h = hues[i % hues.count]
        let art = ZStack {
            Rectangle().fill(Color(hue: h, saturation: 0.22, brightness: 0.97))
            Circle().fill(Color(hue: h, saturation: 0.38, brightness: 0.93)).frame(width: 520).offset(x: 180, y: 190)
            FerretFace(coat: .sable, size: 330).rotationEffect(.degrees(i.isMultiple(of: 2) ? -8 : 10)).offset(y: 30)
        }
        .frame(width: 640, height: 480).clipped()
        return ImageRenderer(content: art).uiImage?.jpegData(compressionQuality: 0.85)
    }
}
