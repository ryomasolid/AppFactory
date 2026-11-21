import SwiftUI
import UIKit

/// トリミング枠の比率。
enum TrimShape: String, CaseIterable, Identifiable {
    case asIs, square, landscape, cinema
    var id: String { rawValue }

    var title: String {
        switch self {
        case .asIs: "そのまま"
        case .square: "1:1"
        case .landscape: "4:3"
        case .cinema: "16:9"
        }
    }

    /// 枠の よこ ÷ たて。
    func aspect(_ picture: CGSize) -> CGFloat {
        switch self {
        case .asIs: picture.width / max(picture.height, 1)
        case .square: 1
        case .landscape: 4.0 / 3.0
        case .cinema: 16.0 / 9.0
        }
    }
}

/// ケージの中の写真から、見せたいところだけを残すトリミング画面。
struct PhotoTrimmer: View {
    private let picture: UIImage
    private let circle: Bool
    private let finish: (UIImage) -> Void
    private let back: () -> Void

    @State private var shape: TrimShape
    @State private var scale: CGFloat = 1
    @State private var scaleAtStart: CGFloat = 1
    @State private var shift: CGSize = .zero
    @State private var shiftAtStart: CGSize = .zero

    init(_ picture: UIImage, shape: TrimShape = .asIs, circle: Bool = false, finish: @escaping (UIImage) -> Void, back: @escaping () -> Void) {
        self.picture = picture.geckoUpright()
        self.circle = circle
        self.finish = finish
        self.back = back
        _shape = State(initialValue: shape)
    }

    var body: some View {
        NavigationStack {
            GeometryReader { space in
                let box = boxSize(space.size)
                let fit = baseScale(box)
                ZStack {
                    Color.black
                    Image(uiImage: picture)
                        .resizable()
                        .frame(width: picture.size.width * fit * scale, height: picture.size.height * fit * scale)
                        .offset(shift)
                    Veil(box: box, circle: circle, line: .white.opacity(0.9))
                        .allowsHitTesting(false)
                }
                .frame(width: space.size.width, height: space.size.height)
                .contentShape(Rectangle())
                .gesture(
                    SimultaneousGesture(
                        MagnifyGesture()
                            .onChanged { g in
                                scale = min(8, max(1, scaleAtStart * g.magnification))
                                shift = keepInside(shift, box: box, fit: fit)
                            }
                            .onEnded { _ in
                                scaleAtStart = scale
                                shift = keepInside(shift, box: box, fit: fit)
                                shiftAtStart = shift
                            },
                        DragGesture()
                            .onChanged { g in
                                shift = keepInside(CGSize(width: shiftAtStart.width + g.translation.width, height: shiftAtStart.height + g.translation.height), box: box, fit: fit)
                            }
                            .onEnded { _ in shiftAtStart = shift }
                    )
                )
                .onTapGesture(count: 2) { withAnimation(.snappy) { startOver() } }
                .onChange(of: shape) { _, _ in withAnimation(.snappy) { startOver() } }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("キャンセル", action: back) }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("完了") { finish(cut(box: box, fit: fit)) }
                            .fontWeight(.semibold)
                            .accessibilityIdentifier("trim-done")
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 10) {
                    Text("ドラッグで位置、ピンチで大きさ。枠の中が保存されます")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.75))
                        .multilineTextAlignment(.center)
                    if !circle {
                        Picker("枠", selection: $shape) {
                            ForEach(TrimShape.allCases) { Text($0.title).tag($0) }
                        }
                        .pickerStyle(.segmented)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(.black)
            }
            .background(.black)
            .navigationTitle("写真をトリミング")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.black, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
        // この画面の中だけ暗くする（preferredColorScheme だと下の画面まで暗くなる）。
        .environment(\.colorScheme, .dark)
    }

    private func startOver() {
        scale = 1
        scaleAtStart = 1
        shift = .zero
        shiftAtStart = .zero
    }

    private func boxSize(_ area: CGSize) -> CGSize {
        let ratio = circle ? 1 : shape.aspect(picture.size)
        let w = max(area.width - 32, 1), h = max(area.height - 32, 1)
        return w / h > ratio ? CGSize(width: h * ratio, height: h) : CGSize(width: w, height: w / ratio)
    }

    /// 写真が枠をちょうど埋める倍率。
    private func baseScale(_ box: CGSize) -> CGFloat {
        max(box.width / max(picture.size.width, 1), box.height / max(picture.size.height, 1))
    }

    /// 枠のなかに すき間が出ないところまでしか動かさない。
    private func keepInside(_ want: CGSize, box: CGSize, fit: CGFloat) -> CGSize {
        let roomX = max(0, (picture.size.width * fit * scale - box.width) / 2)
        let roomY = max(0, (picture.size.height * fit * scale - box.height) / 2)
        return CGSize(width: min(roomX, max(-roomX, want.width)), height: min(roomY, max(-roomY, want.height)))
    }

    private func cut(box: CGSize, fit: CGFloat) -> UIImage {
        let k = fit * scale
        let area = CGRect(
            x: (picture.size.width * k / 2 - box.width / 2 - shift.width) / k,
            y: (picture.size.height * k / 2 - box.height / 2 - shift.height) / k,
            width: box.width / k,
            height: box.height / k
        ).integral.intersection(CGRect(origin: .zero, size: picture.size))
        guard !area.isEmpty, let source = picture.cgImage, let piece = source.cropping(to: area) else { return picture }
        return UIImage(cgImage: piece, scale: 1, orientation: .up)
    }
}

/// 枠の外を暗くして、枠線をひく。
private struct Veil: View {
    let box: CGSize
    let circle: Bool
    let line: Color

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.black.opacity(0.55))
                .mask {
                    Rectangle()
                        .overlay {
                            Group {
                                if circle { Circle() } else { Rectangle() }
                            }
                            .frame(width: box.width, height: box.height)
                            .blendMode(.destinationOut)
                        }
                        .compositingGroup()
                }
            Group {
                if circle {
                    Circle().stroke(line, lineWidth: 1.5)
                } else {
                    Rectangle().stroke(line, lineWidth: 1)
                }
            }
            .frame(width: box.width, height: box.height)
        }
    }
}

extension UIImage {
    /// 向きを絵に焼きこみ、1px = 1pt にそろえる（切る位置がずれないように）。
    func geckoUpright() -> UIImage {
        if imageOrientation == .up, scale == 1, cgImage != nil { return self }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let px = CGSize(width: size.width * scale, height: size.height * scale)
        return UIGraphicsImageRenderer(size: px, format: format).image { _ in draw(in: CGRect(origin: .zero, size: px)) }
    }
}

/// 切りぬき画面に わたす写真1枚。
struct TrimTask: Identifiable {
    let id = UUID()
    let image: UIImage
}
