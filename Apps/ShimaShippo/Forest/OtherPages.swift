import SwiftUI
import UniformTypeIdentifiers

struct NotesPage: View {
    var c: Chipmunk
    @Environment(Burrow.self) private var burrow
    @State private var open: Note?
    @State private var other = false
    @State private var day = Date.now
    @State private var only = false
    @State private var gone: Note?

    var body: some View {
        let list = c.notes.reversed().filter { !only || $0.photo != nil }
        ScrollView {
            LazyVStack(spacing: 14) {
                Picker("えらぶ", selection: $only) { Text("ぜんぶ").tag(false); Text("写真だけ").tag(true) }.pickerStyle(.segmented)
                if list.isEmpty { ContentUnavailableView(only ? "写真は まだありません" : "まだ 白い手帳です", systemImage: "leaf") }
                ForEach(list) { n in
                    HStack(alignment: .top, spacing: 14) {
                        VStack(spacing: 2) { Text("\(Cal.g.component(.day, from: n.day))").font(.system(.title, design: .serif, weight: .black)); Text(n.day.formatted(.dateTime.month().weekday(.narrow).locale(Locale(identifier: "ja_JP")))).font(.caption2.bold()).foregroundStyle(Twig.dim) }.frame(width: 52)
                        NoteBody(n: n)
                    }
                    .leaf().contentShape(Rectangle()).onTapGesture { open = n }
                    .contextMenu { Button("この日を けす", systemImage: "trash", role: .destructive) { gone = n } }
                    .accessibilityAddTraits(.isButton).accessibilityAction(named: "この日を けす") { gone = n }
                }
            }.padding(18)
        }
        .background(Twig.paper).navigationTitle("手帳").navigationBarTitleDisplayMode(.inline)
        .toolbar { Button("前の日を書く", systemImage: "calendar.badge.plus") { other = true } }
        .sheet(item: $open) { NoteForm(c: c, day: $0.day) }
        .sheet(isPresented: $other) {
            NavigationStack {
                ScrollView { DatePicker("日", selection: $day, in: ...Date.now, displayedComponents: .date).datePickerStyle(.graphical).padding().environment(\.locale, Locale(identifier: "ja_JP")) }
                    .navigationDestination(for: Date.self) { NoteForm(c: c, day: $0) }
                    .toolbar { Button("つづける") { other = false; let d = Cal.start(day); Task { try? await Task.sleep(for: .seconds(0.6)); open = c.note(on: d) ?? Note(day: d) } }.bold() }
            }.presentationDetents([.large])
        }
        .confirmationDialog("この日の記録を けしますか？", isPresented: Binding(get: { gone != nil }, set: { if !$0 { gone = nil } }), titleVisibility: .visible) {
            Button("けす", role: .destructive) { if let n = gone { var m = c; m.notes.removeAll { $0.id == n.id }; burrow.erase(n.photo); burrow.keep(m) }; gone = nil }
        }
    }
}

/// ごはん。巣箱の中のためこみを想像しながら選ぶ。
struct FoodPage: View {
    var c: Chipmunk
    private static let shelf: [(String, Color, [(String, String)])] = [
        ("毎日", Twig.moss, [("ラット・マウス用ペレット", "ごはんの土台に"), ("ひえ・あわ・麦など", "少しずつ、いろいろ"), ("小松菜・にんじん・かぼちゃ", "小さく切って、水気をふく"), ("新しい水", "毎日とりかえる")]),
        ("ときどき・少しだけ", Twig.acorn, [("ひまわりの種・くるみ", "脂が多い。手からの ごほうびに"), ("りんご・ブルーベリー", "ひとかけ。あまいので ひかえめに"), ("ゆで卵・ミルワーム", "週に1〜2回の たんぱく")]),
        ("あげない", Twig.maple, [("チョコ・ねぎ・アボカド", "中毒のおそれ"), ("もも・さくらんぼ・りんごの種", "シアンのもとになる成分"), ("塩・砂糖のついた ナッツ", "人用の おやつは さける"), ("生の豆・じゃがいもの芽", "おなかと体に悪い")]),
    ]
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                stash
                ForEach(Self.shelf, id: \.0) { s in
                    VStack(alignment: .leading, spacing: 12) {
                        Text(s.0).font(.system(.headline, design: .serif, weight: .black)).foregroundStyle(.white).padding(.horizontal, 14).padding(.vertical, 6).background(s.1, in: Capsule())
                        ForEach(s.2, id: \.0) { f in VStack(alignment: .leading, spacing: 2) { Text(f.0).font(.subheadline.bold()); Text(f.1).font(.caption).foregroundStyle(Twig.dim) } }
                    }.leaf()
                }
                Text("はじめての ものは ひとかけから。病気や 妊娠中の子は 動物病院で 相談してください。").font(.caption).foregroundStyle(Twig.dim)
            }.padding(18)
        }.background(Twig.paper).navigationTitle("ごはん").navigationBarTitleDisplayMode(.inline)
    }

    private var stash: some View {
        let d = SeasonRing.freshDays(c, today: .now)
        return VStack(alignment: .leading, spacing: 8) {
            Text("巣箱の ためこみ").heading()
            Text(d.map { $0 == 0 ? "きょう 生ものを あげました" : "生ものを あげてから \($0)日" } ?? "生ものは のこっていないはず").font(.title3.bold())
            Text("シマリスは 食べものを かくすのが 仕事。ぜんぶ 取りあげず、いたむものだけ ぬきましょう。").font(.subheadline)
        }.leaf((d ?? 0) >= 2 ? Color(red: 0.99, green: 0.90, blue: 0.70) : Twig.leaf)
    }
}

