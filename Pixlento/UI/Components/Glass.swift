import SwiftUI

struct GlassBackground<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        ZStack {
            TimelineView(.animation(minimumInterval: 1.0 / 20)) { context in
                let drift = Self.drift(at: context.date)
                GeometryReader { geometry in
                    backdrop(size: geometry.size, drift: drift)
                }
            }
            .ignoresSafeArea()
            content
        }
        .background(Palette.background.ignoresSafeArea())
    }

    private static func drift(at date: Date) -> CGFloat {
        let period = 18.0
        let phase = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: period * 2) / period
        return CGFloat(phase <= 1 ? phase : 2 - phase)
    }

    private func backdrop(size: CGSize, drift: CGFloat) -> some View {
        let width = max(size.width, 1)
        let height = max(size.height, 1)
        let reach = max(width, height)
        let d = drift - 0.5
        return ZStack {
            LinearGradient(
                stops: [
                    .init(color: Color(hex: 0x1E0D05), location: 0),
                    .init(color: Color(hex: 0x3C1A09), location: 0.42),
                    .init(color: Color(hex: 0x6A2E0E), location: 0.72),
                    .init(color: Color(hex: 0xA5521A), location: 1),
                ],
                startPoint: UnitPoint(x: 0.2, y: 0),
                endPoint: UnitPoint(x: 0.8, y: 1)
            )
            glow(center: UnitPoint(x: 0.88 + d * 0.08, y: 1), radius: reach * 0.75, color: Color(hex: 0xD9752A))
            glow(center: UnitPoint(x: 0.05, y: 0.78 - d * 0.06), radius: reach * 0.6, color: Color(hex: 0x86380F))
            glow(center: UnitPoint(x: 0.95, y: 0.3 + d * 0.06), radius: reach * 0.6, color: Color(hex: 0x7A3410))
            glow(center: UnitPoint(x: 0.15, y: 0), radius: reach * 0.6, color: Color(hex: 0x3E1807))
        }
    }

    private func glow(center: UnitPoint, radius: CGFloat, color: Color) -> some View {
        RadialGradient(colors: [color, color.opacity(0)], center: center, startRadius: 0, endRadius: radius)
    }
}

