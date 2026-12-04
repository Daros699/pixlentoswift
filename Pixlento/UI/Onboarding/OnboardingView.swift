import SwiftUI

private struct Feature: Identifiable {
    let systemImage: String
    let title: String
    let body: String

    var id: String { title }
}

private let useCases = [
    Feature(systemImage: "person.text.rectangle", title: "Wizytówka w kieszeni", body: "Jedno przyłożenie telefonu zamiast dyktowania numeru czy podawania wizytówki."),
    Feature(systemImage: "star.bubble", title: "Opinie i social media", body: "Klient przykłada telefon i od razu trafia do Twojego profilu albo formularza opinii."),
    Feature(systemImage: "book", title: "Oferta, menu, cennik", body: "Katalog pod ręką, bez kodów QR i wpisywania adresów."),
    Feature(systemImage: "party.popper", title: "Eventy i upominki", body: "Rozdaj breloki i sprawdź w aplikacji, ile osób naprawdę się nimi zainteresowało."),
]

private let benefits = [
    Feature(systemImage: "person.crop.circle.badge.xmark", title: "Bez zakładania konta", body: "Wystarczy kod folderu — żadnych haseł ani maili."),
    Feature(systemImage: "chart.line.uptrend.xyaxis", title: "Statystyki zawsze pod ręką", body: "Skany dzień po dniu, pora dnia i każdy brelok osobno."),
    Feature(systemImage: "calendar.badge.clock", title: "Elastyczny abonament", body: "Pakiet na miesiąc albo dłużej — przedłużasz go w aplikacji."),
    Feature(systemImage: "lock.iphone", title: "Pamięta Twój folder", body: "Kod wpisujesz raz, potem aplikacja od razu pokazuje Twoje dane."),
]

struct OnboardingView: View {
    let onFinish: () -> Void
    let onDismiss: (() -> Void)?

    @State private var page = 0
    private let pageCount = 4

    private var isLastPage: Bool { page == pageCount - 1 }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                if let onDismiss {
                    GlassIconButton(systemImage: "xmark", accessibilityLabel: "Zamknij", action: onDismiss)
                }
            }
            .frame(height: 44)
            .padding(.horizontal, 16)
            .padding(.top, 8)

            TabView(selection: $page) {
                WelcomeSlide().tag(0)
                PurposeSlide().tag(1)
                FeatureSlide(eyebrow: "Zastosowania", title: "Do czego możesz go użyć", features: useCases).tag(2)
                FeatureSlide(eyebrow: "Dlaczego warto", title: "Prosto, bez zbędnych kroków", features: benefits).tag(3)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            ZStack {
                HStack {
                    if !isLastPage {
                        TextLinkButton(title: "Pomiń", action: onFinish)
                    }
                    Spacer()
                }
                PageIndicator(pageCount: pageCount, currentPage: page)
                HStack {
                    Spacer()
                    GlassButton(fullWidth: false, action: next) {
                        Text(isLastPage ? "Zaczynamy" : "Dalej")
                            .frame(minWidth: 76)
                    }
                }
            }
            .padding(16)
        }
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
    }

    private func next() {
        if isLastPage {
            onFinish()
        } else {
            withAnimation(.easeInOut(duration: 0.3)) { page += 1 }
        }
    }
}

private struct SlideLayout<Hero: View, Content: View>: View {
    let eyebrow: String
    let title: String
    @ViewBuilder var hero: Hero
    @ViewBuilder var content: Content

    var body: some View {
        GeometryReader { geometry in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    Spacer(minLength: 16)
                    hero
                    Text(eyebrow)
                        .font(AppFont.labelLarge)
                        .foregroundStyle(Palette.primary)
                    Text(title)
                        .font(AppFont.headlineMedium)
                        .padding(.top, 8)
                    content
                        .padding(.top, 16)
                    Spacer(minLength: 16)
                    Spacer(minLength: 16)
                }
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity, minHeight: geometry.size.height, alignment: .leading)
            }
        }
    }
}

private extension SlideLayout where Hero == EmptyView {
    init(eyebrow: String, title: String, @ViewBuilder content: () -> Content) {
        self.init(eyebrow: eyebrow, title: title, hero: { EmptyView() }, content: content)
    }
}

private struct WelcomeSlide: View {
    var body: some View {
        SlideLayout(eyebrow: "Witaj", title: "Twoje breloki NFC pod kontrolą") {
            LogoCard()
                .frame(maxWidth: 300)
                .padding(.bottom, 32)
        } content: {
            Text("Ta aplikacja pokazuje, jak pracują Twoje breloki NFC: ile ich masz i jak często ktoś je skanuje.")
                .font(AppFont.bodyLarge)
                .mutedText()
        }
    }
}

private struct PurposeSlide: View {
    var body: some View {
        SlideLayout(eyebrow: "Do czego służy", title: "Wszystko o brelokach w jednym miejscu") {
            VStack(alignment: .leading, spacing: 20) {
                Text("Sprawdzasz, ile razy ktoś zeskanował Twój brelok i do kiedy trwa Twój pakiet. Tak to wygląda w środku:")
                    .font(AppFont.bodyLarge)
                    .mutedText()
                PreviewCards()
            }
        }
    }
}

private struct PreviewCards: View {
    var body: some View {
        VStack(spacing: 12) {
            GlassCard {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text("Skanowania")
                            .font(AppFont.labelLarge)
                            .mutedText()
                        Spacer()
                        Pill(text: "Przykład", containerColor: Palette.pillContainer, contentColor: Palette.pillContent)
                    }
                    Text("47")
                        .font(AppFont.displayMedium)
                        .foregroundStyle(Palette.accent)
                        .glow()
                        .padding(.top, 4)
                    Text("Łącznie ze wszystkich breloków")
                        .font(AppFont.bodyMedium)
                        .mutedText()
                }
                .padding(20)
            }
            GlassCard {
                HStack {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Pakiet 6 miesięcy")
                            .font(AppFont.titleMedium)
                        Text("152 dni do końca")
                            .font(AppFont.bodyMedium)
                            .mutedText()
                    }
                    Spacer()
                    StatusPill(active: true)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
        }
    }
}

private struct FeatureSlide: View {
    let eyebrow: String
    let title: String
    let features: [Feature]

    var body: some View {
        SlideLayout(eyebrow: eyebrow, title: title) {
            VStack(alignment: .leading, spacing: 20) {
                ForEach(features) { feature in
                    HStack(alignment: .top, spacing: 16) {
                        IconBadge(systemImage: feature.systemImage, size: 44)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(feature.title)
                                .font(AppFont.titleMedium)
                            Text(feature.body)
                                .font(AppFont.bodyMedium)
                                .mutedText()
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        }
    }
}

private struct PageIndicator: View {
    let pageCount: Int
    let currentPage: Int

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<pageCount, id: \.self) { index in
                Capsule()
                    .fill(index == currentPage ? Palette.accent : Color.white.opacity(0.3))
                    .frame(width: index == currentPage ? 24 : 8, height: 8)
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: currentPage)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Strona \(currentPage + 1) z \(pageCount)")
    }
}
