import Foundation

/// おなかチェック1回ぶん（モデルから切りはなした形）。
struct TummySnapshot: Equatable {
    var at: Date
    var appetite: Appetite
    var hay: HayIntake
    var droppings: Droppings
    var pee: Pee
}

/// うっ滞（消化管うっ滞）を早く見つけるための判定。
/// うさぎは「食べない・うんちが出ない」が半日続くだけで命にかかわるので、1回でも急ぎにする。
enum TummyWatch {
    /// 最後のチェックからこれ以上あくと「見ていない」と出す（時間）。
    static let staleHours = 12.0

    /// - Parameter checks: 新しい順。
    static func signals(_ checks: [TummySnapshot], molting: Bool, now: Date) -> [Signal] {
        guard let latest = checks.first else {
            return [Signal(level: .info, title: "まだチェックがありません", detail: "朝と夜に、ペレット・牧草・うんちを見て記録しましょう。")]
        }
        let pair = Array(checks.prefix(2))
        let both = pair.count == 2
        var out: [Signal] = []

        if latest.appetite == .barely || latest.droppings == .none {
            out.append(Signal(
                level: .hurry,
                title: "うっ滞のおそれ",
                detail: "食べない・うんちが出ないのは、うさぎでは急ぎのサインです。半日続くなら、その日のうちに動物病院へ。"
            ))
        }
        if latest.droppings == .watery {
            out.append(Signal(level: .hurry, title: "下痢をしている", detail: "水っぽいうんちは体力を一気に奪います。早めに動物病院へ。"))
        }
        if latest.pee == .scant {
            out.append(Signal(level: .hurry, title: "おしっこが出ていない", detail: "尿石や脱水のおそれがあります。動物病院に相談してください。"))
        }

        if out.isEmpty {
            if both, pair.allSatisfy({ $0.droppings == .small || $0.droppings == .chained }) {
                out.append(Signal(
                    level: .watch,
                    title: "うんちが小さい日が続く",
                    detail: molting
                        ? "換毛期は毛を飲みこみやすい時期です。ブラッシングを毎日に、牧草を多めに。食べなくなったら病院へ。"
                        : "牧草をしっかり食べているか見てください。小さいまま量が減るなら病院へ。"
                ))
            } else if latest.droppings == .chained, molting {
                out.append(Signal(level: .watch, title: "うんちが毛でつながっている", detail: "換毛で毛を飲んでいます。きょうはブラッシングを念入りに。"))
            }
            if both, pair.allSatisfy({ $0.appetite == .leftSome }) {
                out.append(Signal(level: .watch, title: "ペレットを残す日が続く", detail: "歯が伸びすぎていないか、口のまわりがぬれていないか見てください。"))
            }
            if both, pair.allSatisfy({ $0.hay == .little }) {
                out.append(Signal(level: .watch, title: "牧草の減りが少ない", detail: "牧草が古くないか確かめて、新しい袋や別の種類も出してみましょう。"))
            }
            if latest.droppings == .soft {
                out.append(Signal(level: .watch, title: "やわらかいうんち", detail: "盲腸便を食べ残しただけのこともあります。続くときは野菜やおやつを減らして様子を。"))
            }
        }

        if latest.pee == .reddish {
            out.append(Signal(level: .watch, title: "おしっこが赤っぽい", detail: "野菜の色素で赤くなることもあります。血が混じる・何日も続くときは病院へ。"))
        } else if both, pair.allSatisfy({ $0.pee == .cloudy }) {
            out.append(Signal(level: .watch, title: "おしっこが白くにごる日が続く", detail: "カルシウムのとりすぎかもしれません。アルファルファやおやつを見直して。"))
        }

        let hours = now.timeIntervalSince(latest.at) / 3600
        if hours >= staleHours {
            out.append(Signal(level: .info, title: "\(Int(hours))時間チェックしていません", detail: "うんちの量と大きさだけでも見ておきましょう。"))
        }
        return out.sorted { $0.level > $1.level }
    }

    /// 最後に「ふつう以上のうんち」を見てからの時間。
    static func hoursSinceGoodDroppings(_ checks: [TummySnapshot], now: Date) -> Double? {
        guard let hit = checks.first(where: { $0.droppings.isFine }) else { return nil }
        return now.timeIntervalSince(hit.at) / 3600
    }
}
