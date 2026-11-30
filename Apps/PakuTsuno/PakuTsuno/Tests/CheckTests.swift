import Foundation
import Testing
@testable import PakuTsuno

struct CheckTests {
    let now = Calendar.current.date(from: DateComponents(year: 2026, month: 9, day: 15, hour: 22))!

    func ago(_ n: Int, _ h: Int = 21) -> Date {
        Calendar.current.date(bySettingHour: h, minute: 0, second: 0, of: Cal.move(-n, now))!
    }

    @Test func phases() {
        #expect(Phase.of(nil) == .young)
        #expect(Phase.of(9) == .baby)
        #expect(Phase.of(15) == .young)
        #expect(Phase.of(100) == .adult)
        #expect(Bedding.water.every == 1)
        #expect(Bedding.soil.every == 7)
    }

    @Test func nextMeal() {
        #expect(Feeding.next([], phase: .adult, now: now) == Cal.dawn(now))
        let ate = [Bite(at: ago(2), prey: .mouse, end: .ate)]
        #expect(Cal.diff(now, Feeding.next(ate, phase: .adult, now: now)) == 5)
        #expect(Cal.diff(now, Feeding.next(ate, phase: .baby, now: now)) == 0)
        let refused = [Bite(at: ago(1), prey: .pellet, end: .refused)]
        #expect(Cal.diff(now, Feeding.next(refused, phase: .adult, now: now)) == 2)
    }

    @Test func feedingNotes() {
        let vomit = [Bite(at: ago(1), prey: .mouse, end: .vomit)]
        #expect(Feeding.notes(vomit, phase: .adult, temp: nil, now: now).map(\.title) == ["吐き戻した（きのう）"])
        let no = [Bite(at: ago(9), prey: .pellet, end: .ate), Bite(at: ago(5), prey: .pellet, end: .refused), Bite(at: ago(1), prey: .cricket, end: .refused)]
        let cold = Feeding.notes(no, phase: .adult, temp: Heat(at: ago(0, 8), c: 21.5), now: now)
        #expect(cold.map(\.title) == ["食べない日がつづく"])
        #expect(cold[0].line.contains("21.5℃"))
        #expect(Feeding.notes(no, phase: .adult, temp: Heat(at: ago(0, 8), c: 26), now: now)[0].line.contains("脱皮"))
        let many = (0..<3).map { Bite(at: ago($0 * 2), prey: .pellet, end: .ate) }
        #expect(Feeding.notes(many, phase: .adult, temp: nil, now: now).map(\.rank) == [.hint])
        #expect(Feeding.notes(many, phase: .young, temp: nil, now: now).isEmpty)
    }

    @Test func weightNotes() {
        let drop = [Gram(at: ago(30), g: 100), Gram(at: ago(0), g: 85)]
        #expect(Weight.change(drop, now: now) == -15)
        #expect(Weight.notes(drop, phase: .adult, napping: false, now: now).map(\.rank) == [.warn])
        let crash = [Gram(at: ago(30), g: 100), Gram(at: ago(0), g: 75)]
        #expect(Weight.notes(crash, phase: .adult, napping: true, now: now).first?.line.contains("休眠中") == true)
        let gain = [Gram(at: ago(28), g: 120), Gram(at: ago(0), g: 140)]
        #expect(Weight.notes(gain, phase: .adult, napping: false, now: now).map(\.rank) == [.hint])
        #expect(Weight.notes(gain, phase: .young, napping: false, now: now).isEmpty)
        #expect(Weight.change([Gram(at: ago(5), g: 10), Gram(at: ago(0), g: 12)], now: now) == nil)
        #expect(Weight.notes([Gram(at: ago(35), g: 50)], phase: .young, napping: false, now: now).map(\.title) == ["体重を測って35日"])
    }

    @Test func warmthAndBed() {
        #expect(Warmth.notes([Heat(at: ago(0, 8), c: 26)], now: now).isEmpty)
        #expect(Warmth.notes([Heat(at: ago(0, 8), c: 22)], now: now).map(\.rank) == [.warn])
        #expect(Warmth.notes([Heat(at: ago(0, 8), c: 18)], now: now).map(\.rank) == [.stop])
        #expect(Warmth.notes([Heat(at: ago(0, 8), c: 32)], now: now).map(\.rank) == [.stop])
        #expect(Warmth.notes([Heat(at: ago(5, 8), c: 10)], now: now).isEmpty)
        #expect(Bed.notes([ago(3)], bedding: .moss, now: now).isEmpty)
        #expect(Bed.notes([ago(5)], bedding: .moss, now: now).map(\.title) == ["床材の水換えが2日おくれ"])
        #expect(Bed.notes([ago(3)], bedding: .water, now: now).map(\.rank) == [.stop])
        #expect(Cal.diff(now, Bed.due([ago(1)], bedding: .soil, now: now)) == 6)
    }

    @Test func naps() {
        #expect(Nap.days([Doze(from: ago(10), to: nil)], now: now) == 10)
        #expect(Nap.days([Doze(from: ago(40), to: ago(10))], now: now) == nil)
        #expect(Nap.notes([Doze(from: ago(10), to: nil)], now: now).map(\.rank) == [.hint])
        #expect(Nap.notes([Doze(from: ago(70), to: nil)], now: now).map(\.rank) == [.warn])
    }

    @Test func formatting() {
        #expect(Fmt.g(12.5) == "12.5g")
        #expect(Fmt.c(25) == "25℃")
        #expect(Fmt.read("１２０") == 120)
        #expect(Fmt.until(Cal.move(2, now), now: now) == "2日後")
        #expect(Fmt.when(Cal.move(-1, now), now: now) == "きのう")
    }
}
