import SwiftUI

struct IconBadge: View {
    let systemImage: String
    var size: CGFloat = 56

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: size * 0.4, weight: .regular))
            .foregroundStyle(Palette.iconTint)
            .frame(width: size, height: size)
            .glassSurface(RoundedRectangle(cornerRadius: size * 0.34, style: .continuous), elevation: 4, fill: 1)
            .accessibilityHidden(true)
    }
}

struct PixlentoLogo: View {
    var body: some View {
        Image("LogoPixlento")
            .resizable()
            .scaledToFit()
            .accessibilityLabel("Pixlento")
    }
}

struct LogoCard: View {
    var body: some View {
        PixlentoLogo()
            .padding(.horizontal, 28)
            .padding(.vertical, 24)
            .frame(maxWidth: .infinity)
            .glassSurface(RoundedRectangle(cornerRadius: 32, style: .continuous))
    }
}

struct Pill: View {
    let text: String
    let containerColor: Color
    let contentColor: Color

    var body: some View {
        Text(text)
            .font(AppFont.labelMedium)
            .foregroundStyle(contentColor)
            .lineLimit(1)
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .background(Capsule().fill(containerColor.opacity(0.55)))
            .overlay(Capsule().strokeBorder(contentColor.opacity(0.45), lineWidth: 1))
    }
}

struct StatusPill: View {
    let active: Bool

    var body: some View {
        if active {
            Pill(text: "Aktywny", containerColor: Palette.tertiaryContainer, contentColor: Palette.onTertiaryContainer)
        } else {
            Pill(text: "Nieaktywny", containerColor: Palette.errorContainer, contentColor: Palette.onErrorContainer)
        }
    }
}

struct CenteredState<Action: View>: View {
    let systemImage: String?
    let title: String
    let message: String
    @ViewBuilder var action: Action

    var body: some View {
        VStack(spacing: 0) {
            if let systemImage {
                IconBadge(systemImage: systemImage)
                    .padding(.bottom, 16)
            }
            Text(title)
                .font(AppFont.titleMedium)
                .multilineTextAlignment(.center)
            Text(message)
                .font(AppFont.bodyMedium)
                .mutedText()
                .multilineTextAlignment(.center)
                .padding(.top, 4)
            action
                .padding(.top, 24)
        }
        .frame(maxWidth: 400)
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

extension CenteredState where Action == EmptyView {
    init(systemImage: String?, title: String, message: String) {
        self.init(systemImage: systemImage, title: title, message: message) { EmptyView() }
    }
}

struct ProgressBar: View {
    let fraction: Double

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.12))
                if fraction > 0 {
                    Capsule()
                        .fill(Palette.accent.opacity(0.85))
                        .frame(width: geometry.size.width * min(max(fraction, 0), 1))
                }
            }
        }
        .frame(height: 4)
    }
}

struct CardDivider: View {
    var body: some View {
        Rectangle()
            .fill(Palette.divider)
            .frame(height: 1)
    }
}

struct IndeterminateBar: View {
    @State private var phase: CGFloat = -0.4

    var body: some View {
        GeometryReader { geometry in
            Capsule()
                .fill(Palette.accent)
                .frame(width: geometry.size.width * 0.4)
                .offset(x: geometry.size.width * phase)
        }
        .frame(height: 3)
        .clipped()
        .onAppear {
            withAnimation(.linear(duration: 1.1).repeatForever(autoreverses: false)) {
                phase = 1
            }
        }
    }
}
