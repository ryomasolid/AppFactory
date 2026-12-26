import StoreKit
import SwiftUI

/// 抱卵。母エビごとの見こみと、これまでの結果。
struct BroodView: View {
    var tank: Tank
    @EnvironmentObject private var shelf: Shelf
    @State private var adding = false
    @State private var ending: Brood?
    @State private var card: Brood?
    @State private var wipe: Brood?

    var body: some View {
        let past = tank.broods.filter { $0.end != nil }.sorted { $0.ended! > $1.ended! }, good = past.filter { $0.end == .hatched }
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if tank.carrying.isEmpty { Pane(title: nil) { VStack(spacing: 12) { ShrimpArt(breed: tank.breed, eggs: true).frame(height: 120); Text("おなかに卵をかかえた子を見つけたら").font(.headline); Text("見つけた日から、ふ化の見こみを出します。").font(.subheadline).foregroundStyle(Glass.foam) }.frame(maxWidth: .infinity) } }
                    ForEach(tank.carrying) { mother($0) }
                    Button("抱卵を見つけた") { adding = true }.buttonStyle(CoralButton()).accessibilityIdentifier("brood-add")
                    if !past.isEmpty {
                        Pane(title: "これまで") {
                            HStack(spacing: 0) {
                                number("\(good.count)回", "ふ化")
                                number("\(good.map(\.babies).reduce(0, +))匹", "生まれた子")
                                number(good.isEmpty ? "–" : "\((Double(good.compactMap(\.days).reduce(0, +)) / Double(good.count)).neat)日", "平均の日数")
                            }
                            ForEach(past) { b in
                                Divider().overlay(.white.opacity(0.15))
                                HStack {
                                    Image(systemName: b.end == .hatched ? "sparkles" : "circle.dotted").foregroundStyle(b.end == .hatched ? Glass.moss : Glass.foam)
                                    VStack(alignment: .leading, spacing: 2) { Text(b.name).font(.subheadline.bold()); Text("\(b.found.ja("M/d"))〜\(b.ended!.ja("M/d"))（\(b.days!)日）").font(.caption).foregroundStyle(Glass.foam) }
                                    Spacer()
                                    Text(b.end == .hatched ? "\(b.babies)匹" : "脱卵").font(.headline)
                                    Menu { if b.end == .hatched { Button("カードにする", systemImage: "square.and.arrow.up") { card = b } }; Button("消す", systemImage: "trash", role: .destructive) { wipe = b } } label: { Image(systemName: "ellipsis").frame(width: 40, height: 40).contentShape(Rectangle()) }.accessibilityLabel("\(b.name)のメニュー")
                                }
                            }
                        }
                    }
                    Text("ふ化の見こみは、22℃で28日・1℃ごとに約2日という目安に、この水そうの実績を足したものです。前後することがあります。").font(.caption).foregroundStyle(Glass.foam)
                }
                .padding(16)
            }
            .background(Glass.deep).navigationTitle("抱卵")
        }
        .sheet(isPresented: $adding) { BroodSheet(tank: tank) }
        .sheet(item: $ending) { b in EndSheet(tank: tank, brood: b) { card = $0 } }
        .sheet(item: $card) { BirthCard(tank: tank, brood: $0) }
        .confirmationDialog("この抱卵の記録を消しますか？", isPresented: Binding(get: { wipe != nil }, set: { if !$0 { wipe = nil } }), titleVisibility: .visible, presenting: wipe) { b in
            Button("消す", role: .destructive) { shelf.edit(tank.id) { $0.broods.removeAll { $0.id == b.id } }; Bell.sync(shelf.tanks) }
        }
    }

    private func number(_ v: String, _ t: String) -> some View { VStack(spacing: 2) { Text(v).font(.title3.bold()); Text(t).font(.caption).foregroundStyle(Glass.foam) }.frame(maxWidth: .infinity) }

    private func mother(_ b: Brood) -> some View {
        let f = Forecast(b, in: tank), day = b.found.gap(to: Date()), all = max(1, b.found.gap(to: f.to))
        return Pane(title: nil) {
            HStack(spacing: 14) {
                ShrimpArt(breed: tank.breed, eggs: true, eyed: b.eyes != nil).frame(width: 118)
                VStack(alignment: .leading, spacing: 2) {
                    Text(b.name).font(.headline)
                    Text(f.state() == .waiting ? "あと \(f.left())日くらい" : f.state() == .soon ? "そろそろふ化" : "ふ化した？").font(.title2.bold()).foregroundStyle(Glass.coral)
                    Text("\(f.from.ja("M月d日"))〜\(f.to.ja("M月d日"))").font(.subheadline)
                }
            }
            // 1日＝1つぶ
            HStack(spacing: 2) { ForEach(0..<all, id: \.self) { i in Capsule().fill(i < day ? Glass.coral : i >= b.found.gap(to: f.from) ? Glass.moss.opacity(0.7) : .white.opacity(0.18)).frame(height: 12) } }.accessibilityLabel("\(day)日目")
            Text("見つけて \(day)日目・\(f.why)").font(.caption).foregroundStyle(Glass.foam)
            HStack {
                Button { shelf.edit(tank.id) { t in if let i = t.broods.firstIndex(where: { $0.id == b.id }) { t.broods[i].eyes = b.eyes == nil ? Date() : nil } }; Bell.sync(shelf.tanks) } label: { Label(b.eyes == nil ? "卵に目が見えた" : "目が見えた（\(b.eyes!.ja("M/d"))）", systemImage: b.eyes == nil ? "eye" : "checkmark") }.accessibilityIdentifier("eyes-\(b.name)")
                Spacer()
                Button("結果を記録") { ending = b }.bold().accessibilityIdentifier("end-\(b.name)")
            }
            .font(.subheadline).foregroundStyle(Glass.coral).buttonStyle(.borderless)
        }
    }
}

