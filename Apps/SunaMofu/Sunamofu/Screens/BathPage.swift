import SwiftUI

/// 砂浴びタイマー。はじめた時刻だけ覚えるので、アプリを閉じても進む。
struct BathPage: View {
    var chin: Chin
    @Environment(Keeper.self) private var keeper
    @AppStorage("bath.start") private var start = 0.0
    @AppStorage("bath.chin") private var bather = ""

    private var running: Bool { start > 0 || Mihon.bathing }
    private var bathing: Chin? { keeper.book.chins.first { $0.id.uuidString == bather } }
    private var baths: [Bath] { keeper.book.baths.filter { $0.chin == chin.id }.sorted { $0.at > $1.at } }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                TimelineView(.periodic(from: .now, by: running ? 0.1 : 60)) { t in
                    let sec = Mihon.bathing ? 402 : running ? max(0, Int(t.date.timeIntervalSince1970 - start)) : 0
                    ZStack {
                        SandGlass(share: Double(sec) / Double(Bells.limit), wobble: running ? t.date.timeIntervalSinceReferenceDate : 0)
                        VStack(spacing: 0) {
                            ChinFace(fur: (running ? bathing : nil)?.fur ?? chin.fur).frame(width: 128, height: 128)
                                .rotationEffect(.degrees(running ? sin(t.date.timeIntervalSinceReferenceDate * 7) * 14 : 0))
                            Text(Reading.clock(sec)).font(.system(size: 54, weight: .black).monospacedDigit()).foregroundStyle(sec >= Bells.limit ? Dust.fire : Dust.slate).accessibilityIdentifier("bath-clock")
                            Text(sec >= Bells.limit ? "15分です。砂を片づけましょう" : running ? "\(bathing?.name ?? chin.name)がくるくる中" : "1回15分まで").font(.subheadline)
                        }
                    }
                    .frame(width: 310, height: 310)
                }
                .padding(.top, 8)
                if running {
                    Button("おしまい") { finish() }.buttonStyle(SlateButton(fill: Dust.amber)).accessibilityIdentifier("bath-stop")
                    Button("記録しないで止める") { reset() }.frame(minHeight: 44)
                } else {
                    Button("砂浴びスタート") {
                        start = Date().timeIntervalSince1970
                        bather = chin.id.uuidString
                        Bells.bathStarted(name: chin.name)
                    }
                    .buttonStyle(SlateButton()).accessibilityIdentifier("bath-start")
                }
                Slab {
                    let n = Reading.recentBaths(baths, now: Date())
                    Text("7日間で \(n)回").font(.title2.weight(.black)).accessibilityIdentifier("bath-count")
                    HStack(spacing: 10) {
                        ForEach(0..<3, id: \.self) { i in Image(systemName: i < n ? "circle.fill" : "circle").foregroundStyle(Dust.sand).font(.title2) }
                        Text("週2〜3回が目安").font(.subheadline)
                    }
                    Text(Reading.bathWord(count: n, last: baths.first?.at, now: Date())).font(.subheadline).foregroundStyle(Dust.stone)
                }
                if !baths.isEmpty {
                    Slab {
                        Text("これまで").font(.headline)
                        ForEach(baths.prefix(12)) { b in
                            HStack {
                                Text(ja(b.at, "M/d（E） H:mm"))
                                Spacer()
                                Text(Reading.clock(b.seconds)).monospacedDigit().bold()
                                Button { keeper.change { $0.baths.removeAll { $0.id == b.id } } } label: { Image(systemName: "xmark").font(.caption).frame(width: 40, height: 36) }.accessibilityLabel("消す")
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 12)
        }
    }

    private func finish() {
        // 止め忘れは1時間で打ち切る。
        let sec = min(3600, max(1, Int(Date().timeIntervalSince1970 - start)))
        if let who = bathing { keeper.change { $0.baths.append(Bath(chin: who.id, at: Date(timeIntervalSince1970: start), seconds: sec)) } }
        reset()
    }

    private func reset() {
        start = 0
        Bells.bathStopped()
    }
}

/// まるい砂つぼ。時間がたつほど砂がへる。
private struct SandGlass: View {
    var share: Double
    var wobble: Double

    var body: some View {
        Canvas { g, size in
            let all = CGRect(origin: .zero, size: size)
            g.clip(to: Path(ellipseIn: all))
            g.fill(Path(all), with: .color(.white))
            let top = size.height * (0.52 + 0.43 * min(1, share))
            var p = Path()
            p.move(to: CGPoint(x: 0, y: size.height))
            for x in stride(from: 0, through: size.width, by: 6) { p.addLine(to: CGPoint(x: x, y: top + sin(x / 34 + wobble * 3) * (wobble == 0 ? 5 : 8))) }
            p.addLine(to: CGPoint(x: size.width, y: size.height))
            g.fill(p, with: .color(Dust.sand))
            guard wobble != 0 else { return }
            for n in 0..<34 {
                let a = Double(n) * 2.4, life = (wobble * 0.7 + Double(n) * 0.137).truncatingRemainder(dividingBy: 1)
                let at = CGPoint(x: size.width / 2 + cos(a) * size.width * 0.46 * life, y: top - sin(life * .pi) * size.height * (0.12 + 0.3 * Double(n % 5) / 5))
                g.fill(Path(ellipseIn: CGRect(x: at.x, y: at.y, width: 5, height: 5)), with: .color(Dust.sand.opacity(1 - life * 0.7)))
            }
        }
        .overlay { Circle().stroke(Dust.slate.opacity(0.15), lineWidth: 5) }
    }
}
