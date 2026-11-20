import Foundation
import Testing
@testable import NekoChikko

private let tokyo: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Asia/Tokyo")!
    return c
}()

private func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
    tokyo.date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour, minute: minute))!
}

private func pee(_ d: Date, _ size: Deposit = .peeMedium) -> VisitMark { VisitMark(at: d, deposit: size) }

/// 11/6〜11/19 の14日、1日3回（中・中・大）。
private func twoWeeks() -> [VisitMark] {
    (6...19).flatMap { d in [pee(at(d, 7)), pee(at(d, 14)), pee(at(d, 22), .peeLarge)] }
}

struct UsualTests {
    @Test func averagesPastDaysOnly() throws {
        let u = try #require(Usual.from(twoWeeks() + [pee(at(20, 8))], now: at(20, 12), calendar: tokyo))
        #expect(u.peesPerDay == 3)
        #expect(u.volumePerDay == 7)
        #expect(u.days == 14)
    }

    @Test func needsThreeDays() {
        #expect(Usual.from([pee(at(18, 8)), pee(at(19, 8))], now: at(20, 12), calendar: tokyo) == nil)
    }
}

struct UrineCheckTests {
    @Test func calmDayHasNoFlags() {
        let marks = twoWeeks() + [pee(at(20, 7))]
        let usual = Usual.from(marks, now: at(20, 12), calendar: tokyo)
        #expect(UrineCheck.flags(marks, usual: usual, sex: .male, now: at(20, 12), calendar: tokyo).isEmpty)
    }

    @Test func smallAndOftenIsFlagged() {
        var marks = twoWeeks()
        for h in 6...13 { marks.append(pee(at(20, h), .peeSmall)) }
        let usual = Usual.from(marks, now: at(20, 14), calendar: tokyo)
        let f = UrineCheck.flags(marks, usual: usual, sex: .female, now: at(20, 14), calendar: tokyo)
        #expect(f.first?.urgency == .watch)
        #expect(f.first?.title.hasPrefix("少しずつ何度も") == true)
    }

    @Test func manyLargePeesAreNotCystitis() {
        var marks = twoWeeks()
        for h in 6...13 { marks.append(pee(at(20, h), .peeLarge)) }
        let usual = Usual.from(marks, now: at(20, 14), calendar: tokyo)
        #expect(!UrineCheck.flags(marks, usual: usual, sex: .female, now: at(20, 14), calendar: tokyo).contains { $0.title.hasPrefix("少しずつ") })
    }

    @Test func strainingMaleIsUrgent() {
        var m = pee(at(20, 9), .peeSmall)
        m.straining = true
        let male = UrineCheck.flags(twoWeeks() + [m], usual: nil, sex: .male, now: at(20, 10), calendar: tokyo)
        #expect(male.first?.urgency == .vet)
        let female = UrineCheck.flags(twoWeeks() + [m], usual: nil, sex: .female, now: at(20, 10), calendar: tokyo)
        #expect(female.first?.urgency == .watch)
    }

    @Test func dayWithoutPeeIsUrgent() {
        let f = UrineCheck.flags(twoWeeks(), usual: nil, sex: .female, now: at(20, 23), calendar: tokyo)
        #expect(f.first?.urgency == .vet)
        #expect(f.first?.title == "25時間おしっこが出ていない")
    }

    @Test func bloodIsUrgent() {
        var m = pee(at(20, 9))
        m.blood = true
        #expect(UrineCheck.flags(twoWeeks() + [m], usual: nil, sex: .female, now: at(20, 10), calendar: tokyo).first?.title == "おしっこに血がまじっている")
    }

    @Test func threeHeavyDaysMeanPolyuria() {
        var marks = (6...16).flatMap { d in [pee(at(d, 7)), pee(at(d, 14)), pee(at(d, 22), .peeLarge)] }
        for d in 17...19 { for h in [6, 10, 14, 18, 22] { marks.append(pee(at(d, h), .peeLarge)) } }
        marks.append(pee(at(20, 7)))
        let usual = Usual.from(marks, now: at(20, 9), calendar: tokyo)
        let f = UrineCheck.flags(marks, usual: usual, sex: .female, now: at(20, 9), calendar: tokyo)
        #expect(f.contains { $0.title == "おしっこが多い日が3日続く" })
    }
}

struct BellyCheckTests {
    @Test func constipationAfterThreeDays() {
        let poop = VisitMark(at: at(16, 9), deposit: .poopNormal)
        #expect(BellyCheck.stoolFlags([poop], now: at(20, 10)).first?.title == "4日うんちが出ていない")
        #expect(BellyCheck.stoolFlags([poop], now: at(18, 10)).isEmpty)
    }

    @Test func vomitCounts() {
        let three = [(at: at(20, 6), kind: Vomit.food), (at: at(20, 9), kind: .food), (at: at(20, 11), kind: .hairball)]
        #expect(BellyCheck.vomitFlags(three, now: at(20, 12)).first?.urgency == .vet)
        let week = [(at: at(14, 6), kind: Vomit.hairball), (at: at(17, 9), kind: .hairball), (at: at(20, 11), kind: .hairball)]
        #expect(BellyCheck.vomitFlags(week, now: at(20, 12)).first?.urgency == .watch)
        #expect(BellyCheck.vomitFlags([(at: at(20, 6), kind: .yellow)], now: at(20, 12)).first?.urgency == .fyi)
    }
}

struct BodyCheckTests {
    @Test func waterLimitDependsOnDiet() {
        #expect(BodyCheck.waterFlags(lastDays: [260, 270, 280], kg: 4.5, diet: .dry).count == 1)
        #expect(BodyCheck.waterFlags(lastDays: [200, 210, 220], kg: 4.5, diet: .dry).isEmpty)
        #expect(BodyCheck.waterFlags(lastDays: [200, 210, 220], kg: 4.5, diet: .wet).count == 1)
        #expect(BodyCheck.waterFlags(lastDays: [400, 400], kg: 4.5, diet: .dry).isEmpty)
    }

    @Test func weightLossOverThreeMonths() {
        let pts = [(on: at(1, 9).addingTimeInterval(-90 * 86400), kg: 5.0), (on: at(1, 9), kg: 4.7), (on: at(20, 9), kg: 4.4)]
        #expect(BodyCheck.weightFlags(pts, calendar: tokyo).first?.urgency == .vet)
        let small = [(on: at(1, 9).addingTimeInterval(-90 * 86400), kg: 5.0), (on: at(20, 9), kg: 4.7)]
        #expect(BodyCheck.weightFlags(small, calendar: tokyo).first?.urgency == .watch)
    }
}
