import Foundation

/// 見回りで見たこと。
struct PatrolReading: Equatable {
    var eatenPercent: Int
    var water: Bool
    var mushroom: Bool
    var wandering: Bool
    var chamber: Bool
    var pests: Bool
}

/// 見回りの結果から、いまやることを決める。
enum PatrolRules {
    static func notices(_ r: PatrolReading, stage: Stage, nearPupation: Bool) -> [Notice] {
        var out: [Notice] = []
        if r.chamber {
            out.append(Notice(weight: .now, headline: "蛹室を作っています", body: "ビンを動かさず、交換もしないでください。前蛹・蛹になったら段階を進めましょう。"))
        }
        if r.wandering {
            if nearPupation || stage == .l3 {
                out.append(Notice(weight: .check, headline: "暴れているかも", body: "蛹になる前の暴れなら、そのまま見守ります。何度もくり返すときは、マットに替えると落ちつくことがあります。"))
            } else {
                out.append(Notice(weight: .check, headline: "幼虫が落ちつかない", body: "温度が高すぎないか、ビンが劣化していないかを見てください。"))
            }
        }
        if !r.chamber {
            if r.water {
                out.append(Notice(weight: .check, headline: "ビンから水が出ている", body: "エサが傷みはじめています。早めに新しいビンへ。"))
            }
            if r.eatenPercent >= 70 {
                out.append(Notice(weight: .check, headline: "食痕が\(r.eatenPercent)%", body: "交換の目安です。次のビンを用意しましょう。"))
            }
        }
        if r.pests {
            out.append(Notice(weight: .tip, headline: "ダニ・コバエ", body: "フタと容器のあいだに不織布をはさむと入りにくくなります。"))
        }
        if r.mushroom {
            out.append(Notice(weight: .tip, headline: "キノコが生えた", body: "菌糸ビンではよくあること。根元から取りのぞけば大丈夫です。"))
        }
        return out.sorted { $0.weight > $1.weight }
    }
}
