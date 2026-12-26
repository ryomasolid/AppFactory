import SwiftUI

/// こよみ。1日のマスに、ひろった数だけたまごがならぶ。
struct CalendarRoom: View {
    @Environment(CoopBook.self) private var coop
    @State private var month = Date()
    @State private var day = Date()
    @State private var writing = false
    @State private var chosen: Egg?
    @State private var card = false

    private var first: Date { Date.cal.date(from: Date.cal.dateComponents([.year, .month], from: month))! }

    var body: some View {
        let count = Date.cal.range(of: .day, in: .month, for: first)!.count, lead = Date.cal.component(.weekday, from: first) - 1
        let byDay = Dictionary(grouping: coop.data.eggs) { $0.day.key }
        let total = (0..<count).reduce(0) { $0 + (byDay[first.plus($1).key]?.count ?? 0) }
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    HStack {
                        Button { move(-1) } label: { Image(systemName: "chevron.left").frame(width: 44, height: 44) }.accessibilityLabel("前の月")
                        Spacer()
                        VStack(spacing: 0) { Text(first.say("yyyy年M月")).font(.title3.bold()); Text("\(total)こ").font(.subheadline.bold()).foregroundStyle(Straw.quiet) }
                        Spacer()
                        Button { move(1) } label: { Image(systemName: "chevron.right").frame(width: 44, height: 44) }.disabled(Date.cal.isDate(first, equalTo: Date(), toGranularity: .month)).accessibilityLabel("次の月")
                    }
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
                        ForEach(["日", "月", "火", "水", "木", "金", "土"], id: \.self) { Text($0).font(.caption.bold()).foregroundStyle(Straw.quiet) }
                        ForEach(0..<lead, id: \.self) { i in Color.clear.frame(height: 62).id("blank\(i)") }
                        ForEach(0..<count, id: \.self) { i in cell(first.plus(i), byDay[first.plus(i).key] ?? []) }
                    }
                    detail
                }
                .padding(16)
            }
            .background(Straw.mist).navigationTitle("こよみ").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("月のカード", systemImage: "square.and.arrow.up") { card = true }.accessibilityIdentifier("month-card") }
        }
        .sheet(isPresented: $writing) { NoteSheet(day: day) }
        .sheet(item: $chosen) { ShellSheet(egg: $0) }
        .sheet(isPresented: $card) { MonthCard(first: first, eggs: (0..<count).flatMap { byDay[first.plus($0).key] ?? [] }) }
    }

    private func move(_ n: Int) { month = Date.cal.date(byAdding: .month, value: n, to: first)!; day = n < 0 || !Date.cal.isDate(month, equalTo: Date(), toGranularity: .month) ? month : Date() }

    private func cell(_ d: Date, _ eggs: [Egg]) -> some View {
        let future = d > Date(), on = d.dawn == day.dawn
        return Button { day = d } label: {
            VStack(spacing: 3) {
                Text(d.say("d")).font(.caption.weight(on ? .black : .medium))
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(12), spacing: 1), count: 3), spacing: 1) { ForEach(eggs.prefix(6)) { EggArt($0).frame(width: 12, height: 15) } }.frame(height: 32, alignment: .top)
                Circle().fill(coop.data.notes[d.key] == nil ? .clear : Straw.indigo).frame(width: 5)
            }
            .padding(.vertical, 4).frame(maxWidth: .infinity).background(on ? Straw.yolk.opacity(0.5) : .white.opacity(future ? 0.3 : 1), in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain).disabled(future).opacity(future ? 0.4 : 1).accessibilityLabel("\(d.say("M月d日")) たまご\(eggs.count)こ")
    }

    private var detail: some View {
        let eggs = coop.eggs(on: day)
        return VStack(spacing: 10) {
            Head(text: day.say("M月d日（E）"))
            HStack(spacing: 6) {
                if eggs.isEmpty { Text("たまごの記録はありません").foregroundStyle(Straw.quiet) }
                ScrollView(.horizontal, showsIndicators: false) { HStack(spacing: 6) { ForEach(eggs) { e in Button { chosen = e } label: { EggArt(e).frame(width: 36, height: 46) }.buttonStyle(.plain) } } }
                Button { coop.pick(on: day) } label: { Label("1こ", systemImage: "plus").font(.subheadline.bold()).padding(.horizontal, 12).frame(height: 44).background(Straw.yolk, in: Capsule()) }.buttonStyle(.plain).accessibilityIdentifier("day-add")
            }
            .sheetlet()
            Button { writing = true } label: { NoteFace(note: coop.note(day), empty: "この日のようすを書く") }.buttonStyle(.plain)
        }
    }
}

/// ひと月ぶんのたまごをならべたシェアカード。
struct MonthCard: View {
    var first: Date
    var eggs: [Egg]
    @Environment(CoopBook.self) private var coop
    @Environment(\.dismiss) private var dismiss
    @State private var shot: UIImage?

    var body: some View {
        NavigationStack {
            VStack(spacing: 22) {
                face.clipShape(RoundedRectangle(cornerRadius: 18)).shadow(color: .black.opacity(0.12), radius: 10, y: 5)
                if let shot { ShareLink(item: Image(uiImage: shot), message: Text("#ころたま #うずらのいる暮らし \(AppLink.store)"), preview: SharePreview("今月のたまご", image: Image(uiImage: shot))) { Text("シェアする") }.buttonStyle(YolkButton()).accessibilityIdentifier("share") }
            }
            .padding(24).frame(maxHeight: .infinity).background(Straw.mist).navigationTitle("月のカード").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("閉じる") { dismiss() }.accessibilityIdentifier("card-close") }
        }
        .onAppear { let r = ImageRenderer(content: face.foregroundStyle(Straw.ink)); r.scale = 3; shot = r.uiImage }
    }

    private var face: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(first.say("yyyy年M月")).font(.headline)
                    HStack(alignment: .firstTextBaseline, spacing: 3) { Text("\(eggs.count)").font(.system(size: 64, weight: .black)); Text("この たまご").font(.headline) }
                }
                Spacer()
                if let q = coop.data.quails.first { QuailArt(coat: q.coat).frame(width: 84, height: 84) }
            }
            let rows = eggs.prefix(80).map { $0 }
            VStack(alignment: .leading, spacing: 4) {
                ForEach(0..<max(1, (rows.count + 9) / 10), id: \.self) { r in HStack(spacing: 4) { ForEach(rows.dropFirst(r * 10).prefix(10)) { EggArt($0).frame(width: 25, height: 32) } } }
            }
            .padding(10).frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading).background(Straw.pulp, in: RoundedRectangle(cornerRadius: 14))
            HStack { Text(coop.data.quails.map(\.name).joined(separator: "・")).lineLimit(1); Spacer(); Text("ころたま").bold() }.font(.caption)
        }
        .padding(18).frame(width: 340).background(.white)
    }
}

enum AppLink { static let store = "https://apps.apple.com/jp/app/id6852561214" }
