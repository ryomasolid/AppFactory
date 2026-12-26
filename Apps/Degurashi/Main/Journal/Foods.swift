import Foundation

/// 食べもの早見。デグーは糖をうまく処理できず、糖尿病や白内障になりやすいとされる。
struct Food: Identifiable, Hashable {
    enum Light: Int, CaseIterable {
        case everyday, little, never
        var title: String { ["毎日の主食", "ときどき、少しだけ", "あげない"][rawValue] }
    }
    var id: String { name }
    var name: String
    var light: Light
    var why: String

    static let all: [Food] = [
        .init(name: "チモシー", light: .everyday, why: "いつでも食べ放題に。歯のすりへりにも大切です。"),
        .init(name: "デグー用ペレット", light: .everyday, why: "糖みつの入っていないものを、袋の量どおりに。"),
        .init(name: "オーチャードグラス", light: .everyday, why: "チモシーがにがてな子の牧草に。"),
        .init(name: "たんぽぽの葉", light: .little, why: "農薬や排気ガスのかからない場所のものを、よく洗って。"),
        .init(name: "オオバコ", light: .little, why: "野草は少しずつ。フンがゆるくなったら止めます。"),
        .init(name: "小松菜", light: .little, why: "水気をふいて、ひとかけから。"),
        .init(name: "チンゲンサイ", light: .little, why: "水分が多いので少しだけ。"),
        .init(name: "ブロッコリー", light: .little, why: "おなかにガスがたまりやすいので、ほんの少し。"),
        .init(name: "乾燥ハーブ", light: .little, why: "砂糖を使っていないものを。"),
        .init(name: "かじり木", light: .little, why: "りんごの枝など、小動物用に売られているものを。"),
        .init(name: "えん麦", light: .little, why: "でんぷんが多いので、数つぶまで。"),
        .init(name: "ひまわりの種", light: .little, why: "脂肪が多いので、たまに1つぶ。"),
        .init(name: "にんじん", light: .never, why: "野菜のなかでは糖が多めです。"),
        .init(name: "さつまいも", light: .never, why: "糖とでんぷんが多い食べものです。"),
        .init(name: "とうもろこし", light: .never, why: "糖とでんぷんが多い食べものです。"),
        .init(name: "りんご", light: .never, why: "くだものは糖が多く、糖尿病の心配があります。"),
        .init(name: "バナナ", light: .never, why: "くだもののなかでも糖が多めです。"),
        .init(name: "ぶどう・レーズン", light: .never, why: "糖が多く、干すとさらに濃くなります。"),
        .init(name: "ドライフルーツ", light: .never, why: "糖がぎゅっと濃くなっています。"),
        .init(name: "はちみつ入りのおやつ", light: .never, why: "小動物用でも、原材料の糖を確かめて。"),
        .init(name: "パン・クッキー", light: .never, why: "糖・でんぷん・塩分が多い食べものです。"),
        .init(name: "玉ねぎ・ねぎ", light: .never, why: "中毒のおそれがあります。"),
        .init(name: "チョコレート", light: .never, why: "中毒のおそれがあります。"),
        .init(name: "アボカド", light: .never, why: "中毒のおそれがあります。"),
    ]
    static func find(_ name: String) -> Food? { all.first { $0.name == name } }
}