struct BroodSheet: View {
    var tank: Tank
    @EnvironmentObject private var shelf: Shelf
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var found = Date()
    var body: some View {
        NavigationStack {
            Form {
                Section { TextField("呼び名（なくてもよい）", text: $name).accessibilityIdentifier("brood-name"); DatePicker("見つけた日", selection: $found, in: ...Date(), displayedComponents: .date).environment(\.locale, Date.greg.locale!) } footer: { Text("もようや場所で呼び名をつけておくと、何匹かいても見分けられます。") }
            }
            .scrollContentBackground(.hidden).background(Glass.deep).navigationTitle("抱卵を見つけた").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("保存") {
                    let n = name.trimmingCharacters(in: .whitespaces)
                    shelf.edit(tank.id) { $0.broods.append(Brood(name: n.isEmpty ? "母エビ\($0.broods.count + 1)" : n, found: found)) }
                    Bell.sync(shelf.tanks); dismiss()
                }.bold().accessibilityIdentifier("brood-save") }
            }
        }
        .presentationDetents([.medium, .large]).foregroundStyle(.white).tint(Glass.coral).preferredColorScheme(.dark)
    }
}

private struct EndSheet: View {
    var tank: Tank
    var brood: Brood
    var born: (Brood) -> Void
    @EnvironmentObject private var shelf: Shelf
    @Environment(\.dismiss) private var dismiss
    @Environment(\.requestReview) private var requestReview
    @AppStorage("praised") private var praised = 0
    @State private var end = Brood.End.hatched
    @State private var date = Date()
    @State private var babies = 10

    var body: some View {
        NavigationStack {
            Form {
                Picker("結果", selection: $end) { Text("ふ化した").tag(Brood.End.hatched); Text("脱卵した").tag(Brood.End.dropped) }.pickerStyle(.segmented)
                DatePicker("日にち", selection: $date, in: brood.found...max(brood.found, Date()), displayedComponents: .date).environment(\.locale, Date.greg.locale!)
                if end == .hatched { Section { Stepper("稚エビ およそ \(babies)匹", value: $babies, in: 0...200).accessibilityIdentifier("babies") } footer: { Text("水そうの数に足されます。") } }
            }
            .scrollContentBackground(.hidden).background(Glass.deep).navigationTitle(brood.name).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("保存", action: save).bold().accessibilityIdentifier("end-save") }
            }
        }
        .presentationDetents([.medium, .large]).foregroundStyle(.white).tint(Glass.coral).preferredColorScheme(.dark)
    }

    private func save() {
        var b = brood
        (b.end, b.ended, b.babies) = (end, date, end == .hatched ? babies : 0)
        shelf.edit(tank.id) { t in if let i = t.broods.firstIndex(where: { $0.id == b.id }) { t.broods[i] = b } }
        Bell.sync(shelf.tanks)
        dismiss()
        guard end == .hatched else { return }
        // ふ化したうれしい時に。1回目はカードを見せ、2回目と6回目に評価をお願いする
        praised += 1
        if praised == 2 || praised == 6 { requestReview() } else { Task { try? await Task.sleep(for: .seconds(0.6)); born(b) } }
    }
}

/// 稚エビ誕生のシェアカード。
struct BirthCard: View {
    var tank: Tank
    var brood: Brood
    @Environment(\.dismiss) private var dismiss
    @State private var made: UIImage?
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                art.clipShape(RoundedRectangle(cornerRadius: 26))
                if let made { ShareLink(item: Image(uiImage: made), message: Text("#つぶえび #ビーシュリンプ \(StoreLink.url)"), preview: SharePreview("稚エビ誕生", image: Image(uiImage: made))) { Text("シェアする") }.buttonStyle(CoralButton()).accessibilityIdentifier("share") }
            }
            .padding(24).frame(maxHeight: .infinity).background(Glass.deep).navigationTitle("誕生カード").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("閉じる") { dismiss() }.accessibilityIdentifier("card-close") }
        }
        .foregroundStyle(.white).tint(Glass.coral).preferredColorScheme(.dark)
        .onAppear { let r = ImageRenderer(content: art.foregroundStyle(.white)); r.scale = 3; made = r.uiImage }
    }

    private var art: some View {
        VStack(spacing: 10) {
            Text("稚エビ誕生").font(.system(size: 40, weight: .heavy))
            Text("およそ \(brood.babies)匹").font(.title2.bold()).foregroundStyle(Glass.amber)
            ZStack {
                ShrimpArt(breed: tank.breed).frame(width: 210).offset(y: -22)
                ForEach(0..<min(14, brood.babies), id: \.self) { i in ShrimpArt(breed: tank.breed).frame(width: 40).scaleEffect(x: i % 2 == 0 ? 1 : -1).offset(x: Double(i % 7 - 3) * 44, y: 62 + Double(i / 7) * 32) }
            }
            .frame(width: 330, height: 210)
            Text("\(brood.name)・抱卵 \(brood.days ?? 0)日").font(.headline)
            HStack { Text((brood.ended ?? Date()).ja("yyyy.M.d")); Spacer(); Text("つぶえび").bold() }.font(.caption).foregroundStyle(Glass.foam)
        }
        .padding(22).frame(width: 340).background(Glass.sky)
    }
}

enum StoreLink { static let url = "https://apps.apple.com/jp/app/id6852561245" }
