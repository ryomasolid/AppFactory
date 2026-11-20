import Foundation
import SwiftData

/// App Store のスクショ用の見本。
/// `-sample` 見本を入れる／`-tab N` 最初のタブ／`-open CODE` その個体の画面を開く
enum Showcase {
    private static var argv: [String] { ProcessInfo.processInfo.arguments }
    static var enabled: Bool { argv.contains("-sample") }

    static var tab: Int { value(after: "-tab").flatMap(Int.init) ?? 0 }

    static var openCode: String? { value(after: "-open") }

    private static func value(after flag: String) -> String? {
        guard let i = argv.firstIndex(of: flag), argv.indices.contains(i + 1) else { return nil }
        return argv[i + 1]
    }

    @MainActor
    static func populate(_ ctx: ModelContext, now: Date = Date()) {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        func back(_ days: Int) -> Date { cal.date(byAdding: .day, value: -days, to: today)! }

        // オオクワガタ（能勢YG）の3齢。1本目→2本目→3本目と替えてきた。
        let ookuwa: [(String, Gender, [Double?], Int)] = [
            ("OK-01", .male, [nil, 14.2, 26.8], 84),
            ("OK-02", .male, [nil, 13.1, 24.5], 92),
            ("OK-03", .female, [nil, 8.4, 11.9], 70),
            ("OK-04", .male, [nil, 12.6, 22.1], 40),
            ("OK-05", .female, [nil, 7.9, 10.8], 25),
        ]
        for (code, gender, weights, lastBack) in ookuwa {
            let g = Grub(code: code, species: .ookuwa, line: "能勢YG 2026", gender: gender, stage: .l3, hatchedOn: back(250), stageSince: back(150))
            ctx.insert(g)
            let dates = [back(230), back(lastBack + 95), back(lastBack)]
            for (i, w) in weights.enumerated() {
                ctx.insert(BottleSwap(on: dates[i], medium: .fungus, sizeCC: i == 2 && gender == .male ? 1400 : 800, grams: w, grub: g))
            }
        }
        if let first = try? ctx.fetch(FetchDescriptor<Grub>()).first(where: { $0.code == "OK-02" }) {
            let p = Patrol(on: back(1), eatenPercent: 80, grub: first)
            p.water = true
            ctx.insert(p)
        }

        // 蛹と、羽化したばかりの成虫。
        let pupa = Grub(code: "OK-06", species: .ookuwa, line: "能勢YG 2026", gender: .male, stage: .pupa, hatchedOn: back(300), stageSince: back(18))
        ctx.insert(pupa)
        ctx.insert(BottleSwap(on: back(200), medium: .fungus, sizeCC: 1400, grams: 29.4, grub: pupa))
        let adult = Grub(code: "HR-01", species: .hirata, line: "本土ヒラタ 奄美", gender: .male, stage: .adult, hatchedOn: back(330), stageSince: back(20))
        adult.eclosedOn = back(20)
        adult.lengthMM = 62.5
        ctx.insert(adult)

        // ヘラクレスの3齢（マットの減りが早い）。
        for (code, gender, grams, lastBack) in [("HH-01", Gender.male, [38.0, 72.0, 98.0, 112.0], 27), ("HH-02", Gender.female, [30.0, 51.0, 60.0, 64.0], 12)] {
            let g = Grub(code: code, species: .hercules, line: "リッキー 2026", gender: gender, stage: .l3, hatchedOn: back(310), stageSince: back(220))
            g.medium = .mat
            ctx.insert(g)
            for (i, w) in grams.enumerated() {
                ctx.insert(BottleSwap(on: back(lastBack + (3 - i) * 32), medium: .mat, sizeCC: 10000, grams: w, grub: g))
            }
        }

        // 国産カブトの2齢。
        let kb = Grub(code: "KB-01", species: .kabuto, line: "自家採集 2026", stage: .l2, hatchedOn: back(75), stageSince: back(40))
        ctx.insert(kb)
        ctx.insert(BottleSwap(on: back(58), medium: .mat, sizeCC: 1000, grams: 6.2, grub: kb))

        ctx.insert(RoomTemp(at: back(0).addingTimeInterval(8 * 3600), celsius: 22.4, low: 20.8, high: 23.6))
    }
}
