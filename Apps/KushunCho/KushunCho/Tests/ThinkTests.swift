import Foundation
@testable import KushunCho
import Testing

struct ThinkTests {
    let today = 20260301

    @Test func bandsFollowTheGuideline() {
        #expect([0, 1, 5, 6, 10, 11, 20, 21, 99].map(Scale.band) == [0, 1, 1, 2, 2, 3, 3, 4, 4])
    }

    @Test func dayMathCrossesMonths() {
        #expect(Ymd.add(20260228, 1) == 20260301)
        #expect(Ymd.add(20260101, -1) == 20251231)
        #expect(Ymd.gap(20251231, 20260301) == 60)
    }

    @Test func tapsAndPicksMerge() {
        let p = DayPage(key: today)
        #expect(!p.mark.filled)
        p.sneezeTaps = 3
        #expect(p.mark.sneeze == 1)
        p.pickSneeze(3)
        p.sneezeTaps += 1
        #expect(p.mark.sneeze == 3)
        p.pickSneeze(0)
        #expect(p.mark.sneeze == 0 && p.sneezeTaps == 0)
    }

    @Test func compareNeedsThreeDaysEach() {
        var m = (1...5).map { Mark(key: 20260200 + $0, blow: $0 <= 3 ? 3 : 1, laundry: $0 <= 3) }
        #expect(Compare.of(m) { $0.laundry } == nil)
        m.append(Mark(key: 20260206, blow: 1))
        #expect(Compare.of(m) { $0.laundry } == Compare(yes: 3, no: 1, yesDays: 3, noDays: 3))
    }

    @Test func onsetSkipsASingleBadDay() {
        let m = [Mark(key: 20250110, blow: 3), Mark(key: 20250212, blow: 2), Mark(key: 20250215, sneeze: 3)]
        #expect(Season.onset(m, year: 2025) == 20250212)
        #expect(Season.next(today: 20260120, marks: m, manual: (3, 5)) == 20260212)
        #expect(Season.next(today: 20260301, marks: [], manual: (2, 15)) == 20270215)
        #expect(Season.next(today: today, marks: [], manual: nil) == nil)
    }

    @Test func hints() {
        func ids(_ m: [Mark], _ r: [RemedyFact] = [], onset: Int? = nil) -> [String] {
            Hints.all(today: today, marks: m, remedies: r, onset: onset, hasVisit: false).map(\.id)
        }
        #expect(ids([]).isEmpty)
        #expect(ids([Mark(key: 20260228, yellow: true)]) == ["cold"])
        #expect(ids([Mark(key: 20260227, yellow: true)]).isEmpty)
        #expect(ids([20260223, 20260225, 20260301].map { Mark(key: $0, stuffy: 3) }) == ["hard"])
        #expect(ids([20260222, 20260225, 20260301].map { Mark(key: $0, stuffy: 3) }).isEmpty)
        #expect(ids([], [RemedyFact(id: "a", name: "薬", daysLeft: 7), RemedyFact(id: "b", name: "薬", daysLeft: 8)]) == ["stock-a"])
        let week = Set((0..<7).map { Ymd.add(20260301, -$0) })
        #expect(ids([], [RemedyFact(id: "a", name: "点鼻", daysLeft: nil, constrictor: true, usedKeys: week)]) == ["constrictor-a"])
        #expect(ids([], [RemedyFact(id: "a", name: "点鼻", daysLeft: nil, usedKeys: week)]).isEmpty)
        #expect(ids([], onset: 20260329) == ["onset"])
        #expect(ids([], onset: 20260330).isEmpty)
    }

    @Test func streakSurvivesUntilTonight() {
        #expect(Hints.streak([20260227, 20260228], until: today) == 2)
        #expect(Hints.streak([20260226, 20260227], until: today) == 0)
    }

    @Test func briefCountsOnlyThePeriod() {
        let b = Brief(marks: [Mark(key: 20260215, blow: 4), Mark(key: 20260216, blow: 3, memo: "a"), Mark(key: 20260301, blow: 0), Mark(key: 20260228)],
                      today: today, days: 14)
        #expect(b.from == 20260216)
        #expect(b.filled == 2)
        #expect(b.rows[1].days == [1, 0, 0, 1, 0])
        #expect(b.rows[1].worst == "11〜20回")
        #expect(b.rows[0].worst == "記録なし")
        #expect(b.hardDays == [20260216])
    }
}
