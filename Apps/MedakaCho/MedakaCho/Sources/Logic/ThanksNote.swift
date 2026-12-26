import Foundation

/// 記録が続いている人にだけ、App Store の評価をお願いする。★になった記録の直後には出さない。
enum ThanksNote {
    private static let askedVersionKey = "thanks.version"

    /// 記録が 12 件たまり、付けはじめから 10 日たっていて、この版でまだお願いしていなければ true（1 回だけ）。
    static func claim(logDates: [Date], kind: LogKind, version: String, now: Date = Date(), store: UserDefaults = .standard) -> Bool {
        guard kind != .loss, kind != .treatment, logDates.count >= 12,
              let first = logDates.min(), now.timeIntervalSince(first) >= 10 * 86_400,
              store.string(forKey: askedVersionKey) != version
        else { return false }
        store.set(version, forKey: askedVersionKey)
        return true
    }
}
