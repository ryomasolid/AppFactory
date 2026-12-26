import SwiftUI

/// 夕方の砂漠の色。
enum Desert {
    static let sand = Color(hex: 0xFFF1DC), dune = Color(hex: 0xF3C892), clay = Color(hex: 0xC4502B), sun = Color(hex: 0xFFB636)
    static let leaf = Color(hex: 0x5E8F3D), bug = Color(hex: 0x8C5A3C), ink = Color(hex: 0x3A2620), faint = Color(hex: 0x7B6156), alarm = Color(hex: 0xB3231B), sky = Color(hex: 0x3F7E8C)
}

extension Color {
    init(hex: UInt) { self.init(red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255) }
}

extension Heat {
    var color: Color {
        switch self {
        case .cold: Desert.sky
        case .mild: Color(hex: 0x4F8A7E)
        case .good: Desert.leaf
        case .hot: Color(hex: 0xB86A00)
        case .danger: Desert.alarm
        }
    }
}

struct ClayButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.title3.weight(.heavy)).foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 58)
            .background(Desert.clay, in: Capsule()).scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}

/// 角の大きな砂色の面。見出しは左上の小さな札。
struct Slab<Inside: View>: View {
    var tag: String
    @ViewBuilder var inside: Inside
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(tag).font(.subheadline.weight(.heavy)).foregroundStyle(.white).padding(.horizontal, 12).padding(.vertical, 5).background(Desert.ink.opacity(0.82), in: Capsule())
            inside
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(18).background(.white, in: RoundedRectangle(cornerRadius: 28))
    }
}

/// えらぶと色がつく丸い札。
struct Pill: View {
    var text: String
    var on: Bool
    var color: Color = Desert.clay
    var tap: () -> Void
    var body: some View {
        Button(action: tap) {
            Text(text).font(.subheadline.weight(.bold)).lineLimit(1).minimumScaleFactor(0.7).foregroundStyle(on ? .white : Desert.ink)
                .padding(.horizontal, 14).frame(minHeight: 44).background(on ? color : Desert.sand, in: Capsule())
        }
        .buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// 折りかえす横ならび。
struct Wrap: Layout {
    var gap: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { place(proposal.width ?? 320, subviews).size }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (v, p) in zip(subviews, place(b.width, subviews).spots) { v.place(at: CGPoint(x: b.minX + p.x, y: b.minY + p.y), proposal: .unspecified) }
    }
    private func place(_ w: CGFloat, _ views: Subviews) -> (size: CGSize, spots: [CGPoint]) {
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0, spots: [CGPoint] = []
        for v in views {
            let s = v.sizeThatFits(.unspecified)
            if x > 0, x + s.width > w { (x, y, row) = (0, y + row + gap, 0) }
            spots.append(CGPoint(x: x, y: y))
            x += s.width + gap
            row = max(row, s.height)
        }
        return (CGSize(width: w, height: y + row), spots)
    }
}

struct NoticeRow: View {
    var notice: Notice
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: notice.urgent ? "exclamationmark.triangle.fill" : "hand.point.right.fill").font(.title3).foregroundStyle(notice.urgent ? Desert.alarm : Desert.clay)
            VStack(alignment: .leading, spacing: 4) {
                Text(notice.title).font(.headline).foregroundStyle(notice.urgent ? Desert.alarm : Desert.ink)
                Text(notice.text).font(.subheadline).foregroundStyle(Desert.faint)
            }
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(notice.urgent ? Color(hex: 0xFFE2D8) : Color(hex: 0xFFE9BD), in: RoundedRectangle(cornerRadius: 22)).accessibilityElement(children: .combine)
    }
}
