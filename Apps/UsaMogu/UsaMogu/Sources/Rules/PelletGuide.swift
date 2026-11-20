import Foundation

/// ペレット（主食）の1日量の目安。牧草はいつでも食べ放題。
enum PelletGuide {
    enum Advice: Equatable {
        /// 生後6か月までは食べ放題（成長期）。
        case unlimited
        case grams(Double, percent: Double)
    }

    static func advice(ageMonths: Int, weightGrams: Double?) -> Advice? {
        if ageMonths < 6 { return .unlimited }
        guard let w = weightGrams, w > 0 else { return nil }
        let percent = ageMonths < 12 ? 2.5 : 1.5
        return .grams((w * percent / 100).rounded(), percent: percent)
    }

    static func note(ageMonths: Int) -> String {
        switch ageMonths {
        case ..<6: "成長期。ペレットも牧草も食べ放題で大丈夫です。"
        case ..<12: "1歳に向けて、アルファルファからチモシーへ少しずつ切り替えます。"
        case ..<84: "体重の1.5%が目安。足りない分は牧草で。"
        default: "シニア期。歯が弱ってきたら、ふやかしたペレットや柔らかい牧草も。"
        }
    }
}
