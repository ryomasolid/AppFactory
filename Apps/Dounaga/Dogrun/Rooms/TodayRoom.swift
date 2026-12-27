import SwiftData
import SwiftUI

struct TodayRoom: View {
    var pup: Pup
    var today: Int
    @State private var writing = false

    private var facts: [Fact] { pup.pages.map(\.fact) }
    private var heads: [Heads] { BackWatch.look(facts, ideal: pup.ideal, today: today, restLeft: pup.resting?.left(today)) }

    var body: some View {
        let page = pup.page(today)
        ScrollView {
            VStack(spacing: 14) {
                Button { writing = true } label: { Label(page == nil ? "きょうを記録する" : "きょうの記録を直す", systemImage: "pencil.line") }
                    .buttonStyle(MainButton()).accessibilityIdentifier("write")
                ForEach(heads) { HeadsRow(heads: $0) }
                if let r = pup.resting { RestStrip(rest: r, today: today) }
                Paper("この7日の\(pup.name)", trailing: streak) {
                    LongDog(coat: pup.coat, links: BackWatch.body(facts, days: 7, today: today)).frame(height: 178)
                    Text("1日記録すると、体がひと節つながります。").font(.footnote).foregroundStyle(Paint.latte)
                    key
                }
                Paper("きょう", trailing: Say.day(today)) {
                    if let page { DayLine(page: page) } else { Text("まだ書いていません。歩き方をえらぶだけでも残せます。").font(.subheadline).foregroundStyle(Paint.latte) }
                }
                Paper("この1か月", trailing: "\(month)日つながった") {
                    LongDog(coat: pup.coat, links: BackWatch.body(facts, days: 30, today: today), letters: false).frame(height: 128)
                    ShareLink(item: card, preview: SharePreview("\(pup.name)のどうなが日記", image: card)) { Label("長い\(pup.name)をシェア", systemImage: "square.and.arrow.up").font(.subheadline.weight(.bold)).frame(maxWidth: .infinity, minHeight: 44) }
                        .background(Paint.milk, in: RoundedRectangle(cornerRadius: 12))
                }
            }
            .padding(16)
        }
        .background(Paint.milk)
        .navigationTitle(pup.name + (pup.age.map { "　\($0)" } ?? "")).navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $writing) { WriteSheet(pup: pup, stamp: today) }
    }

    private var month: Int { BackWatch.body(facts, days: 30, today: today).filter { $0.gait != nil }.count }
    private var streak: String { "\(BackWatch.body(facts, days: 7, today: today).filter { $0.gait != nil }.count)/7日" }

    private var key: some View {
        HStack(spacing: 12) {
            ForEach(Gait.allCases.dropFirst()) { g in
                HStack(spacing: 5) { RoundedRectangle(cornerRadius: 3).fill(Paint.gait(g)).frame(width: 12, height: 12); Text(g.label).font(.caption.weight(.semibold)) }
            }
        }.foregroundStyle(Paint.latte)
    }

    @MainActor private var card: Image {
        let r = ImageRenderer(content: ShareCard(name: pup.name, coat: pup.coat, links: BackWatch.body(facts, days: 30, today: today), days: month))
        r.scale = 3
        return r.uiImage.map { Image(uiImage: $0) } ?? Image(systemName: "dog")
    }
}

struct ShareCard: View {
    var name: String, coat: Coat, links: [Link], days: Int
    var body: some View {
        VStack(spacing: 12) {
            Text("\(name)、\(days)日ぶん のびました").font(.title3.weight(.heavy))
            LongDog(coat: coat, links: links, letters: false).frame(height: 130)
            Text("どうなが日記　ryomasolid.github.io/apps/").font(.caption.weight(.semibold)).foregroundStyle(Paint.latte)
        }
        .padding(24).frame(width: 390).foregroundStyle(Paint.cocoa).fontDesign(.rounded).background(Paint.milk)
    }
}

struct RestStrip: View {
    var rest: Rest
    var today: Int
    var body: some View {
        let left = rest.left(today)
        VStack(alignment: .leading, spacing: 10) {
            HStack { Label("安静 \(rest.day(today))日目", systemImage: "bed.double.fill").font(.headline); Spacer(); Text(left > 0 ? "あと\(left)日" : "予定の日です").font(.subheadline.weight(.bold)) }
            ProgressView(value: Double(min(rest.day(today), rest.days)), total: Double(rest.days)).tint(.white)
        }
        .padding(16).foregroundStyle(.white).background(Paint.blanket, in: RoundedRectangle(cornerRadius: 18))
    }
}

struct DayLine: View {
    var page: Page
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 14) {
                if let g = page.gait { Label(g.label, systemImage: "pawprint.fill").foregroundStyle(g == .fine ? Paint.blanket : g == .sore ? Paint.level(.care) : Paint.alert) }
                if page.walk > 0 { Label("\(page.walk)分", systemImage: "figure.walk") }
                if page.hops > 0 { Label("\(page.hops)回", systemImage: "arrow.down.to.line").accessibilityLabel("飛びおり\(page.hops)回") }
                if let k = page.kilos { Label(Say.kg(k), systemImage: "scalemass") }
            }
            .font(.subheadline.weight(.bold)).lineLimit(1).minimumScaleFactor(0.75)
            if !page.signs.isEmpty { Text(page.signs.map(\.label).joined(separator: "・")).font(.subheadline).foregroundStyle(Paint.alert) }
            if !page.words.isEmpty { Text(page.words).font(.body) }
            if let d = page.photo, let ui = UIImage(data: d) {
                Color.clear.aspectRatio(1.5, contentMode: .fit).overlay { Image(uiImage: ui).resizable().scaledToFill() }.clipShape(RoundedRectangle(cornerRadius: 14)).accessibilityLabel("写真")
            }
        }
    }
}
