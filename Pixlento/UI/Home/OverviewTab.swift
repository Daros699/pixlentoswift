import SwiftUI

struct RefreshableTabContent<Content: View>: View {
    let onRefresh: () async -> Void
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                content
            }
            .frame(maxWidth: Layout.contentMaxWidth)
            .padding(16)
            .frame(maxWidth: .infinity)
        }
        .refreshable { await onRefresh() }
    }
}

extension View {
    func cardTap(_ action: @escaping () -> Void) -> some View {
        contentShape(Rectangle())
            .onTapGesture(perform: action)
            .accessibilityAddTraits(.isButton)
    }
}

struct OverviewTab: View {
    let folder: FolderEntity
    let analytics: AnalyticsUi
    let onRefresh: () async -> Void
    let onOpenRenew: () -> Void
    let onRetryAnalytics: () -> Void
    let onOpenDetails: (DetailsSection, RangePreset, Int?) -> Void

    var body: some View {
        let data = analytics.code == folder.code ? analytics.data : nil
        RefreshableTabContent(onRefresh: onRefresh) {
            if !folder.subscriptionActive {
                InactivePackageBanner(onOpenRenew: onOpenRenew)
            }
            ScansCard(folder: folder, analytics: data) {
                onOpenDetails(.summary, .month, nil)
            }
            if let data {
                if !data.breloki.isEmpty && data.scansTotal > 0 {
                    DailyChartCard(daily: data.daily) { preset in
                        onOpenDetails(.days, preset, nil)
                    }
                    if data.scans30Days > 0 {
                        HourlyChartCard(hourly: data.hourly) {
                            onOpenDetails(.hours, .month, nil)
                        }
                    }
                }
                BrelokiCard(
                    breloki: data.breloki,
                    onOpen: { onOpenDetails(.breloki, .month, nil) },
                    onOpenBrelok: { number in onOpenDetails(.summary, .month, number) }
                )
                if analytics.error != nil {
                    Text("Nie udało się odświeżyć szczegółów, widzisz ostatnio pobrane dane.")
                        .font(AppFont.bodySmall)
                        .mutedText()
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                }
            } else if let error = analytics.error {
                AnalyticsErrorCard(message: error, onRetry: onRetryAnalytics)
            } else {
                AnalyticsLoadingCard()
            }
            SyncedLabel(syncedAt: folder.lastSyncedAt)
        }
    }
}

private struct InactivePackageBanner: View {
    let onOpenRenew: () -> Void

    var body: some View {
        GlassCard(highlighted: true) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "info.circle")
                    .font(.system(size: 22))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Brak aktywnego pakietu")
                        .font(AppFont.titleSmall)
                    Text("Analityka działa w ramach abonamentu.")
                        .font(AppFont.bodyMedium)
                }
            }
            .foregroundStyle(Color.white)
            .padding([.top, .horizontal], 20)
            HStack {
                Spacer()
                Button(action: onOpenRenew) {
                    Text("Wybierz pakiet")
                        .font(AppFont.labelLarge.bold())
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 40)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.trailing, 12)
            .padding(.bottom, 8)
        }
    }
}

private struct ScansCard: View {
    let folder: FolderEntity
    let analytics: AnalyticsResponse?
    let onOpen: () -> Void

    var body: some View {
        let total = analytics?.scansTotal ?? folder.scanCount
        GlassCard {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Skanowania")
                        .font(AppFont.labelLarge)
                        .mutedText()
                    Spacer()
                    DetailsHint()
                }
                Text(Format.count(total))
                    .font(AppFont.displayMedium)
                    .foregroundStyle(Palette.accent)
                    .padding(.top, 8)
                Text(supporting(total: total))
                    .font(AppFont.bodyMedium)
                    .mutedText()
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 8)
                if let analytics, analytics.scansTotal > 0 {
                    HStack(alignment: .top) {
                        PeriodStat(label: "Dziś", value: analytics.scansToday)
                        PeriodStat(label: "7 dni", value: analytics.scans7Days)
                        PeriodStat(label: "30 dni", value: analytics.scans30Days)
                    }
                    .padding(.top, 20)
                    if let trend = Format.trend(current: analytics.scans7Days, previous: analytics.scansPrev7Days) {
                        Text(trend == "nowe" ? "W poprzednich 7 dniach nie było skanów." : "Ostatnie 7 dni: \(trend) względem poprzednich 7.")
                            .font(AppFont.bodySmall)
                            .mutedText()
                            .padding(.top, 12)
                    }
                }
            }
            .padding(24)
            .cardTap(onOpen)
        }
    }

    private func supporting(total: Int) -> String {
        if folder.brelokCount == 0 {
            return "Skany pojawią się tutaj, gdy sprzedawca przypisze breloki do Twojego folderu."
        }
        if total == 0 {
            return "Nikt jeszcze nie zeskanował Twoich breloków. Licznik ruszy po pierwszym przyłożeniu telefonu."
        }
        if let lastScan = analytics?.lastScanAtEpoch {
            return "Ostatni skan: \(Format.lastScan(epochSeconds: lastScan, now: Date()))."
        }
        return "Łącznie ze wszystkich breloków w tym folderze."
    }
}

private struct PeriodStat: View {
    let label: String
    let value: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(Format.count(value))
                .font(AppFont.headlineSmall)
            Text(label)
                .font(AppFont.bodySmall)
                .mutedText()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SyncedLabel: View {
    let syncedAt: Date

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            Text("Zaktualizowano \(Format.syncedAgo(syncedAt, now: context.date)) · przeciągnij w dół, aby odświeżyć")
                .font(AppFont.bodySmall)
                .mutedText()
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.top, 4)
        }
    }
}
