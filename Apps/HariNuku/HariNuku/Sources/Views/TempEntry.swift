import SwiftData
import SwiftUI

/// きょうの画面の温度カード：いまの温度と幅のゲージ、± ボタンで合わせて記録。
struct TempEntry: View {
    let hog: Hedgehog
    let comfort: Comfort
    let saved: (String) -> Void
    @Environment(\.modelContext) private var context

    @State private var value = 25.0
    @State private var humidity = 50.0
    @State private var withHumidity = false
    @State private var loadedFor: UUID?

    private var last: TempPoint? { hog.temps.last }

    var body: some View {
        Panel(title: "ケージの温度", symbol: "thermometer.medium") {
            if let last {
                let band = comfort.band(last.c)
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(Fmt.c(last.c)).font(.system(size: 40, weight: .bold, design: .rounded)).foregroundStyle(Palette.of(band))
                    Text(band.word).font(.subheadline.weight(.semibold)).foregroundStyle(Palette.of(band))
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(last.at.formatted(.dateTime.month().day().hour().minute())).font(.caption).foregroundStyle(.secondary)
                        if let rh = last.rh { Text("湿度 \(Int(rh))%").font(.caption).foregroundStyle(.secondary) }
                    }
                }
                BandGauge(comfort: comfort, value: last.c)
            }

            Divider()

            HStack(spacing: 12) {
                nudge("minus", -0.5)
                Text(Fmt.c(value))
                    .font(.system(size: 30, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Palette.of(comfort.band(value)))
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("temp-value")
                nudge("plus", 0.5)
            }
            HStack(spacing: 8) {
                ForEach([-0.1, 0.1], id: \.self) { d in
                    Button(d < 0 ? "−0.1" : "+0.1") { value = (value + d).rounded(to: 0.1) }
                        .buttonStyle(.bordered)
                        .font(.footnote)
                        .accessibilityIdentifier(d < 0 ? "temp-down-fine" : "temp-up-fine")
                }
                Spacer()
                Toggle("湿度も", isOn: $withHumidity).toggleStyle(.button).font(.footnote)
            }
            if withHumidity {
                Stepper("湿度 \(Int(humidity))%", value: $humidity, in: 10...99, step: 1)
                    .font(.subheadline)
            }
            Button {
                context.insert(RoomReading(celsius: value, humidity: withHumidity ? humidity : nil, hog: hog))
                saved("\(Fmt.c(value)) を記録しました")
            } label: {
                Label("この温度を記録", systemImage: "checkmark")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("save-temp")
        }
        .onAppear(perform: preset)
        .onChange(of: hog.uid) { _, _ in preset() }
    }

    private func nudge(_ symbol: String, _ step: Double) -> some View {
        Button { value = (value + step).rounded(to: 0.1) } label: {
            Image(systemName: symbol)
                .font(.title2.weight(.bold))
                .frame(width: 52, height: 52)
                .background(Palette.acorn.opacity(0.15), in: Circle())
        }
        .accessibilityIdentifier(step < 0 ? "temp-down" : "temp-up")
    }

    /// 前回の数字から始める（温度計は少しずつしか変わらないので）。
    private func preset() {
        guard loadedFor != hog.uid else { return }
        loadedFor = hog.uid
        value = last?.c ?? 25
        if let rh = last?.rh {
            humidity = rh
            withHumidity = true
        } else {
            withHumidity = false
        }
    }
}

/// 15〜35℃の帯に、すごしやすい幅と今の位置を描く。
struct BandGauge: View {
    let comfort: Comfort
    let value: Double
    private let lo = 15.0, hi = 35.0

    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            let x = { (c: Double) -> CGFloat in CGFloat((min(max(c, lo), hi) - lo) / (hi - lo)) * w }
            ZStack(alignment: .leading) {
                Capsule().fill(LinearGradient(colors: [Palette.frost, Palette.leaf, Palette.ember], startPoint: .leading, endPoint: .trailing).opacity(0.25))
                Capsule().fill(Palette.leaf.opacity(0.55))
                    .frame(width: x(comfort.high) - x(comfort.low))
                    .offset(x: x(comfort.low))
                Circle().fill(Palette.ink)
                    .frame(width: 14, height: 14)
                    .overlay(Circle().stroke(Palette.panel, lineWidth: 2))
                    .offset(x: x(value) - 7)
            }
            .frame(height: 10)
            .frame(maxHeight: .infinity)
        }
        .frame(height: 16)
        .overlay(alignment: .bottom) {
            HStack {
                Text("15℃"); Spacer(); Text("\(Int(comfort.low))〜\(Int(comfort.high))℃"); Spacer(); Text("35℃")
            }
            .font(.caption2).foregroundStyle(.secondary)
            .offset(y: 16)
        }
        .padding(.bottom, 16)
        .accessibilityLabel("いまの温度 \(Fmt.c(value))、すごしやすいのは\(Int(comfort.low))から\(Int(comfort.high))度")
    }
}

extension Double {
    func rounded(to step: Double) -> Double { (self / step).rounded() * step }
}
