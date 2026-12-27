import SwiftUI

struct HomeView: View {
    var c: Colony
    var now: Date
    @EnvironmentObject private var shelf: Shelf
    @State private var writing = false
    @State private var winter = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                VStack(spacing: 0) {
                    NestView(count: c.count ?? Count(), asleep: c.asleep != nil, species: c.species).frame(height: 330)
                    HStack(spacing: 0) { num("働きアリ", c.count?.workers); num("卵", c.count?.eggs); num("幼虫", c.count?.larvae); num("まゆ", c.count?.pupae) }.padding(.vertical, 12).background(Soil.mid)
                }.clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                Button("観察を書く", systemImage: "magnifyingglass") { writing = true }.buttonStyle(AmberButton()).accessibilityIdentifier("observe")
                ForEach(Foreman.notices(c, now: now)) { n in
                    VStack(alignment: .leading, spacing: 5) { Label(n.title, systemImage: n.hot ? "exclamationmark.triangle.fill" : "snowflake").font(.headline).foregroundStyle(n.hot ? Soil.red : Soil.ice); Text(n.body).font(.subheadline) }
                        .padding(16).frame(maxWidth: .infinity, alignment: .leading).overlay(RoundedRectangle(cornerRadius: 22).stroke(n.hot ? Soil.red : Soil.ice, lineWidth: 2)).accessibilityElement(children: .combine)
                }
                if let r = Foreman.firstWorker(c) {
                    Chamber("はじめの働きアリ") {
                        let l = Foreman.days(now, r.lowerBound), u = Foreman.days(now, r.upperBound)
                        Text(l > 0 ? "あと \(l)〜\(u)日くらい" : u >= 0 ? "そろそろ 出るころ" : "見こみより おそいようです").font(.title2.weight(.black))
                        Text(u >= 0 ? "\(Words.day(r.lowerBound)) 〜 \(Words.day(r.upperBound))。のぞきすぎず、暗く しずかに。" : "気温が低いと のびます。卵や まゆが へっていないかだけ、そっと 確かめて。").font(.subheadline).foregroundStyle(Soil.quiet)
                    }
                }
                Chamber("世話", side: c.asleep != nil ? "冬眠中は 水だけ" : Foreman.Stage(workers: c.count?.workers ?? 0).title) {
                    ForEach(Foreman.dues(c, now: now)) { d in
                        HStack(spacing: 12) {
                            Image(systemName: d.care.icon).frame(width: 26).foregroundStyle(Soil.amber)
                            VStack(alignment: .leading, spacing: 1) { Text(d.care.name).font(.headline); Text(Words.left(d.left)).font(.footnote.weight(.bold)).foregroundStyle(d.left <= 0 ? Soil.red : Soil.quiet) }
                            Spacer()
                            Button("やった") { shelf.edit(c.id) { $0.write(Log(at: .now, cares: [d.care])) } }.font(.subheadline.weight(.heavy)).padding(.horizontal, 18).frame(minHeight: 44).foregroundStyle(d.left <= 0 ? Soil.deep : Soil.cream).background(d.left <= 0 ? Soil.amber : Soil.light, in: Capsule()).buttonStyle(.plain).accessibilityLabel("\(d.care.name)を やった").accessibilityIdentifier("did-\(d.care.rawValue)")
                        }
                    }
                    if (c.count?.workers ?? 0) == 0 && c.asleep == nil { Text("女王だけの間は、エサは いりません。体の たくわえで 子を そだてます（クロヤマアリなども 同じ）。").font(.footnote).foregroundStyle(Soil.quiet) }
                }
                Chamber("冬ごし") {
                    if let w = c.asleep { Text("冬眠 \(Foreman.days(w.start, now) + 1)日目").font(.title2.weight(.black)).foregroundStyle(Soil.ice); Text("5〜10℃の 暗い所で 3〜5か月。めやすは \(Words.day(Foreman.plus(90, w.start)))〜\(Words.day(Foreman.plus(150, w.start)))に おこします。").font(.subheadline) } else { Text("日本のアリは 冬に 休みます。冬眠を つけると、世話は 水だけに かわります。").font(.subheadline) }
                    Button(c.asleep == nil ? "冬眠を はじめる" : "目ざめを つける") { winter = true }.font(.headline).frame(maxWidth: .infinity, minHeight: 46).background(Soil.light, in: Capsule()).buttonStyle(.plain).accessibilityIdentifier("winter")
                }
                if let b = shelf.broken { Text(b).font(.footnote).foregroundStyle(Soil.red) }
            }.padding(.horizontal, 16).padding(.bottom, 24)
        }
        .sheet(isPresented: $writing) { LogForm(c: c, old: nil) }
        .confirmationDialog(c.asleep == nil ? "きょうから 冬眠にしますか？" : "きょう 目ざめたことに しますか？", isPresented: $winter, titleVisibility: .visible) {
            Button(c.asleep == nil ? "冬眠にする" : "目ざめた") { shelf.edit(c.id) { x in if x.asleep != nil { x.sleeps[x.sleeps.count - 1].end = .now } else { x.sleeps.append(Winter(start: .now)) } } }
        }
    }

    private func num(_ t: String, _ n: Int?) -> some View { VStack(spacing: 1) { Text(n.map(String.init) ?? "—").font(.title2.weight(.black)).contentTransition(.numericText()); Text(t).font(.caption2.weight(.bold)).foregroundStyle(Soil.quiet) }.frame(maxWidth: .infinity).accessibilityElement(children: .combine) }
}
