import Foundation

extension CoopBook {
    /// スクショ用。ファイルには書かない。
    static func sample(worry: Bool) -> CoopBook {
        let b = CoopBook(folder: nil), now = Date()
        let q = [Quail(name: "きなこ", coat: .wild, sex: .hen, hatched: now.plus(-150)), Quail(name: "ゆき", coat: .white, sex: .hen, hatched: now.plus(-150)), Quail(name: "むぎ", coat: .golden, sex: .hen, hatched: now.plus(-120)), Quail(name: "ピーすけ", coat: .tuxedo, sex: .cock, hatched: now.plus(-170))]
        b.change { d in
            d.quails = q
            for n in 0..<70 {
                let count = worry && n < 4 ? (n == 1 ? 1 : 0) : [3, 2, 3, 3, 1, 2, 3][n % 7]
                for i in 0..<count { d.eggs.append(Egg(day: now.plus(-n).dawn, shell: worry && (n == 1 || n == 4) && i == 0 ? .soft : (n % 11 == 5 && i == 1 ? .pale : .good))) }
                if n % 5 == 0 { d.notes[now.plus(-n).key] = Note(words: ["きなこが いちばんに ごあいさつ", "砂あびで 部屋じゅう砂だらけ", "ゆきのたまごは もようが大きめ", "小松菜を とりあいっこ", "ピーすけ、朝からよく鳴く"][n / 5 % 5], weights: [q[0].id: (142 + 3 * sin(Double(n) / 9)).rounded(), q[1].id: (152 - Double(n) * 0.12).rounded(), q[2].id: (140 - Double(n) * 0.3).rounded()]) }
            }
            if worry { d.notes[now.key] = Note(words: "朝から すみっこにいる", troubles: [.strain, .puffed]) }
            d.light = LightPlan(on: 360, off: worry ? 1080 : 1260)
            d.clutches = [Clutch(start: now.plus(-12).dawn, eggs: 8), Clutch(start: now.plus(-140).dawn, eggs: 6, born: 5)]
        }
        return b
    }
}
