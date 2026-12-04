import SwiftUI

struct RenewTab: View {
    let state: PackagesState
    let purchaseBusy: Bool
    let onRetry: () -> Void
    let onCheckout: (PackageDto) -> Void

    var body: some View {
        switch state {
        case .loading:
            LogoLoading(fullScreen: false)
        case .error(let message):
            CenteredState(systemImage: "icloud.slash", title: "Nie udało się pobrać pakietów", message: message) {
                GlassButton(fullWidth: false, action: onRetry) {
                    Text("Spróbuj ponownie")
                }
            }
        case .ready(let packages, let store):
            if packages.isEmpty {
                CenteredState(
                    systemImage: "tag",
                    title: "Brak dostępnych pakietów",
                    message: "Sprzedawca nie udostępnił jeszcze żadnych pakietów. Zajrzyj tu później."
                )
            } else {
                PackagePicker(packages: packages, store: store, purchaseBusy: purchaseBusy, onCheckout: onCheckout)
            }
        }
    }
}

private struct PackagePicker: View {
    let packages: [PackageDto]
    let store: StoreState
    let purchaseBusy: Bool
    let onCheckout: (PackageDto) -> Void

    @State private var selectedId: String?

    private var selected: PackageDto? {
        packages.first { $0.id == selectedId }
    }

    private var selectedProduct: StoreProduct? {
        selected.flatMap { storeProduct(store, $0) }
    }

    private var payLabel: String {
        guard let selected else { return "Wybierz pakiet" }
        if selected.productId == nil { return "Niedostępne w aplikacji" }
        if store == .loading { return "Łączę ze sklepem…" }
        if store == .unavailable { return "Zakupy niedostępne na tym urządzeniu" }
        guard let product = selectedProduct else { return "Niedostępne w sklepie" }
        if purchaseBusy { return "Przetwarzam płatność…" }
        return "Zapłać \(product.displayPrice)"
    }

    var body: some View {
        let bestValueId = bestValuePackageId(packages)
        let baseline = packages.map { Double($0.priceCents) / Double(max($0.durationMonths, 1)) }.max() ?? 0
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Wybierz pakiet")
                        .font(AppFont.headlineSmall)
                    Text("Pakiet przedłuża dostęp do analityki o wybrany okres.")
                        .font(AppFont.bodyMedium)
                        .mutedText()
                        .padding(.top, 4)
                    VStack(spacing: 16) {
                        ForEach(packages) { pkg in
                            PackageOption(
                                pkg: pkg,
                                product: storeProduct(store, pkg),
                                info: packageInfo(pkg, bestValue: pkg.id == bestValueId, baselinePerMonth: baseline),
                                selected: pkg.id == selectedId,
                                bestValue: pkg.id == bestValueId
                            ) {
                                selectedId = pkg.id
                            }
                        }
                    }
                    .padding(.top, 24)
                }
                .frame(maxWidth: Layout.contentMaxWidth, alignment: .leading)
                .padding(16)
                .frame(maxWidth: .infinity)
            }

            GlassButton {
                if let selected { onCheckout(selected) }
            } label: {
                Text(payLabel)
                    .id(payLabel)
                    .transition(
                        .asymmetric(
                            insertion: .move(edge: .bottom).combined(with: .opacity),
                            removal: .move(edge: .top).combined(with: .opacity)
                        )
                    )
            }
            .disabled(selected == nil || selectedProduct == nil || purchaseBusy)
            .animation(.easeInOut(duration: 0.35), value: payLabel)
            .frame(maxWidth: Layout.contentMaxWidth)
            .padding(16)
        }
    }
}

private struct PackageOption: View {
    let pkg: PackageDto
    let product: StoreProduct?
    let info: PackageInfo
    let selected: Bool
    let bestValue: Bool
    let onSelect: () -> Void

    @State private var tapOrigin: CGPoint?

