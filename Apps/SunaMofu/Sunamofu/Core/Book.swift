import Foundation
import Observation

/// 記録ぜんぶ。JSON 1つにして Documents に置き、写真だけ別ファイルにする。
struct Book: Codable, Equatable {
    var chins: [Chin] = []
    var airs: [Air] = []
    var baths: [Bath] = []
    var moments: [Moment] = []
}

struct Chin: Codable, Identifiable, Equatable, Hashable {
    var id = UUID()
    var name: String
    var fur: Fur = .standard
    var birthday: Date?
}

enum Fur: String, Codable, CaseIterable { case standard = "スタンダードグレー", white = "ホワイト", beige = "ベージュ", violet = "バイオレット", ebony = "エボニー", other = "そのほか" }

/// 部屋の空気。部屋は1つなので、どの子のものかは持たない。
struct Air: Codable, Identifiable, Equatable {
    var id = UUID()
    var at: Date
    var celsius: Double
    var humidity: Double
}

struct Bath: Codable, Identifiable, Equatable {
    var id = UUID()
    var chin: UUID
    var at: Date
    var seconds: Int
}

/// アルバムの1枚。写真・ひとこと・体重・気づいたことを、好きなときに何枚でも。
struct Moment: Codable, Identifiable, Equatable {
    var id = UUID()
    var chin: UUID
    var at: Date
    var words = ""
    var grams: Int?
    var signs: Set<Sign> = []
    var photo: String?
}

enum Sign: String, Codable, CaseIterable, Identifiable {
    case drool, dropFood, noHay, smallPoop, noPoop, furBite, limp
    var id: String { rawValue }
    var label: String {
        switch self {
        case .drool: "よだれ・あごがぬれている"
        case .dropFood: "ごはんをこぼす"
        case .noHay: "牧草を食べない"
        case .smallPoop: "フンが小さい・少ない"
        case .noPoop: "フンが出ていない"
        case .furBite: "毛をかじっている"
        case .limp: "ぐったりしている"
        }
    }
}

@Observable @MainActor
final class Keeper {
    private(set) var book: Book
    /// 保存に失敗したら画面に出す。
    var trouble: String?
    private let folder: URL?
    private var bookURL: URL? { folder?.appending(path: "book.json") }

    /// folder が nil なら保存しない（見本・テスト）。
    init(folder: URL?, book: Book = Book()) {
        self.folder = folder
        self.book = book
        guard let url = folder?.appending(path: "book.json"), FileManager.default.fileExists(atPath: url.path) else { return }
        do { self.book = try JSONDecoder().decode(Book.self, from: Data(contentsOf: url)) } catch {
            // 読めないファイルを上書きして消さないよう、名前を変えて残す。
            try? FileManager.default.moveItem(at: url, to: url.deletingLastPathComponent().appending(path: "book-broken-\(Int(Date().timeIntervalSince1970)).json"))
            trouble = "前の記録を読めませんでした。ファイルは iPhone の中に残してあります。サポートへご連絡ください。"
        }
    }

    func change(_ edit: (inout Book) -> Void) {
        edit(&book)
        guard let bookURL else { return }
        do { try JSONEncoder().encode(book).write(to: bookURL, options: .atomic) } catch { trouble = "保存できませんでした。iPhone の空き容量を確かめてください。" }
    }

    func put(_ moment: Moment, newPhoto: Data?) {
        var m = moment
        if let newPhoto, let folder {
            let name = "\(UUID().uuidString).jpg"
            do { try newPhoto.write(to: folder.appending(path: name), options: .atomic); m.photo = name } catch { trouble = "写真を保存できませんでした。" }
        }
        let old = book.moments.first { $0.id == m.id }?.photo
        change { b in
            b.moments.removeAll { $0.id == m.id }
            b.moments.append(m)
        }
        if let old, old != m.photo { dropPhoto(old) }
    }

    func remove(moment: Moment) {
        change { $0.moments.removeAll { $0.id == moment.id } }
        if let p = moment.photo { dropPhoto(p) }
    }

    func remove(chin: Chin) {
        let photos = book.moments.filter { $0.chin == chin.id }.compactMap(\.photo)
        change { b in
            b.chins.removeAll { $0.id == chin.id }
            b.baths.removeAll { $0.chin == chin.id }
            b.moments.removeAll { $0.chin == chin.id }
        }
        photos.forEach(dropPhoto)
    }

    func photoURL(_ name: String?) -> URL? { name.flatMap { folder?.appending(path: $0) } }
    private func dropPhoto(_ name: String) { if let u = photoURL(name) { try? FileManager.default.removeItem(at: u) } }

    // MARK: 引っこし

    private struct Parcel: Codable { var app = "sunamofu"; var book: Book; var photos: [String: Data] }

    func parcel() throws -> Data {
        var photos: [String: Data] = [:]
        for m in book.moments { if let n = m.photo, let u = photoURL(n) { photos[n] = try? Data(contentsOf: u) } }
        return try JSONEncoder().encode(Parcel(book: book, photos: photos))
    }

    /// id がおなじ記録は届いたほうに置きかえ、ほかは残す。
    func open(parcel data: Data) throws {
        let p = try JSONDecoder().decode(Parcel.self, from: data)
        guard p.app == "sunamofu" else { throw CocoaError(.fileReadCorruptFile) }
        // 写真の名前は自分で作った形だけ受けつける。
        for (name, body) in p.photos where UUID(uuidString: String(name.dropLast(4))) != nil && name.hasSuffix(".jpg") {
            if let u = photoURL(name) { try body.write(to: u, options: .atomic) }
        }
        change { b in
            b.chins = Self.merge(b.chins, p.book.chins)
            b.airs = Self.merge(b.airs, p.book.airs)
            b.baths = Self.merge(b.baths, p.book.baths)
            b.moments = Self.merge(b.moments, p.book.moments)
        }
    }

    private static func merge<T: Identifiable>(_ mine: [T], _ theirs: [T]) -> [T] {
        let ids = Set(theirs.map(\.id))
        return mine.filter { !ids.contains($0.id) } + theirs
    }
}
