import Foundation

/// 計算画面の入力。アプリを閉じても消えないように端末内に残す。
struct Draft: Codable, Equatable {
    var input = TeikiInput()
    var offers = PassOffers()

    private static let key = "tc.draft"

    static func load(_ defaults: UserDefaults = .standard) -> Draft {
        guard let data = defaults.data(forKey: key) else { return Draft() }
        return (try? JSONDecoder().decode(Draft.self, from: data)) ?? Draft()
    }

    func store(_ defaults: UserDefaults = .standard) {
        defaults.set(try? JSONEncoder().encode(self), forKey: Self.key)
    }
}
