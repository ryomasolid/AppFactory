import SwiftData
import SwiftUI

/// 月ごとに1匹の長い犬。下にその月のページ。
struct DiaryRoom: View {
    var pup: Pup
    var today: Int
    @Environment(\.modelContext) private var ctx
    @State private var month = Stamp.today / 100
    @State private var editing: Day?
    @State private var other = false
    @State private var date = Date.now
    @State private var doomed: Page?
    struct Day: Identifiable { var id: Int }

    private var pages: [Page] { pup.newest.filter { $0.stamp / 100 == month } }
    private var links: [Link] {
        let first = month * 100 + 1, next = Stamp.of(Stamp.cal.date(byAdding: .month, value: 1, to: Stamp.date(first))!)
        return (0..<Stamp.gap(first, next)).map { n in
            let s = Stamp.move(first, n), p = pup.page(s)
            return Link(stamp: s, gait: p == nil ? nil : (p!.gait ?? .fine))
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                Paper {
                    HStack {
                        Button { shift(-1) } label: { Image(systemName: "chevron.left").frame(width: 44, height: 44) }.accessibilityLabel("前の月")
                        Spacer(); Text(Say.month(month * 100 + 1)).font(.title3.weight(.heavy)); Spacer()
                        Button { shift(1) } label: { Image(systemName: "chevron.right").frame(width: 44, height: 44) }.accessibilityLabel("次の月").disabled(month >= today / 100)
                    }
                    LongDog(coat: pup.coat, links: links, letters: false).frame(height: 118)
                    HStack { sum("記録", "\(pages.count)日"); sum("散歩", "\(pages.reduce(0) { $0 + $1.walk })分"); sum("飛びおり", "\(pages.reduce(0) { $0 + $1.hops })回") }
                }
                if pages.isEmpty { ContentUnavailableView("この月のページはありません", systemImage: "book.closed", description: Text("右上の＋から、前の日も書けます。")).frame(minHeight: 220) }
                ForEach(pages) { p in
                    Paper(Say.day(p.stamp)) { DayLine(page: p) }
                        .contentShape(Rectangle()).onTapGesture { editing = Day(id: p.stamp) }
                        .contextMenu { Button("この日を消す", systemImage: "trash", role: .destructive) { doomed = p } }
                        .accessibilityAddTraits(.isButton).accessibilityAction(named: "この日を消す") { doomed = p }
                }
            }
            .padding(16)
        }
        .background(Paint.milk).navigationTitle("日記").navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarLeading) { Button { other = true } label: { Image(systemName: "plus") }.accessibilityLabel("別の日を書く") } }
        .sheet(item: $editing) { WriteSheet(pup: pup, stamp: $0.id) }
        .sheet(isPresented: $other) {
            NavigationStack {
                DatePicker("書く日", selection: $date, in: ...Date.now, displayedComponents: .date).datePickerStyle(.graphical).padding()
                    .environment(\.locale, Locale(identifier: "ja_JP"))
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("この日を書く") { other = false; let s = Stamp.of(date); DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { editing = Day(id: s) } } } }
            }.presentationDetents([.medium, .large])
        }
        .confirmationDialog("この日の記録を消しますか？", isPresented: Binding(get: { doomed != nil }, set: { if !$0 { doomed = nil } }), titleVisibility: .visible) {
            Button("消す", role: .destructive) { if let d = doomed { ctx.delete(d); try? ctx.save() }; doomed = nil }
        }
    }

    private func shift(_ n: Int) { month = Stamp.of(Stamp.cal.date(byAdding: .month, value: n, to: Stamp.date(month * 100 + 1))!) / 100 }
    private func sum(_ t: String, _ v: String) -> some View { VStack(spacing: 2) { Text(v).font(.headline); Text(t).font(.caption).foregroundStyle(Paint.latte) }.frame(maxWidth: .infinity) }
}
