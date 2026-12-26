import SwiftData
import SwiftUI

struct BriefScreen: View {
    var today: Int
    @Environment(\.modelContext) private var context
    @Query(sort: \DayPage.key) private var pages: [DayPage]
    @Query(sort: \Remedy.made) private var remedies: [Remedy]
    @Query(sort: \Visit.date) private var visits: [Visit]
    @State private var days = 14
    @State private var adding = false
    @State private var editing: Visit?
    @State private var file: URL?

    private var coming: Visit? { visits.first { Ymd.key($0.date) >= today } }

    var body: some View {
        let paper = BriefPaper(brief: Brief(marks: pages.map(\.mark), today: today, days: days), uses: uses, ask: coming?.ask ?? "")
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    visitCard
                    Picker("期間", selection: $days) {
                        Text("2週間").tag(14)
                        Text("4週間").tag(28)
                        Text("3か月").tag(90)
                    }
                    .pickerStyle(.segmented)
                    paper
                        .environment(\.colorScheme, .light)
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    Button { file = Self.pdf(paper) } label: {
                        Label("PDFにして共有", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(paper.brief.filled == 0)
                    .accessibilityIdentifier("brief-share")
                }
                .padding(16)
            }
            .background(Hue.paper.ignoresSafeArea())
            .navigationTitle("受診メモ")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $adding) { VisitSheet(visit: nil) }
            .sheet(item: $editing) { VisitSheet(visit: $0) }
            .sheet(isPresented: Binding { file != nil } set: { if !$0 { file = nil } }) {
                if let file { ShareBox(url: file).presentationDetents([.medium, .large]) }
            }
        }
    }

    private var uses: [BriefPaper.Use] {
        let from = Ymd.add(today, 1 - days)
        return remedies.compactMap { r in
            let n = Set(r.doses.map(\.key).filter { $0 >= from && $0 <= today }).count
            return n == 0 && r.resting ? nil : .init(name: r.name, note: "\(r.form.title)・1日\(r.perDay)回", days: n)
        }
    }

    private var visitCard: some View {
        Sheetlet(title: "次の受診") {
            if let v = coming {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(v.date.formatted(.dateTime.month().day().weekday().hour().minute().locale(Locale(identifier: "ja_JP")))).font(.title3.bold())
                        if !v.place.isEmpty { Text(v.place).foregroundStyle(.secondary) }
                    }
                    Spacer()
                    Button("編集") { editing = v }
                }
            } else {
                Button { adding = true } label: { Label("受診の予定を入れる", systemImage: "calendar.badge.plus") }
                    .accessibilityIdentifier("visit-add")
                Text("前の日の夜にお知らせします。聞きたいことも書いておけます。").font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    /// 幅を A4 に合わせた1枚の PDF。
    @MainActor static func pdf(_ paper: BriefPaper) -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("くしゅん帳-受診メモ.pdf")
        let r = ImageRenderer(content: paper.frame(width: 420).environment(\.colorScheme, .light))
        var ok = false
        r.render { size, draw in
            let a4 = CGSize(width: 595, height: 842)
            var box = CGRect(origin: .zero, size: a4)
            guard let c = CGContext(url as CFURL, mediaBox: &box, nil) else { return }
            let k = min((a4.width - 48) / size.width, (a4.height - 48) / size.height)
            c.beginPDFPage(nil)
            c.translateBy(x: (a4.width - size.width * k) / 2, y: a4.height - 24 - size.height * k)
            c.scaleBy(x: k, y: k)
            draw(c)
            c.endPDFPage()
            c.closePDF()
            ok = true
        }
        return ok ? url : nil
    }
}

/// 医師に見せる紙。画面と PDF の両方で使う。
struct BriefPaper: View {
    struct Use: Identifiable {
        var id = UUID()
        var name: String
        var note: String
        var days: Int
    }

