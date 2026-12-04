import SwiftUI

struct DailyChartCard: View {
    let daily: [DayCount]
    let onOpen: (RangePreset) -> Void

    private static let shortRange = 7
    private static let longRange = 30

    @State private var range = DailyChartCard.shortRange

    var body: some View {
        let shown = Array(daily.suffix(range))
        let values = shown.map(\.count)
        let total = values.reduce(0, +)
        let isShort = range == Self.shortRange
        GlassCard {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Dzień po dniu")
                        .font(AppFont.labelLarge)
                        .mutedText()
                    Spacer()
                    HStack(spacing: 8) {
                        FilterPill(text: "7 dni", selected: isShort) { range = Self.shortRange }
                        FilterPill(text: "30 dni", selected: !isShort) { range = Self.longRange }
                    }
                }
                HStack {
                    Text("\(Format.count(total)) \(Format.scansWord(total)) w tym okresie")
                        .font(AppFont.bodyMedium)
                        .mutedText()
                        .frame(maxWidth: .infinity, alignment: .leading)
                    DetailsHint()
                }
                .padding(.top, 4)
                if total == 0 {
                    Text("W tym okresie nikt nie zeskanował Twoich breloków.")
                        .font(AppFont.bodyMedium)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                        .padding(.top, 16)
                } else {
                    BarChart(
                        values: values,
                        highlightIndex: values.count - 1,
                        showValues: isShort,
                        gap: isShort ? 8 : 3,
                        description: "Wykres skanowań z ostatnich \(range) dni, razem \(total)"
                    )
                    .padding(.top, 16)
                    Group {
                        if isShort {
                            AxisLabels(labels: shown.map { Format.weekdayShort($0.date) }, spacing: 8, centered: true)
                        } else {
                            HStack {
                                Text(shown.first.map { Format.shortDate($0.date) } ?? "")
                                Spacer()
                                Text("dziś")
                            }
                            .font(AppFont.labelSmall)
                            .mutedText()
                        }
                    }
                    .padding(.top, 6)
                }
            }
            .padding(24)
            .cardTap { onOpen(isShort ? .week : .month) }
        }
    }
}

struct HourlyChartCard: View {
    let hourly: [Int]
    let onOpen: () -> Void

    var body: some View {
        if let peak = hourly.indices.max(by: { hourly[$0] < hourly[$1] }) {
            GlassCard {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text("Pora dnia")
                            .font(AppFont.labelLarge)
                            .mutedText()
                        Spacer()
                        DetailsHint()
                    }
                    Text("Najczęściej skanują około \(peak):00–\((peak + 1) % 24):00 (ostatnie 30 dni).")
                        .font(AppFont.bodyMedium)
                        .mutedText()
                        .padding(.top, 4)
                    BarChart(
                        values: hourly,
                        highlightIndex: peak,
                        showValues: false,
                        gap: 2,
                        description: "Wykres skanowań według godziny doby, najwięcej około \(peak):00",
                        barAreaHeight: 64
                    )
                    .padding(.top, 16)
                    AxisLabels(labels: ["0:00", "6:00", "12:00", "18:00"])
                        .padding(.top, 6)
                }
                .padding(24)
                .cardTap(onOpen)
            }
        }
    }
}

struct BrelokiCard: View {
    let breloki: [BrelokStats]
    let onOpen: () -> Void
    let onOpenBrelok: (Int) -> Void

    var body: some View {
        let maxTotal = breloki.map(\.scansTotal).max() ?? 0
        let now = Date()
        GlassCard {
            HStack(spacing: 16) {
                IconBadge(systemImage: "wave.3.right", size: 44)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Twoje breloki")
                        .font(AppFont.titleMedium)
                    Text("Od najczęściej skanowanych w ostatnim tygodniu")
                        .font(AppFont.bodyMedium)
                        .mutedText()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(Format.count(breloki.count))
                    .font(AppFont.headlineMedium)
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 8)
            .contentShape(Rectangle())
            .onTapGesture { if !breloki.isEmpty { onOpen() } }
            .accessibilityAddTraits(breloki.isEmpty ? [] : .isButton)

            if breloki.isEmpty {
                Text("Do folderu nie przypisano jeszcze breloków. Dodaje je sprzedawca. Gdy to zrobi, przeciągnij ekran w dół, żeby odświeżyć.")
                    .font(AppFont.bodyMedium)
                    .mutedText()
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(breloki.enumerated()), id: \.element.number) { index, brelok in
                        if index > 0 {
                            CardDivider().padding(.horizontal, 20)
                        }
                        BrelokRow(brelok: brelok, maxTotal: maxTotal, now: now) {
                            onOpenBrelok(brelok.number)
                        }
                    }
                }
                .padding(.bottom, 8)
            }
        }
    }
}

private struct BrelokRow: View {
    let brelok: BrelokStats
    let maxTotal: Int
    let now: Date
    let onTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(Format.brelokTitle(label: brelok.label, number: brelok.number))
                        .font(AppFont.titleSmall)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    Text(brelok.lastScanAtEpoch.map { "Ostatni skan: \(Format.lastScan(epochSeconds: $0, now: now))" } ?? "Jeszcze nie skanowany")
                        .font(AppFont.bodySmall)
                        .mutedText()
                    Text("ID \(Format.shortUid(brelok.uid))")
                        .font(AppFont.bodySmall)
                        .foregroundStyle(Palette.onSurfaceVariant.opacity(0.7))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: .trailing, spacing: 0) {
                    Text(Format.count(brelok.scansTotal))
                        .font(AppFont.titleLarge)
                        .foregroundStyle(Palette.accent)
                    Text("\(Format.count(brelok.scans7Days)) w 7 dni")
                        .font(AppFont.bodySmall)
                        .mutedText()
                }
            }
            ProgressBar(fraction: maxTotal > 0 ? Double(brelok.scansTotal) / Double(maxTotal) : 0)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .cardTap(onTap)
    }
}

struct AnalyticsLoadingCard: View {
    var body: some View {
        GlassCard {
            HStack(spacing: 16) {
                ProgressView()
                    .tint(Palette.accent)
                Text("Pobieram analitykę breloków…")
                    .font(AppFont.bodyMedium)
            }
            .padding(24)
        }
    }
}

struct AnalyticsErrorCard: View {
    let message: String
    let onRetry: () -> Void

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 0) {
                Text("Nie udało się pobrać analityki")
                    .font(AppFont.titleSmall)
                Text(message)
                    .font(AppFont.bodyMedium)
                    .mutedText()
                    .padding(.top, 4)
                GlassButton(filled: false, action: onRetry) {
                    Text("Spróbuj ponownie")
                }
                .padding(.top, 16)
            }
            .padding(24)
        }
    }
}