/// 設定・見わけ方・引っこし。
struct NestPage: View {
    @Environment(Burrow.self) private var burrow
    @AppStorage("chirp") private var chirp = false
    @AppStorage("chirpAt") private var at = 1230
    @State private var form: Chipmunk?
    @State private var add = false
    @State private var bye: Chipmunk?
    @State private var file: URL?
    @State private var pick = false
    @State private var say: String?

    var body: some View {
        List {
            Section("うちのシマリス") {
                ForEach(burrow.all) { m in
                    HStack {
                        Button { burrow.selected = m.id } label: { HStack { Image(systemName: burrow.current?.id == m.id ? "checkmark.circle.fill" : "circle"); Text(m.name).bold(); Spacer() }.contentShape(Rectangle()) }.buttonStyle(.plain)
                        Menu { Button("表紙を直す", systemImage: "pencil") { form = m }; Button("手帳ごと けす", systemImage: "trash", role: .destructive) { bye = m } } label: { Image(systemName: "ellipsis.circle").frame(width: 44, height: 36) }.accessibilityLabel("\(m.name)の操作")
                    }
                }
                Button("もう1ぴき", systemImage: "plus") { add = true }
            }
            Section("冷えて動かないとき") {
                Text("ただ寝ているだけなら、体は あたたかく、息も はっきり見えます。冷たく 丸まって 動かないなら、冬眠しかけの うたがい。").font(.subheadline)
                Text("1. 動物病院に電話\n2. 部屋ごと 20〜25℃へ ゆっくり\n3. 目がさめるまで 口に水や食べものを 入れない").font(.subheadline.bold())
            }
            Section("お知らせ") {
                Toggle("毎日と、生ものの片づけ", isOn: $chirp)
                if chirp { DatePicker("時刻", selection: Binding(get: { Cal.g.startOfDay(for: .now).addingTimeInterval(Double(at) * 60) }, set: { let p = Cal.g.dateComponents([.hour, .minute], from: $0); at = p.hour! * 60 + p.minute! }), displayedComponents: .hourAndMinute) }
            }
            Section("引っこし") {
                if let file { ShareLink("荷物を 保存・送る", item: file) } else { Button("荷物を まとめる") { do { file = try burrow.crate() } catch { say = "まとめられませんでした。" } } }
                Button("荷物を ひらく") { pick = true }
                Text("記録と写真は この iPhone の中だけに あります。").font(.caption).foregroundStyle(Twig.dim)
            }
            Section {
                Link("使い方と お問い合わせ", destination: URL(string: "https://ryomasolid.github.io/support-shimashippo.html")!)
                Link("プライバシー", destination: URL(string: "https://ryomasolid.github.io/privacy-shimashippo.html")!)
                Text("めやすの出典：RSPCA（英国動物虐待防止協会）の シマリスの飼い方、国内の飼育解説。診断を するものでは ありません。シマリスは 逃がさず、さいごまで。").font(.caption).foregroundStyle(Twig.dim)
            }
            if let t = burrow.trouble { Text(t).foregroundStyle(Twig.maple) }
        }
        .scrollContentBackground(.hidden).background(Twig.paper).navigationTitle("巣箱").navigationBarTitleDisplayMode(.inline)
        .sheet(item: $form) { ProfileForm(old: $0) }.sheet(isPresented: $add) { ProfileForm(old: nil) }
        .onChange(of: chirp) { _, on in Task { if on, await !Chirp.ask() { chirp = false; say = "iPhoneの設定で、しましっぽの通知を 許可してください。" }; await Chirp.plan(burrow.all) } }
        .onChange(of: at) { Task { await Chirp.plan(burrow.all) } }
        .fileImporter(isPresented: $pick, allowedContentTypes: [.json]) { r in
            guard let u = try? r.get() else { return }
            let ok = u.startAccessingSecurityScopedResource(); defer { if ok { u.stopAccessingSecurityScopedResource() } }
            do { try burrow.uncrate(Data(contentsOf: u)); say = "ひらきました。" } catch { say = "しましっぽの荷物では ないようです。" }
        }
        .confirmationDialog("\(bye?.name ?? "")の手帳を ぜんぶ けしますか？ もどせません。", isPresented: Binding(get: { bye != nil }, set: { if !$0 { bye = nil } }), titleVisibility: .visible) { Button("けす", role: .destructive) { if let b = bye { burrow.forget(b) }; bye = nil } }
        .alert(say ?? "", isPresented: Binding(get: { say != nil }, set: { _ in say = nil })) { Button("OK") {} }
    }
}
