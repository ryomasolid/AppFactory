import Foundation
import Testing
@testable import Degurashi

@MainActor
struct HintTests {
    let today = "2026-12-20"
    let d = Degu(name: "まめ")
    func leaf(_ ago: Int, tooth: Tooth? = nil, grams: Int? = nil, water: Int? = nil, treats: [String] = []) -> Leaf {
        Leaf(key: DayKey.shift(today, -ago), waterML: water, treats: treats, checks: [d.id: Check(tooth: tooth, grams: grams)])
    }

    @Test func keys() {
        #expect(DayKey.shift("2028-03-01", -1) == "2028-02-29")
        #expect(DayKey.gap("2026-12-31", "2027-01-01") == 1)
        #expect(DayKey.date("2026-13-40") == nil)
        #expect(DayKey.date("../../x") == nil)
    }

    @Test func toothColor() {
        #expect(Hints.tooth(d, [leaf(0, tooth: .orange)], today) == nil)
        #expect(Hints.tooth(d, [leaf(0, tooth: .cream)], today)?.strong == true)
        #expect(Hints.tooth(d, [leaf(30, tooth: .deep), leaf(0, tooth: .yellow)], today) != nil)
        #expect(Hints.tooth(d, [leaf(30, tooth: .orange), leaf(0, tooth: .yellow)], today) == nil)
        #expect(Hints.tooth(d, [leaf(40, tooth: .white)], today) == nil)
        var baby = d
        baby.born = DayKey.date("2026-09-01")
        #expect(Hints.tooth(baby, [leaf(0, tooth: .cream)], today) == nil)
    }

    @Test func weights() {
        #expect(Hints.weight(d, [leaf(20, grams: 200), leaf(0, grams: 191)], today) == nil)
        #expect(Hints.weight(d, [leaf(20, grams: 200), leaf(0, grams: 190)], today)?.strong == false)
        #expect(Hints.weight(d, [leaf(20, grams: 200), leaf(0, grams: 180)], today)?.strong == true)
        #expect(Hints.weight(d, [leaf(20, grams: 200), leaf(0, grams: 220)], today)?.title.contains("ふえて") == true)
        #expect(Hints.weight(d, [leaf(31, grams: 200), leaf(0, grams: 180)], today) == nil)
    }

    @Test func waterAndSweets() {
        let calm = (3..<13).reversed().map { leaf($0, water: 50) }
        #expect(Hints.water(calm + (0..<3).reversed().map { leaf($0, water: 74) }, today) == nil)
        #expect(Hints.water(calm + (0..<3).reversed().map { leaf($0, water: 75) }, today) != nil)
        #expect(Hints.water([leaf(1, water: 50), leaf(0, water: 200)], today) == nil)
        #expect(Hints.sweets([leaf(6, treats: ["りんご"])], today)?.strong == false)
        #expect(Hints.sweets([leaf(7, treats: ["りんご"])], today) == nil)
        #expect(Hints.sweets([leaf(0, treats: ["チョコレート"])], today)?.strong == true)
        #expect(Hints.sweets([leaf(0, treats: ["オオバコ"])], today) == nil)
        #expect(Set(Food.all.map(\.name)).count == Food.all.count)
        #expect(CheckSheet.read("２３０") == 230)
        #expect(CheckSheet.read("1") == nil)
    }

    @Test func binderKeepsDaysAndMoves() throws {
        func room() -> URL { FileManager.default.temporaryDirectory.appending(path: UUID().uuidString) }
        let a = room()
        let one = Binder(root: a)
        let two = Degu(name: "そら")
        one.save(d); one.save(two)
        let photo = try #require(one.keep(photo: Data([7])))
        one.write(today) { $0.words = "a"; $0.photo = photo; $0.checks[d.id] = Check(grams: 200); $0.checks[two.id] = Check(tooth: .orange) }
        one.write("2026-12-01") { $0.checks[d.id] = Check(grams: 210) }
        let again = Binder(root: a)
        #expect(again.leaves == one.leaves && again.degus == one.degus)
        let moved = Binder(root: room())
        try moved.unpack(one.pack())
        try moved.unpack(one.pack())
        #expect(moved.leaves.count == 2 && moved.degus.count == 2)
        #expect(try Data(contentsOf: moved.photoURL(moved.leaf(today).photo!)!) == Data([7]))
        one.remove(d)
        #expect(one.leaves.keys.sorted() == [today])
        #expect(one.leaf(today).words == "a" && one.leaf(today).checks.count == 1)
        one.remove(two)
        #expect(one.leaves.isEmpty && !FileManager.default.fileExists(atPath: one.photoURL(photo)!.path))
        #expect(Binder(root: a).leaves.isEmpty)
        #expect(throws: (any Error).self) { try one.unpack(Data("[]".utf8)) }
    }
}