    var body: some View {
        let subText = selected ? Color.white : Palette.onSurfaceVariant
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 14) {
                GlassRadio(selected: selected)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(pkg.name)
                            .font(AppFont.titleMedium)
                        if bestValue {
                            Pill(text: "Najkorzystniej", containerColor: Palette.pillContainer, contentColor: Palette.pillContent)
                        }
                    }
                    Text("\(perMonthLabel(pkg, product)) / mies.")
                        .font(AppFont.bodyMedium)
                        .foregroundStyle(subText)
                }
                Spacer(minLength: 8)
                Text(product?.displayPrice ?? Format.price(cents: pkg.priceCents))
                    .font(AppFont.headlineSmall)
            }
            Rectangle()
                .fill(Color.white.opacity(0.16))
                .frame(height: 1)
                .padding(.vertical, 14)
            Text(info.blurb)
                .font(AppFont.bodyMedium)
                .foregroundStyle(subText)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 7) {
                ForEach(info.bullets, id: \.self) { bullet in
                    HStack(spacing: 10) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Palette.checkTint)
                        Text(bullet)
                            .font(AppFont.bodyMedium)
                            .foregroundStyle(Palette.bulletText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(.top, 10)
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .glassSurface(
            RoundedRectangle(cornerRadius: 28, style: .continuous),
            fill: selected ? 1 : 0,
            fillOrigin: tapOrigin,
            retreating: !selected
        )
        .animation(.easeInOut(duration: selected ? 0.9 : 0.8), value: selected)
        .onTapGesture(coordinateSpace: .local) { location in
            tapOrigin = location
            onSelect()
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : [.isButton])
    }
}

private struct PackageInfo {
    let blurb: String
    let bullets: [String]
}

private func storeProduct(_ store: StoreState, _ pkg: PackageDto) -> StoreProduct? {
    guard case .ready(let products) = store, let productId = pkg.productId else { return nil }
    return products[productId]
}

private func perMonthLabel(_ pkg: PackageDto, _ product: StoreProduct?) -> String {
    let months = max(pkg.durationMonths, 1)
    if let product {
        return Format.price(product.price / Decimal(months), currencyCode: product.currencyCode)
    }
    return Format.price(cents: pkg.priceCents / months)
}

private func packageInfo(_ pkg: PackageDto, bestValue: Bool, baselinePerMonth: Double) -> PackageInfo {
    let generated = generatedInfo(pkg, bestValue: bestValue, baselinePerMonth: baselinePerMonth)
    let description = (pkg.description ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    let features = (pkg.features ?? [])
        .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        .filter { !$0.isEmpty }
    return PackageInfo(
        blurb: description.isEmpty ? generated.blurb : description,
        bullets: features.isEmpty ? generated.bullets : features
    )
}

private func generatedInfo(_ pkg: PackageDto, bestValue: Bool, baselinePerMonth: Double) -> PackageInfo {
    let months = max(pkg.durationMonths, 1)
    let savingsCents = Int(baselinePerMonth * Double(months) - Double(pkg.priceCents))
    if months == 1 {
        return PackageInfo(
            blurb: "Na próbę: pełny dostęp do statystyk na miesiąc, bez zobowiązań.",
            bullets: ["Skanowania dzień po dniu i według pory dnia", "Statystyki każdego breloka osobno"]
        )
    }
    var bullets = ["Pełny dostęp do statystyk przez cały okres"]
    if savingsCents > 0 {
        bullets.append("Oszczędzasz \(Format.price(cents: savingsCents)) wobec płatności co miesiąc")
    }
    bullets.append("Jedna płatność, bez przypominania o odnowieniu")
    return PackageInfo(
        blurb: (bestValue ? "Najlepsza cena: płacisz" : "Płacisz") + " raz i masz spokój przez \(Format.monthsPhrase(months)).",
        bullets: bullets
    )
}

private func bestValuePackageId(_ packages: [PackageDto]) -> String? {
    guard packages.count >= 2 else { return nil }
    let perMonth = packages.map { ($0.id, Double($0.priceCents) / Double(max($0.durationMonths, 1))) }
    guard let cheapest = perMonth.min(by: { $0.1 < $1.1 }), let highest = perMonth.map(\.1).max() else { return nil }
    return cheapest.1 < highest ? cheapest.0 : nil
}
