import SwiftUI

private enum HomeTab: CaseIterable, Hashable {
    case overview
    case plan
    case renew

    var label: String {
        switch self {
        case .overview: return "Analityka"
        case .plan: return "Pakiet"
        case .renew: return "Przedłuż"
        }
    }

    var icon: String {
        switch self {
        case .overview: return "chart.bar"
        case .plan: return "creditcard"
        case .renew: return "calendar.badge.plus"
        }
    }

    var selectedIcon: String {
        switch self {
        case .overview: return "chart.bar.fill"
        case .plan: return "creditcard.fill"
        case .renew: return "calendar.badge.plus"
        }
    }
}

struct HomeView: View {
    let model: AppModel
    let folder: FolderEntity

    @State private var selected: HomeTab = .overview
    @State private var showSignOut = false
    @Environment(\.horizontalSizeClass) private var sizeClass

    private var useRail: Bool { sizeClass == .regular }
    private var detailsOpen: Bool { model.details.open }

    var body: some View {
        ZStack {
            mainContent
                .opacity(detailsOpen ? 0 : 1)
                .allowsHitTesting(!detailsOpen)
                .accessibilityHidden(detailsOpen)
            if detailsOpen {
                AnalyticsDetailView(
                    folderCode: folder.code,
                    state: model.details,
                    onBack: model.closeDetails,
                    onPreset: model.setDetailsPreset,
                    onCustomRange: model.setDetailsCustomRange,
                    onBrelok: model.setDetailsBrelok,
                    onRetry: model.loadDetails
                )
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: detailsOpen)
        .overlay(alignment: .bottom) {
            SnackbarHost(message: model.messages.first, onDismiss: model.dismissMessage)
                .padding(.bottom, useRail || detailsOpen ? 16 : 92)
        }
        .onAppear { model.onHomeAppear() }
        .onChange(of: selected) { _, tab in
            if tab == .renew { model.loadPackages() }
        }
        .alert("Odłączyć ten folder?", isPresented: $showSignOut) {
            Button("Anuluj", role: .cancel) {}
            Button("Odłącz", role: .destructive) { model.signOut() }
        } message: {
            Text("Twoje dane nie zostaną usunięte. Żeby znowu je zobaczyć, wystarczy ponownie wpisać kod \(folder.code).")
        }
    }

    private var mainContent: some View {
        HStack(spacing: 0) {
            if useRail {
                GlassNavRail(selected: $selected)
            }
            VStack(spacing: 0) {
                topBar
                ZStack {
                    OverviewTab(
                        folder: folder,
                        analytics: model.analytics,
                        onRefresh: model.refresh,
                        onOpenRenew: { selected = .renew },
                        onRetryAnalytics: { model.loadAnalytics(force: true) },
                        onOpenDetails: { section, preset, number in
                            model.openDetails(section: section, preset: preset, brelokNumber: number)
                        }
                    )
                    .tabVisible(selected == .overview)
                    PackageTab(folder: folder, onRefresh: model.refresh, onOpenRenew: { selected = .renew })
                        .tabVisible(selected == .plan)
                    RenewTab(
                        state: model.packagesState,
                        purchaseBusy: model.purchaseBusy,
                        onRetry: { model.loadPackages(force: true) },
                        onCheckout: model.startCheckout
                    )
                    .tabVisible(selected == .renew)
                }
                .animation(.easeInOut(duration: 0.2), value: selected)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !useRail {
                    GlassNavBar(selected: $selected)
                }
            }
        }
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Twój folder")
                    .font(AppFont.titleMedium)
                Text(folder.code)
                    .font(AppFont.labelMedium)
                    .mutedText()
            }
            Spacer()
            GlassIconButton(systemImage: "rectangle.portrait.and.arrow.right", accessibilityLabel: "Odłącz folder") {
                showSignOut = true
            }
        }
        .padding(.leading, 16)
        .padding(.trailing, 12)
        .frame(height: 64)
    }
}

private extension View {
    func tabVisible(_ visible: Bool) -> some View {
        opacity(visible ? 1 : 0)
            .allowsHitTesting(visible)
            .accessibilityHidden(!visible)
    }
}

private struct GlassNavBar: View {
    @Binding var selected: HomeTab

    var body: some View {
        HStack {
            ForEach(HomeTab.allCases, id: \.self) { tab in
                GlassNavItem(tab: tab, selected: tab == selected, showLabel: true) { selected = tab }
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(8)
        .glassSurface(RoundedRectangle(cornerRadius: 32, style: .continuous))
        .frame(maxWidth: 420)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}

private struct GlassNavRail: View {
    @Binding var selected: HomeTab

    var body: some View {
        VStack(spacing: 10) {
            ForEach(HomeTab.allCases, id: \.self) { tab in
                GlassNavItem(tab: tab, selected: tab == selected, showLabel: false) { selected = tab }
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 8)
        .glassSurface(RoundedRectangle(cornerRadius: 34, style: .continuous))
        .padding(.leading, 12)
        .padding(.trailing, 4)
        .frame(maxHeight: .infinity)
    }
}

private struct GlassNavItem: View {
    let tab: HomeTab
    let selected: Bool
    let showLabel: Bool
    let action: () -> Void

    private var shape: AnyShape {
        showLabel ? AnyShape(RoundedRectangle(cornerRadius: 24, style: .continuous)) : AnyShape(Circle())
    }

    var body: some View {
        let on: Double = selected ? 1 : 0
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: selected ? tab.selectedIcon : tab.icon)
                    .font(.system(size: 20))
                    .frame(height: 24)
                if showLabel {
                    Text(tab.label)
                        .font(AppFont.labelSmall)
                        .lineLimit(1)
                }
            }
            .foregroundStyle(Color.white.opacity(selected ? 1 : 0.76))
            .padding(.horizontal, 12)
            .padding(.vertical, showLabel ? 8 : 0)
            .frame(minWidth: showLabel ? 84 : 52, minHeight: 52)
            .background(
                shape.fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.34 * on), Color.white.opacity(0.10 * on)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            )
            .overlay(shape.stroke(Color.white.opacity(0.45 * on), lineWidth: 1))
            .contentShape(shape)
            .animation(.easeInOut(duration: 0.25), value: selected)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.label)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : [.isButton])
    }
}

private struct SnackbarHost: View {
    let message: UserMessage?
    let onDismiss: (UserMessage) -> Void

    var body: some View {
        ZStack {
            if let message {
                HStack(spacing: 12) {
                    Text(message.text)
                        .font(AppFont.bodyMedium)
                        .foregroundStyle(Color(hex: 0x382F28))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                    if let label = message.actionLabel {
                        Button {
                            onDismiss(message)
                            message.action?()
                        } label: {
                            Text(label)
                                .font(AppFont.labelLarge)
                                .foregroundStyle(Color(hex: 0x8F4C00))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(hex: 0xF0DFD6))
                        .shadow(color: .black.opacity(0.3), radius: 10, y: 4)
                )
                .frame(maxWidth: 600)
                .padding(.horizontal, 16)
                .onTapGesture { onDismiss(message) }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .id(message.id)
                .task(id: message.id) {
                    do {
                        try await Task.sleep(nanoseconds: 4_000_000_000)
                        onDismiss(message)
                    } catch {}
                }
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: message?.id)
    }
}