struct GlassFillLayer: View, Animatable {
    var progress: Double
    var origin: CGPoint?
    var retreating: Bool

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let p = min(max(progress, 0), 1)
            if p > 0.001 {
                fill(size: size, p: p)
            }
        }
        .allowsHitTesting(false)
    }

    private func fill(size: CGSize, p: Double) -> some View {
        let w = max(size.width, 1)
        let h = max(size.height, 1)
        let base = origin ?? CGPoint(x: w * 0.78, y: h * 0.2)
        let target = CGPoint(x: w / 2, y: h + 60)
        let point = retreating
            ? CGPoint(x: base.x + (target.x - base.x) * (1 - p), y: base.y + (target.y - base.y) * (1 - p))
            : base
        let far = [
            hypot(point.x, point.y),
            hypot(w - point.x, point.y),
            hypot(point.x, h - point.y),
            hypot(w - point.x, h - point.y),
        ].max() ?? w
        let feather: CGFloat = 70
        let reach = max(CGFloat(p) * (far + feather), 1)
        let inner = max(reach - feather, 0)
        let shine = 0.45 * sin(Double.pi * p)
        let shineX = (1.1 - 1.2 * p)

        return ZStack {
            LinearGradient(
                stops: [
                    .init(color: Color(argb: 0xE6F99A3C), location: 0),
                    .init(color: Color(argb: 0xD6E5731A), location: 0.52),
                    .init(color: Color(argb: 0xE6F58A2E), location: 1),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            RadialGradient(
                colors: [Color(argb: 0x66FFD6A0), Color(argb: 0x00FFD6A0)],
                center: UnitPoint(x: 0.1, y: 0),
                startRadius: 0,
                endRadius: max(w, h) * 0.9
            )
            LinearGradient(
                stops: [
                    .init(color: Color(argb: 0x00C85000), location: 0.55),
                    .init(color: Color(argb: 0x4DC85000), location: 1),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            if p < 0.999 {
                LinearGradient(
                    colors: [.white.opacity(0), .white.opacity(shine), .white.opacity(0)],
                    startPoint: UnitPoint(x: shineX - 0.3, y: 0.5),
                    endPoint: UnitPoint(x: shineX + 0.3, y: 0.5)
                )
            }
        }
        .mask(
            RadialGradient(
                stops: [
                    .init(color: .black, location: 0),
                    .init(color: .black, location: min(max(inner / reach, 0), 1)),
                    .init(color: .clear, location: 1),
                ],
                center: UnitPoint(x: point.x / w, y: point.y / h),
                startRadius: 0,
                endRadius: reach
            )
        )
    }
}

struct SoftShadow<S: Shape>: View {
    let shape: S
    let elevation: CGFloat

    var body: some View {
        if elevation > 0 {
            shape
                .fill(Color.black.opacity(0.4))
                .shadow(color: .black.opacity(0.45), radius: elevation * 0.7, x: 0, y: elevation * 0.4)
                .mask(
                    ZStack {
                        Rectangle().padding(-elevation * 4)
                        shape.blendMode(.destinationOut)
                    }
                    .compositingGroup()
                )
                .allowsHitTesting(false)
        }
    }
}

struct GlassModifier<S: InsettableShape>: ViewModifier {
    let shape: S
    var elevation: CGFloat = 12
    var fill: Double = 0
    var fillOrigin: CGPoint? = nil
    var retreating = false

    func body(content: Content) -> some View {
        content
            .background {
                ZStack {
                    shape.fill(
                        LinearGradient(
                            colors: [.white.opacity(0.13), .white.opacity(0.03), .white.opacity(0.08)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    GlassFillLayer(progress: fill, origin: fillOrigin, retreating: retreating)
                        .clipShape(shape)
                }
            }
            .overlay {
                shape.strokeBorder(
                    LinearGradient(
                        stops: [
                            .init(color: .white.opacity(0.6), location: 0),
                            .init(color: .white.opacity(0), location: 0.22),
                            .init(color: .white.opacity(0), location: 0.72),
                            .init(color: .white.opacity(0.34), location: 1),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
                .allowsHitTesting(false)
            }
            .clipShape(shape)
            .background(SoftShadow(shape: shape, elevation: elevation))
    }
}

extension View {
    func glassSurface<S: InsettableShape>(
        _ shape: S,
        elevation: CGFloat = 12,
        fill: Double = 0,
        fillOrigin: CGPoint? = nil,
        retreating: Bool = false
    ) -> some View {
        modifier(GlassModifier(shape: shape, elevation: elevation, fill: fill, fillOrigin: fillOrigin, retreating: retreating))
    }

    func glassSurface(elevation: CGFloat = 12, fill: Double = 0) -> some View {
        glassSurface(RoundedRectangle(cornerRadius: 28, style: .continuous), elevation: elevation, fill: fill)
    }
}

struct GlassCard<Content: View>: View {
    var highlighted = false
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface(fill: highlighted ? 1 : 0)
    }
}

struct GlassButtonStyle: ButtonStyle {
    var filled = true
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppFont.button)
            .foregroundStyle(Color.white.opacity(isEnabled ? 1 : 0.78))
            .shadow(color: Palette.textShadow, radius: 5, x: 0, y: 2)
            .lineLimit(1)
            .padding(.horizontal, 28)
            .frame(minHeight: 56)
            .frame(maxWidth: .infinity)
            .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .glassSurface(
                RoundedRectangle(cornerRadius: 28, style: .continuous),
                fill: filled && isEnabled ? 1 : 0
            )
            .animation(.easeInOut(duration: 0.7), value: filled && isEnabled)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.5), value: configuration.isPressed)
    }
}

struct GlassButton<Label: View>: View {
    var filled = true
    var fullWidth = true
    let action: () -> Void
    @ViewBuilder var label: Label

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) { label }
        }
        .buttonStyle(GlassButtonStyle(filled: filled))
        .fixedSize(horizontal: !fullWidth, vertical: false)
    }
}

struct GlassIconButton: View {
    let systemImage: String
    let accessibilityLabel: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 18, weight: .regular))
                .foregroundStyle(Palette.onBackground)
                .frame(width: 44, height: 44)
                .contentShape(Circle())
                .glassSurface(Circle(), elevation: 6)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
    }
}

struct GlassRadio: View {
    let selected: Bool

    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(Color.white.opacity(0.85), lineWidth: 2)
            Circle()
                .fill(Color.white)
                .frame(width: 12, height: 12)
                .scaleEffect(selected ? 1 : 0.001)
        }
        .frame(width: 24, height: 24)
        .animation(.spring(response: 0.45, dampingFraction: 0.5), value: selected)
    }
}

struct TextLinkButton: View {
    let title: String
    var systemImage: String? = nil
    var color: Color = Palette.primary
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage {
                    Image(systemName: systemImage).font(.system(size: 16))
                }
                Text(title).font(AppFont.labelLarge)
            }
            .foregroundStyle(color)
            .padding(.horizontal, 12)
            .frame(minHeight: 40)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
