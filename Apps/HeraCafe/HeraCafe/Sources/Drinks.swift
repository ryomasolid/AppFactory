import Foundation

/// 飲み物の1杯。mg は 100ml あたりの量か、1本あたりの量から決める。
struct Drink: Codable, Equatable, Identifiable {
    var id: String
    var name: String
    var icon: String
    var ml: Int
    /// 100ml あたりの mg。0 なら `fixed` を使う。
    var per100: Double
    var fixed: Int = 0

    func mg(_ size: Double = 1) -> Int {
        Int(((per100 > 0 ? Double(ml) * per100 / 100 : Double(fixed)) * size).rounded())
    }

    /// 濃さは食品安全委員会「食品中のカフェイン」と厚労省 Q&A の値。
    /// デカフェは90%取り除いたものとして、コーラは 500ml で約 65mg として計算。
    static let shelf: [Drink] = [
        Drink(id: "coffee", name: "コーヒー", icon: "cup.and.saucer.fill", ml: 150, per100: 60),
        Drink(id: "large", name: "コーヒー大", icon: "mug.fill", ml: 300, per100: 60),
        Drink(id: "instant", name: "インスタント", icon: "mug", ml: 140, per100: 57),
        Drink(id: "decaf", name: "デカフェ", icon: "leaf.circle.fill", ml: 150, per100: 6),
        Drink(id: "black", name: "紅茶", icon: "cup.and.saucer", ml: 150, per100: 30),
        Drink(id: "green", name: "緑茶", icon: "leaf.fill", ml: 150, per100: 20),
        Drink(id: "oolong", name: "ウーロン茶", icon: "waterbottle.fill", ml: 250, per100: 20),
        Drink(id: "cola", name: "コーラ", icon: "bubbles.and.sparkles.fill", ml: 350, per100: 13),
        Drink(id: "energy", name: "エナジー", icon: "bolt.fill", ml: 250, per100: 32),
    ]
}

struct Sip: Codable, Equatable, Identifiable {
    var id = UUID()
    var day: Int
    /// 0:00 からの分。
    var minute: Int
    var name: String
    var icon: String
    var mg: Int
}

/// 体のようす。0 なし〜3 とてもつらい。
enum Sign: String, Codable, CaseIterable, Identifiable {
    case headache, drowsy, heavy, edgy
    var id: String { rawValue }
    var title: String {
        switch self {
        case .headache: "頭痛"
        case .drowsy: "眠気"
        case .heavy: "だるさ"
        case .edgy: "いらいら"
        }
    }
    static let words = ["なし", "少し", "つらい", "とても"]
}

struct Note: Codable, Equatable {
    var signs: [String: Int] = [:]
    /// ゆうべの眠り。0 ぐっすり〜3 眠れない。
    var night: Int?
    /// 1杯も飲まなかった、と自分で記録した日。
    var none = false

    func level(_ s: Sign) -> Int? { signs[s.rawValue] }
}

struct Book: Codable, Equatable {
    var stairs: Stairs?
    var sips: [Sip] = []
    var notes: [Int: Note] = [:]
    var own: [Drink] = []
    var hidden: [String] = []
    /// ここまでに飲みおえたい時刻（分）。
    var cutoff = 900
    var cutoffBell = false
    var stepBell = false
    /// 妊娠中・授乳中。
    var expecting = false

    func total(_ day: Int) -> Int { sips.filter { $0.day == day }.reduce(0) { $0 + $1.mg } }

    /// 飲み物か「飲まなかった」を残した日だけを、飲んだ量の記録として数える。
    func kept(_ day: Int) -> Bool { notes[day]?.none == true || sips.contains { $0.day == day } }

    /// 1日の上のめやす（EFSA：成人 400mg、妊娠中・授乳中 200mg）。
    var ceiling: Int { expecting ? 200 : 400 }

    var drinks: [Drink] { (Drink.shelf + own).filter { !hidden.contains($0.id) } }
}
