import Foundation

/// 部屋の温度・湿度。うさぎは暑さにとても弱い（目安 18〜24℃・40〜60%）。
enum RoomClimate {
    static func signals(celsius: Double, humidity: Double?) -> [Signal] {
        var out: [Signal] = []
        if celsius >= 28 {
            out.append(Signal(level: .hurry, title: "暑すぎます（\(Int(celsius))℃）", detail: "熱中症の危険があります。エアコンで24℃前後に下げてください。"))
        } else if celsius >= 26 {
            out.append(Signal(level: .watch, title: "少し暑め（\(Int(celsius))℃）", detail: "26℃をこえるとバテやすくなります。冷房を早めに。"))
        } else if celsius < 10 {
            out.append(Signal(level: .watch, title: "寒め（\(Int(celsius))℃）", detail: "子うさぎ・シニアは特に冷えに注意。ケージに毛布をかけるなど。"))
        }
        if let h = humidity, h >= 70 {
            out.append(Signal(level: .watch, title: "湿度が高め（\(Int(h))%）", detail: "蒸し暑さは体温を逃がしにくくします。除湿を。"))
        }
        return out
    }
}
