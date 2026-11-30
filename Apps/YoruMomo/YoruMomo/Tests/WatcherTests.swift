import Foundation
import Testing
@testable import YoruMomo

struct WatcherTests {
    let now = Calendar.current.date(from: DateComponents(year: 2026, month: 10, day: 20, hour: 23))!

    func before(_ n: Int, _ h: Int = 21) -> Date {
        Calendar.current.date(bySettingHour: h, minute: 0, second: 0, of: When.add(-n, now))!
    }

    func dish(_ n: Int, f: Int = 3, v: Int = 3, p: Int = 3, ne: Int = 1, ca: Bool = true, left: Leftover = .none) -> Dish {
        Dish(at: before(n), fruit: f, veggie: v, protein: p, nectar: ne, calcium: ca, left: left)
    }

    @Test func scale() {
        let w = [Mass(at: before(14), g: 130), Mass(at: before(0), g: 117)]
        #expect(Scale.drift(w) == -10)
        #expect(Scale.alerts(w, now: now).map(\.level) == [.act])
        #expect(Scale.alerts([Mass(at: before(14), g: 130), Mass(at: before(0), g: 123)], now: now).map(\.level) == [.mind])
        #expect(Scale.alerts([Mass(at: before(12), g: 100), Mass(at: before(0), g: 112)], now: now).map(\.level) == [.tip])
        #expect(Scale.drift([Mass(at: before(30), g: 100), Mass(at: before(0), g: 80)]) == nil)
        #expect(Scale.alerts([Mass(at: before(15), g: 120)], now: now).map(\.title) == ["体重を量って15日"])
    }

    @Test func diet() {
        let fine = (0..<5).reversed().map { dish($0) }
        #expect(Diet.alerts(fine, now: now).isEmpty)
        let m = Diet.mix(fine, now: now)!
        #expect(abs(m.protein - 0.3) < 0.001)
        let sweet = (0..<5).reversed().map { dish($0, f: 5, v: 2, p: 1, ne: 2) }
        #expect(Diet.alerts(sweet, now: now).map(\.title) == ["甘いものが70%", "たんぱく質が10%"])
        let noCa = (0..<3).reversed().map { dish($0, ca: false) }
        #expect(Diet.alerts(noCa, now: now).map(\.level) == [.act])
        let left = [dish(2, left: .most), dish(1), dish(0, left: .most)]
        #expect(Diet.alerts(left, now: now).map(\.title) == ["ほとんど残す日がつづく"])
        #expect(Diet.alerts([dish(3)], now: now).map(\.title) == ["ごはんの記録が3日ない"])
        #expect(Diet.mix([dish(0), dish(1)], now: now) == nil)
    }

    @Test func room() {
        #expect(Room.alerts([Temp(at: before(0), c: 25)], now: now).isEmpty)
        #expect(Room.alerts([Temp(at: before(0), c: 19)], now: now).map(\.level) == [.act])
        #expect(Room.alerts([Temp(at: before(0), c: 21)], now: now).map(\.level) == [.mind])
        #expect(Room.alerts([Temp(at: before(0), c: 30)], now: now).map(\.level) == [.mind])
        #expect(Room.alerts([Temp(at: before(3), c: 10)], now: now).isEmpty)
    }

    @Test func night() {
        let d = When.start(now)
        #expect(Night.alerts([Evening(day: d, voice: .chirp, pace: .lively, fur: .bitten)], now: now).map(\.level) == [.act])
        #expect(Night.alerts([Evening(day: d, voice: nil, pace: nil, fur: .thin)], now: now).map(\.level) == [.mind])
        let slow = [Evening(day: When.add(-1, d), voice: .crab, pace: .slow, fur: nil), Evening(day: d, voice: .crab, pace: .slow, fur: nil)]
        #expect(Night.alerts(slow, now: now).map(\.title) == ["夜にあまり動かない日がつづく", "ジコジコ（威嚇）がつづく"])
        #expect(Night.alerts([Evening(day: When.add(-4, d), voice: nil, pace: nil, fur: .bitten)], now: now).isEmpty)
        #expect(Evening(day: d, voice: .crab, pace: nil, fur: .bitten).level == 2)
    }

    @Test func bond() {
        let h = [Hug(at: before(8), minutes: 30), Hug(at: before(4), minutes: 20)]
        #expect(Bond.week(h, now: now) == 20)
        #expect(Bond.alerts(h, now: now).map(\.title) == ["ふれあいから4日"])
        #expect(Bond.alerts([Hug(at: before(1), minutes: 10)], now: now).isEmpty)
    }

    @Test func words() {
        #expect(Say.g(118.5) == "118.5g")
        #expect(Say.c(24) == "24℃")
        #expect(Say.pct(9.6) == "10%")
        #expect(Say.parse("１２０") == 120)
        #expect(Say.ago(When.add(-2, now), now: now) == "2日前")
    }
}
