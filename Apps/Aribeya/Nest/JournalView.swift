import SwiftUI
import UniformTypeIdentifiers
import UserNotifications

struct JournalView: View {
    var c: Colony
    @EnvironmentObject private var shelf: Shelf
    @State private var open: Log?
    @State private var erase: Log?
    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                if c.logs.isEmpty { ContentUnavailableView("まだ 観察が ありません", systemImage: "ant", description: Text("「巣」の 観察を書く から")).padding(.top, 60) }
                ForEach(c.logs.reversed()) { l in
                    HStack(alignment: .top, spacing: 12) {
                        VStack(spacing: 0) { Circle().fill(l.count != nil ? Soil.amber : Soil.room).frame(width: 14, height: 14); Rectangle().fill(Soil.light).frame(width: 3) }
                        VStack(alignment: .leading, spacing: 7) {
                            Text(Words.full(l.at)).font(.footnote.weight(.bold)).foregroundStyle(Soil.quiet)
                            if let n = l.count { Text("働きアリ \(n.workers)　卵 \(n.eggs)　幼虫 \(n.larvae)　まゆ \(n.pupae)").font(.subheadline.weight(.heavy)) }
                            if !l.cares.isEmpty || l.temp != nil { HStack(spacing: 12) { ForEach(Care.allCases.filter(l.cares.contains)) { k in Label(k.name, systemImage: k.icon) }; if let t = l.temp { Text("\(Words.num(t))℃") } }.font(.footnote.weight(.bold)).foregroundStyle(Soil.amber).lineLimit(1).minimumScaleFactor(0.7) }
                            if !l.text.isEmpty { Text(l.text) }
                            if let i = shelf.photo(c.id, l.photo) { Color.clear.frame(height: 190).overlay { Image(uiImage: i).resizable().scaledToFill() }.clipShape(RoundedRectangle(cornerRadius: 16)).accessibilityElement().accessibilityLabel("写真") }
                        }.padding(.bottom, 24)
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle()).onTapGesture { open = l }.contextMenu { Button("この観察を消す", systemImage: "trash", role: .destructive) { erase = l } }
                    .accessibilityAction(named: "直す") { open = l }.accessibilityAction(named: "消す") { erase = l }
                }
            }.padding(18)
        }
        .sheet(item: $open) { LogForm(c: c, old: $0) }
        .confirmationDialog("この観察を 消しますか？", isPresented: Binding(get: { erase != nil }, set: { if !$0 { erase = nil } }), titleVisibility: .visible) { Button("消す", role: .destructive) { if let e = erase { shelf.dropPhoto(c.id, e.photo); shelf.edit(c.id) { $0.logs.removeAll { $0.id == e.id } } }; erase = nil } }
    }
}

struct GuideView: View {
    var c: Colony
    @Binding var open: String
    @EnvironmentObject private var shelf: Shelf
    @AppStorage("knock") private var knock = false
    @AppStorage("knockHour") private var hour = 19
    @State private var fix = false
    @State private var bye = false
    @State private var file: URL?
    @State private var pick = false
    @State private var say: String?

    private static let pages: [(String, String)] = [
        ("女王を つかまえたら", "羽を落とした 女王なら、水をふくませた 綿の 試験管に。暗くして、1〜2週間は そっと。羽が ついたままの 女王は、交尾が すんでいないことが あります。"),
        ("水が いちばん大事", "アリは エサより 先に、かわきで 弱ります。綿が 黄色くなったり、水が 少なくなったら とりかえを。"),
        ("みつと 虫", "みつは 働きアリの 元気のもと。うすめた はちみつや メープルを 1てき。虫は 幼虫を そだてる たんぱく。野外の虫は 農薬に 注意。"),
        ("脱走を ふせぐ", "すき間は アリの 頭の 幅で 通れます。ふたと チューブの つなぎ目を 毎回 確かめて。"),
        ("冬ごし", "11月ごろから エサを へらし、2週間ほどかけて 5〜10℃へ。3〜5か月 休ませ、春に ゆっくり もどします。水だけは 切らさずに。"),
        ("外に 放さない", "飼ったアリは、つかまえた場所と ちがう所に 放さないで。外国産の アリは 法律で 飼えない種が います。"),
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Chamber(c.species.name) { Text(c.species.note).font(.subheadline); Text("卵から 働きアリまで \(c.species.firstWorker.lowerBound)〜\(c.species.firstWorker.upperBound)日ほど（25℃前後）").font(.subheadline.weight(.bold)) }
                ForEach(Self.pages, id: \.0) { p in Chamber(p.0) { Text(p.1).font(.subheadline) } }
                Chamber("お知らせ") {
                    Toggle("世話の日を 知らせる", isOn: $knock)
                    if knock { Stepper("\(hour)時ごろ", value: $hour, in: 6...22) }
                }
                Chamber("この巣") { btn("名前・種類を 直す", "pencil") { fix = true }; btn("この巣を 消す", "trash", Soil.red) { bye = true } }
                Chamber("機種変更") {
                    if let file { ShareLink(item: file) { Label("ファイルを 保存・送る", systemImage: "square.and.arrow.up").frame(minHeight: 44) } } else { btn("ファイルを つくる", "shippingbox") { do { file = try shelf.parcel() } catch { say = "つくれませんでした。" } } }
                    btn("ファイルから もどす", "tray.and.arrow.down") { pick = true }
                    Text("記録と写真は、この iPhone の中だけに あります。").font(.footnote).foregroundStyle(Soil.quiet)
                }
                HStack(spacing: 24) { Link("使い方・お問い合わせ", destination: URL(string: "https://ryomasolid.github.io/support-aribeya.html")!); Link("プライバシー", destination: URL(string: "https://ryomasolid.github.io/privacy-aribeya.html")!) }.font(.footnote.weight(.bold))
                Text("冬眠の温度と期間は、AntKeepers の飼育案内と、国内のアリ飼育の解説をもとにした めやすです。日数は 種や温度で かわります。").font(.footnote).foregroundStyle(Soil.quiet)
            }.padding(.horizontal, 16).padding(.bottom, 24)
        }
        .sheet(isPresented: $fix) { ColonyForm(old: c) { _ in } }
        .onChange(of: knock) { Task { if knock, (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) != true { knock = false; say = "iPhoneの設定で、ありべやの通知を 許可してください。" }; Knock.reset(shelf.colonies) } }
        .onChange(of: hour) { Knock.reset(shelf.colonies) }
        .fileImporter(isPresented: $pick, allowedContentTypes: [.json]) { r in if let u = try? r.get() { let ok = u.startAccessingSecurityScopedResource(); defer { if ok { u.stopAccessingSecurityScopedResource() } }; do { try shelf.receive(Data(contentsOf: u)); say = "もどしました。" } catch { say = "ありべやの ファイルでは ないようです。" } } }
        .confirmationDialog("「\(c.name)」の記録を ぜんぶ消しますか？ もどせません。", isPresented: $bye, titleVisibility: .visible) { Button("消す", role: .destructive) { open = ""; shelf.remove(c.id) } }
        .alert(say ?? "", isPresented: Binding(get: { say != nil }, set: { if !$0 { say = nil } })) { Button("OK") {} }
    }
    private func btn(_ t: String, _ i: String, _ col: Color = Soil.amber, _ f: @escaping () -> Void) -> some View { Button(action: f) { Label(t, systemImage: i).font(.headline).frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).foregroundStyle(col).contentShape(Rectangle()) }.buttonStyle(.plain) }
}
