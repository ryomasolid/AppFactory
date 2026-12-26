import SwiftUI

/// おへや。温度と湿度を入れると、チンチラにとっての暑さが針で出る。
struct RoomPage: View {
    var chin: Chin
    var go: (Int) -> Void
    @Environment(Keeper.self) private var keeper
    @State private var celsius = 20.0
    @State private var humidity = 45.0
    @State private var ready = false
    @State private var saved = false

    private var heat: Heat { .of(celsius, humidity) }
    private var todays: [Air] { keeper.book.airs.filter { Calendar.current.isDateInToday($0.at) }.sorted { $0.at < $1.at } }

    var body: some View {
        let moments = keeper.book.moments.filter { $0.chin == chin.id }
        ScrollView {
            VStack(spacing: 14) {
                Slab {
                    HeatDial(celsius: celsius, humidity: humidity).frame(height: 168)
                    VStack(spacing: 6) {
                        Text(heat.title).font(.title.weight(.black)).foregroundStyle(Dust.color(heat)).accessibilityIdentifier("heat-title")
                        Text(heat.advice).font(.subheadline).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity)
                    knob("気温", $celsius, 0...40, 0.5, String(format: "%.1f℃", celsius), "celsius")
                    knob("湿度", $humidity, 10...95, 1, "\(Int(humidity))%", "humidity")
                    Button(saved ? "入れました" : "いまの空気を記録する") {
                        keeper.change { $0.airs.append(Air(at: Date(), celsius: celsius, humidity: humidity)) }
                        saved = true
                        Task { try? await Task.sleep(for: .seconds(2)); saved = false }
                    }
                    .buttonStyle(SlateButton(fill: Dust.color(heat))).disabled(saved).accessibilityIdentifier("air-save")
                }
                if !todays.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(todays) { a in
                                VStack(spacing: 2) { Text(ja(a.at, "H:mm")).font(.caption); Text(String(format: "%.1f℃", a.celsius)).font(.headline); Text("\(Int(a.humidity.rounded()))%").font(.caption) }
                                    .padding(.horizontal, 14).padding(.vertical, 8)
                                    .background(Dust.color(.of(a.celsius, a.humidity)).opacity(0.22), in: RoundedRectangle(cornerRadius: 16))
                                    .contextMenu { Button("消す", systemImage: "trash", role: .destructive) { keeper.change { $0.airs.removeAll { $0.id == a.id } } } }
                            }
                        }
                    }
                }
                ForEach(Reading.alerts(moments, now: Date())) { a in
                    Slab {
                        Label(a.title, systemImage: a.isUrgent ? "cross.case.fill" : "eye.fill").font(.headline).foregroundStyle(a.isUrgent ? Dust.fire : Dust.amber)
                        Text(a.body).font(.subheadline)
                    }
                }
                bathLine
                if let m = moments.max(by: { $0.at < $1.at }) {
                    Button { go(2) } label: {
                        Slab { Text("さいきんの\(chin.name)").font(.headline); MomentCard(moment: m, chin: chin) }
                    }
                    .buttonStyle(.plain)
                }
                Text("メーターは気温（華氏）と湿度を足した数です。150をこえると危険、というのが獣医学書の目安です。24℃以上・27℃以上のときは、湿度が低くても黄色・赤まで針を上げます。").font(.caption).foregroundStyle(Dust.stone)
            }
            .padding(.horizontal, 16).padding(.bottom, 12)
        }
        .onAppear {
            guard !ready else { return }
            ready = true
            if let a = keeper.book.airs.max(by: { $0.at < $1.at }) { celsius = (a.celsius * 2).rounded() / 2; humidity = a.humidity.rounded() }
        }
    }

    private var bathLine: some View {
        let baths = keeper.book.baths.filter { $0.chin == chin.id }
        let count = Reading.recentBaths(baths, now: Date())
        return Button { go(1) } label: {
            Slab {
                HStack {
                    Image(systemName: "hourglass").font(.title2).foregroundStyle(Dust.sand)
                    VStack(alignment: .leading) {
                        Text("7日間の砂浴び \(count)回").font(.headline)
                        Text(Reading.bathWord(count: count, last: baths.map(\.at).max(), now: Date())).font(.subheadline).foregroundStyle(Dust.stone)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func knob(_ title: String, _ value: Binding<Double>, _ range: ClosedRange<Double>, _ step: Double, _ text: String, _ id: String) -> some View {
        HStack(spacing: 10) {
            Text(title).font(.subheadline.bold()).frame(width: 38)
            Button { value.wrappedValue = max(range.lowerBound, value.wrappedValue - step) } label: { Image(systemName: "minus.circle.fill").font(.title2).frame(width: 44, height: 44) }.accessibilityLabel("\(title)を下げる")
            Slider(value: Binding(get: { value.wrappedValue }, set: { value.wrappedValue = ($0 / step).rounded() * step }), in: range).accessibilityLabel(title).accessibilityIdentifier(id)
            Button { value.wrappedValue = min(range.upperBound, value.wrappedValue + step) } label: { Image(systemName: "plus.circle.fill").font(.title2).frame(width: 44, height: 44) }.accessibilityLabel("\(title)を上げる")
            Text(text).font(.headline.monospacedDigit()).frame(width: 62, alignment: .trailing)
        }
    }
}
