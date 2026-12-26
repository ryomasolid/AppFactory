import SwiftUI

/// ホーム。水そうのいま。
struct TankView: View {
    var tank: Tank
    @EnvironmentObject private var shelf: Shelf
    @State private var writing: Entry.Kind?
    @State private var settings = false
    @State private var making = false
    @State private var berried = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                ZStack(alignment: .bottomLeading) {
                    Aquarium(breed: tank.breed, count: max(1, tank.population ?? 5), berried: tank.carrying.count).frame(height: 400)
                    LinearGradient(colors: [.clear, Glass.deep.opacity(0.85)], startPoint: .center, endPoint: .bottom).allowsHitTesting(false)
                    HStack(alignment: .bottom) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tank.population.map { "およそ \($0)匹" } ?? "まだ数えていません").font(.title.bold()).accessibilityIdentifier("population")
                            Text("\(tank.breed.title)・立ち上げて \(tank.made.gap(to: Date()) + 1)日目").font(.subheadline).foregroundStyle(Glass.foam)
                        }
                        Spacer()
                        if !tank.carrying.isEmpty { Label("\(tank.carrying.count)", systemImage: "circle.hexagongrid.fill").font(.headline).padding(.horizontal, 12).padding(.vertical, 8).background(Glass.coral, in: Capsule()).foregroundStyle(Glass.deep).accessibilityLabel("抱卵中 \(tank.carrying.count)匹") }
                    }
                    .padding(18)
                    header.frame(maxHeight: .infinity, alignment: .top).padding(.top, 58).padding(.horizontal, 16)
                }
                .frame(height: 400)
                VStack(spacing: 12) {
                    Button { writing = .measure } label: { Label("水をはかる", systemImage: "eyedropper.halffull") }.buttonStyle(CoralButton()).accessibilityIdentifier("measure")
                    HStack(spacing: 8) {
                        quick("抱卵", "circle.hexagongrid.fill") { berried = true }.accessibilityIdentifier("quick-brood")
                        ForEach([Entry.Kind.change, .census, .loss, .note]) { k in quick(k == .loss ? "☆" : k == .census ? "数える" : k.title, k.icon) { writing = k }.accessibilityIdentifier("quick-\(k.rawValue)") }
                    }
                    ForEach(Patrol.check(tank)) { AlarmPane(alarm: $0) }
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) { ForEach(Gauge.allCases) { GaugeTile(tank: tank, gauge: $0) } }
                    if let b = tank.carrying.first { let f = Forecast(b, in: tank)
                        Pane(title: "つぎのふ化") {
                            HStack { ShrimpArt(breed: tank.breed, eggs: true, eyed: b.eyes != nil).frame(width: 96); VStack(alignment: .leading, spacing: 3) { Text(b.name).font(.headline); Text(f.left() > 0 ? "あと \(f.left())日くらい" : "そろそろです").font(.title2.bold()).foregroundStyle(Glass.coral); Text("\(f.from.ja("M/d"))〜\(f.to.ja("M/d"))").font(.subheadline).foregroundStyle(Glass.foam) } }
                        }
                    }
                    if let c = tank.timeline.first(where: { $0.kind == .change }) { Pane(title: nil) { HStack { Label("さいごの水換え", systemImage: "arrow.triangle.2.circlepath"); Spacer(); Text(c.at.gap(to: Date()) == 0 ? "きょう" : "\(c.at.gap(to: Date()))日前").bold() } } }
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Glass.deep).ignoresSafeArea(edges: .top)
        .sheet(item: $writing) { EntrySheet(tank: tank, kind: $0) }
        .sheet(isPresented: $settings) { SettingsView() }
        .sheet(isPresented: $making) { TankForm(tank: nil) }
        .sheet(isPresented: $berried) { BroodSheet(tank: tank) }
    }

    private var header: some View {
        HStack {
            Menu {
                ForEach(shelf.tanks) { t in Button { shelf.chosen = t.id } label: { if t.id == tank.id { Label(t.name, systemImage: "checkmark") } else { Text(t.name) } } }
                Divider()
                Button("水そうをふやす", systemImage: "plus") { making = true }
            } label: { HStack(spacing: 6) { Text(tank.name).font(.headline).lineLimit(1); Image(systemName: "chevron.down").font(.caption.bold()) }.foregroundStyle(.white).padding(.horizontal, 16).frame(height: 44).background(Glass.deep.opacity(0.55), in: Capsule()) }
            Spacer()
            Button { settings = true } label: { Image(systemName: "slider.horizontal.3").foregroundStyle(.white).frame(width: 44, height: 44).background(Glass.deep.opacity(0.55), in: Circle()) }.accessibilityLabel("設定").accessibilityIdentifier("settings")
        }
    }

    private func quick(_ t: String, _ icon: String, _ act: @escaping () -> Void) -> some View {
        Button(action: act) { VStack(spacing: 6) { Image(systemName: icon).font(.title3).frame(height: 24); Text(t).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8) }.foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 66).background(Glass.pane, in: RoundedRectangle(cornerRadius: 16)) }.buttonStyle(.plain)
    }
}

/// めやすの帯の上に、いまの値を置く。
struct GaugeTile: View {
    var tank: Tank
    var gauge: Gauge
    var body: some View {
        let now = tank.latest(gauge), band = tank.bands[keyPath: gauge.band], side = now.map { band.side($0.value) }
        VStack(alignment: .leading, spacing: 8) {
            HStack { Text(gauge.title).font(.subheadline.weight(.semibold)).foregroundStyle(Glass.foam); Spacer(); Text(now.map { $0.at.ja("M/d") } ?? "").font(.caption2).foregroundStyle(Glass.foam) }
            HStack(alignment: .firstTextBaseline, spacing: 3) { Text(now?.value.neat ?? "–").font(.title.bold()).monospacedDigit(); Text(gauge.unit).font(.caption); Spacer(); if let side { Text(side == 0 ? "めやす内" : side > 0 ? "高め" : "低め").font(.caption.bold()).foregroundStyle(side == 0 ? Glass.moss : Glass.amber) } }
            GeometryReader { g in
                let pad = (band.hi - band.lo) * 0.7 + 0.01, lo = band.lo - pad, span = band.hi + pad - lo, w = g.size.width
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.14))
                    Capsule().fill(Glass.moss.opacity(0.65)).frame(width: w * (band.hi - band.lo) / span).offset(x: w * (band.lo - lo) / span)
                    if let v = now?.value { Circle().fill(.white).frame(width: 13).offset(x: min(w - 13, max(0, w * (v - lo) / span - 6.5))) }
                }
            }
            .frame(height: 13)
        }
        .padding(14).background(Glass.pane, in: RoundedRectangle(cornerRadius: 18)).accessibilityElement(children: .combine)
    }
}