    var brief: Brief
    var uses: [Use]
    var ask: String

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("鼻と目の症状のまとめ").font(.headline)
                Spacer()
                Text("\(Ymd.short(brief.from))〜\(Ymd.short(brief.to))").font(.subheadline)
            }
            Text("記録した日 \(brief.filled)日 ・ つらい日（段階3以上）\(brief.hardDays.count)日").font(.caption)
            if brief.filled == 0 {
                Text("「きょう」で症状を記録すると、ここにまとまります。").font(.footnote).foregroundStyle(.secondary).padding(.vertical, 20)
            } else {
                ForEach(brief.rows) { row in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(row.title).font(.footnote.bold())
                            Spacer()
                            Text("最も強い日：\(row.worst)").font(.caption2)
                        }
                        HStack(spacing: 3) {
                            ForEach(0..<5) { i in
                                VStack(spacing: 2) {
                                    Text("\(row.days[i])日").font(.caption.weight(row.days[i] > 0 ? .bold : .regular))
                                        .frame(maxWidth: .infinity).padding(.vertical, 5)
                                        .background(row.days[i] > 0 ? Hue.step(i) : Hue.faint, in: RoundedRectangle(cornerRadius: 6))
                                    Text(row.labels[i]).font(.system(size: 8)).lineLimit(1).minimumScaleFactor(0.7)
                                }
                            }
                        }
                    }
                }
            }
            if !uses.isEmpty {
                Divider()
                Text("使った薬").font(.footnote.bold())
                ForEach(uses) { u in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(u.name).font(.footnote)
                            Text(u.note).font(.caption2).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("\(u.days)日使用").font(.footnote.bold())
                    }
                }
            }
            if !brief.memos.isEmpty {
                Divider()
                Text("メモ").font(.footnote.bold())
                ForEach(brief.memos.suffix(6), id: \.0) { k, t in Text("\(Ymd.short(k))  \(t)").font(.caption) }
            }
            if !ask.isEmpty {
                Divider()
                Text("聞きたいこと").font(.footnote.bold())
                Text(ask).font(.caption)
            }
            Text("本人の記録をまとめたもので、診断ではありません。回数と鼻づまりの区切りは鼻アレルギー診療ガイドラインの「症状の程度」を参考にしています。")
                .font(.system(size: 9)).foregroundStyle(.secondary)
        }
        .foregroundStyle(.black)
        .padding(18)
        .background(.white)
    }
}

struct ShareBox: UIViewControllerRepresentable {
    var url: URL
    func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: [url], applicationActivities: nil) }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

struct VisitSheet: View {
    var visit: Visit?
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var date = Ymd.cal.date(bySettingHour: 10, minute: 0, second: 0, of: Date().addingTimeInterval(7 * 86400)) ?? Date()
    @State private var place = ""
    @State private var ask = ""

    var body: some View {
        NavigationStack {
            SwiftUI.Form {
                DatePicker("日時", selection: $date)
                TextField("病院の名前（なくてもOK）", text: $place).accessibilityIdentifier("visit-place")
                Section("聞きたいこと") { TextField("眠くなりにくい薬はある？ など", text: $ask, axis: .vertical).lineLimit(3...8) }
                if let visit {
                    Button("この予定を消す", role: .destructive) {
                        context.delete(visit)
                        try? context.save()
                        dismiss()
                    }
                }
            }
            .navigationTitle("受診の予定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("やめる") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("保存", action: save) }
            }
            .onAppear {
                guard let visit else { return }
                date = visit.date
                place = visit.place
                ask = visit.ask
            }
        }
    }

    private func save() {
        if let visit {
            visit.date = date
            visit.place = place
            visit.ask = ask
        } else {
            context.insert(Visit(date: date, place: place, ask: ask))
        }
        try? context.save()
        // 前日の通知のために、ここで許可をたずねる。
        Task { _ = await Bells.ask() }
        dismiss()
    }
}
