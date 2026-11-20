import SwiftUI
import UIKit

/// 切りぬく形。
enum CropShape: String, CaseIterable, Identifiable {
    case original, square, landscape, portrait
    var id: String { rawValue }

    var label: String {
        switch self {
        case .original: "もとのまま"
        case .square: "正方形"
        case .landscape: "よこ 4:3"
        case .portrait: "たて 3:4"
        }
    }

    /// 幅 ÷ 高さ。
    func ratio(for image: CGSize) -> CGFloat {
        switch self {
        case .original: image.width / max(image.height, 1)
        case .square: 1
        case .landscape: 4.0 / 3.0
        case .portrait: 3.0 / 4.0
        }
    }
}

/// 写真を指で動かす・広げるして、枠の中だけを切りぬく。
struct PhotoCropper: View {
    let onDone: (UIImage) -> Void
    let onCancel: () -> Void
    /// 丸く見せる写真（うちの子の顔）なら、丸の目安を重ねる。
    private let round: Bool
    private let image: UIImage

    @State private var shape: CropShape
    @State private var zoom: CGFloat = 1
    @State private var zoomBase: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var offsetBase: CGSize = .zero

    init(image: UIImage, shape: CropShape = .original, round: Bool = false, onDone: @escaping (UIImage) -> Void, onCancel: @escaping () -> Void) {
        self.image = image.upright()
        self.round = round
        self.onDone = onDone
        self.onCancel = onCancel
        _shape = State(initialValue: shape)
    }

    private static let maxZoom: CGFloat = 6

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                let frame = frameSize(in: geo.size)
                let fill = fillScale(frame)
                ZStack {
                    Color.black
                    Image(uiImage: image)
                        .resizable()
                        .frame(width: image.size.width * fill * zoom, height: image.size.height * fill * zoom)
                        .offset(offset)
                    Mask(frame: frame, round: round)
                        .allowsHitTesting(false)
                }
                .frame(width: geo.size.width, height: geo.size.height)
                .contentShape(Rectangle())
                .gesture(
                    SimultaneousGesture(
                        MagnifyGesture()
                            .onChanged { value in
                                zoom = min(Self.maxZoom, max(1, zoomBase * value.magnification))
                                offset = clamp(offset, frame: frame, fill: fill)
                            }
                            .onEnded { _ in
                                zoomBase = zoom
                                offset = clamp(offset, frame: frame, fill: fill)
                                offsetBase = offset
                            },
                        DragGesture()
                            .onChanged { value in
                                let moved = CGSize(width: offsetBase.width + value.translation.width, height: offsetBase.height + value.translation.height)
                                offset = clamp(moved, frame: frame, fill: fill)
                            }
                            .onEnded { _ in offsetBase = offset }
                    )
                )
                .onTapGesture(count: 2) {
                    withAnimation(.snappy) { reset() }
                }
                .onChange(of: shape) { _, _ in withAnimation(.snappy) { reset() } }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("やめる", action: onCancel)
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("使う") { onDone(crop(frame: frame, fill: fill)) }
                            .fontWeight(.semibold)
                            .accessibilityIdentifier("crop-done")
                    }
                }
            }
            .ignoresSafeArea(edges: .horizontal)
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 10) {
                    Text("指で動かす・ひろげるで、のせたいところを枠に入れてください")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.75))
                        .multilineTextAlignment(.center)
                    if !round {
                        Picker("形", selection: $shape) {
                            ForEach(CropShape.allCases) { Text($0.label).tag($0) }
                        }
                        .pickerStyle(.segmented)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(.black)
            }
            .background(.black)
            .navigationTitle("写真を切りぬく")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.black, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
        // preferredColorScheme だと下の画面まで暗くなるので、この画面の中だけ暗くする。
        .environment(\.colorScheme, .dark)
    }

    private func reset() {
        zoom = 1
        zoomBase = 1
        offset = .zero
        offsetBase = .zero
    }

    /// 枠の大きさ（画面に収まる最大、まわりに少し余白）。
    private func frameSize(in area: CGSize) -> CGSize {
        let ratio = round ? 1 : shape.ratio(for: image.size)
        let room = CGSize(width: max(area.width - 32, 1), height: max(area.height - 32, 1))
        if room.width / room.height > ratio {
            return CGSize(width: room.height * ratio, height: room.height)
        }
        return CGSize(width: room.width, height: room.width / ratio)
    }

    /// 写真が枠をちょうど埋める倍率（1px あたりの pt）。
    private func fillScale(_ frame: CGSize) -> CGFloat {
        max(frame.width / max(image.size.width, 1), frame.height / max(image.size.height, 1))
    }

    /// 枠の外にすき間が出ないように動きを止める。
    private func clamp(_ proposed: CGSize, frame: CGSize, fill: CGFloat) -> CGSize {
        let shown = CGSize(width: image.size.width * fill * zoom, height: image.size.height * fill * zoom)
        let limitX = max(0, (shown.width - frame.width) / 2)
        let limitY = max(0, (shown.height - frame.height) / 2)
        return CGSize(width: min(limitX, max(-limitX, proposed.width)), height: min(limitY, max(-limitY, proposed.height)))
    }

    private func crop(frame: CGSize, fill: CGFloat) -> UIImage {
        let scale = fill * zoom
        let shown = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        var rect = CGRect(
            x: (shown.width / 2 - frame.width / 2 - offset.width) / scale,
            y: (shown.height / 2 - frame.height / 2 - offset.height) / scale,
            width: frame.width / scale,
            height: frame.height / scale
        )
        rect = rect.integral.intersection(CGRect(origin: .zero, size: image.size))
        guard let cg = image.cgImage, !rect.isEmpty, let cut = cg.cropping(to: rect) else { return image }
        return UIImage(cgImage: cut, scale: 1, orientation: .up)
    }
}

/// 枠の外を暗くして、枠線（丸なら丸の目安も）をかく。
private struct Mask: View {
    let frame: CGSize
    let round: Bool

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.black.opacity(0.55))
                .reverseMask {
                    if round {
                        Circle().frame(width: frame.width, height: frame.height)
                    } else {
                        Rectangle().frame(width: frame.width, height: frame.height)
                    }
                }
            Rectangle()
                .stroke(.white.opacity(round ? 0.35 : 0.9), lineWidth: 1)
                .frame(width: frame.width, height: frame.height)
            if round {
                Circle()
                    .stroke(.white.opacity(0.9), lineWidth: 1.5)
                    .frame(width: frame.width, height: frame.height)
            }
        }
    }
}

private extension View {
    func reverseMask<M: View>(@ViewBuilder _ mask: () -> M) -> some View {
        self.mask {
            Rectangle()
                .overlay { mask().blendMode(.destinationOut) }
                .compositingGroup()
        }
    }
}

extension UIImage {
    /// 向き情報を絵そのものに焼きこみ、1px = 1pt にする（切りぬき位置をずらさないため）。
    func upright() -> UIImage {
        if imageOrientation == .up, scale == 1, cgImage != nil { return self }
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let pixels = CGSize(width: size.width * scale, height: size.height * scale)
        return UIGraphicsImageRenderer(size: pixels, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: pixels))
        }
    }
}
