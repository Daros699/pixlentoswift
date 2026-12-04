import SwiftUI

private let weeklyThresholdDays = 92

private enum DetailKey: String, Hashable {
    case summary
    case days
    case weekdays
    case hours
    case breloki
    case dayList
}

struct AnalyticsDetailView: View {
    let folderCode: String
    let state: DetailsUi
    let onBack: () -> Void
    let onPreset: (RangePreset) -> Void
    let onCustomRange: (LocalDate, LocalDate) -> Void
    let onBrelok: (Int?) -> Void
    let onRetry: () -> Void

    @State private var showPicker = false
    @State private var scrolled = false

    var body: some View {
        VStack(spacing: 0) {
            header
            FilterBar(
                query: state.query,
                breloki: state.data?.breloki ?? [],
                onPreset: onPreset,
                onOpenPicker: { showPicker = true },
                onBrelok: onBrelok
            )
            ZStack {
                if state.loading {
                    IndeterminateBar()
                }
            }
            .frame(height: 3)
            .padding(.top, 4)
            content
        }
        .frame(maxWidth: Layout.contentMaxWidth)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .sheet(isPresented: $showPicker) {
            CustomRangeSheet(
                initialFrom: state.query.customFrom,
                initialTo: state.query.customTo,
                today: LocalDate.today(),
                onCancel: { showPicker = false },
                onConfirm: { from, to in
                    showPicker = false
                    onCustomRange(from, to)
                }
            )
            .presentationDetents([.medium])
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            GlassIconButton(systemImage: "chevron.left", accessibilityLabel: "Wróć", action: onBack)
            VStack(alignment: .leading, spacing: 0) {
                Text("Szczegóły skanowań")
                    .font(AppFont.titleMedium)
                Text(folderCode)
                    .font(AppFont.labelMedium)
                    .mutedText()
            }
            Spacer()
        }
        .padding(.leading, 12)
        .padding(.trailing, 16)
        .padding(.vertical, 8)
    }

    @ViewBuilder
    private var content: some View {
        if let data = state.data {
            if let error = state.error {
                HStack {
                    Text(error)
                        .font(AppFont.bodySmall)
                        .foregroundStyle(Palette.error)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    TextLinkButton(title: "Ponów", action: onRetry)
                }
                .padding(.horizontal, 16)
            }
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(keys(for: data), id: \.self) { key in
                            section(key, data: data)
                                .id(key)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 24)
                }
                .opacity(state.loading ? 0.6 : 1)
                .animation(.easeInOut(duration: 0.2), value: state.loading)
                .onAppear { scrollToSection(proxy, data: data) }
            }
        } else if let error = state.error {
            GlassCard {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Nie udało się pobrać szczegółów")
                        .font(AppFont.titleSmall)
                    Text(error)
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
            .padding(16)
            Spacer()
        } else {
            ProgressView()
                .tint(Palette.accent)
                .controlSize(.large)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func keys(for data: DetailsResponse) -> [DetailKey] {
        var keys: [DetailKey] = [.summary, .days]
        if data.scans > 0 {
            keys.append(.weekdays)
            keys.append(.hours)
        }
        keys.append(.breloki)
        if data.scans > 0 { keys.append(.dayList) }
        return keys
    }

    private func scrollToSection(_ proxy: ScrollViewProxy, data: DetailsResponse) {
        guard !scrolled else { return }
        scrolled = true
        let target: DetailKey
        switch state.section {
        case .summary: target = .summary
        case .days: target = .days
        case .hours: target = .hours
        case .breloki: target = .breloki
        }
        guard target != .summary, keys(for: data).contains(target) else { return }
        DispatchQueue.main.async {
            proxy.scrollTo(target, anchor: .top)
        }
    }

    @ViewBuilder
    private func section(_ key: DetailKey, data: DetailsResponse) -> some View {
        switch key {
        case .summary: SummaryCard(data: data)
        case .days: DaysCard(data: data)
        case .weekdays: WeekdaysCard(data: data)
        case .hours: HoursCard(data: data)
        case .breloki: BrelokiRangeCard(data: data, selected: state.query.brelokNumber, onSelect: onBrelok)
        case .dayList: DayListCard(data: data)
        }
    }
}

private struct FilterBar: View {
    let query: DetailsQuery
    let breloki: [BrelokRangeStats]
    let onPreset: (RangePreset) -> Void
    let onOpenPicker: () -> Void
    let onBrelok: (Int?) -> Void

    var body: some View {
        VStack(spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(RangePreset.allCases, id: \.self) { preset in
                        FilterPill(text: label(for: preset), selected: query.preset == preset) {
                            if preset == .custom { onOpenPicker() } else { onPreset(preset) }
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
            if breloki.count >= 2 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        FilterPill(text: "Wszystkie breloki", selected: query.brelokNumber == nil) { onBrelok(nil) }
                        ForEach(breloki) { brelok in
                            FilterPill(
                                text: Format.brelokTitle(label: brelok.label, number: brelok.number),
                                selected: query.brelokNumber == brelok.number
                            ) {
                                onBrelok(brelok.number)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
        }
    }

    private func label(for preset: RangePreset) -> String {
        guard preset == .custom, query.preset == .custom, let from = query.customFrom else { return preset.label }
        let to = query.customTo ?? from
        if from == to { return Format.shortDate(from) }
        return "\(Format.shortDate(from)) – \(Format.shortDate(to))"
    }
}

private struct Tile: Identifiable {
    let label: String
    let value: String
    var sub: String? = nil

    var id: String { label }
}

private struct SummaryCard: View {
    let data: DetailsResponse

    var body: some View {
        let selected = data.selectedBrelokNumber.flatMap { number in data.breloki.first { $0.number == number } }
        GlassCard {
            VStack(alignment: .leading, spacing: 0) {
                Text("\(Format.range(from: data.dateFrom, to: data.dateTo)) · \(data.days) \(Format.daysWord(data.days))")
                    .font(AppFont.labelLarge)
                    .mutedText()
                if let selected {
                    Text(Format.brelokTitle(label: selected.label, number: selected.number))
                        .font(AppFont.titleSmall)
                        .foregroundStyle(Palette.accent)
                }
                Text(Format.count(data.scans))
                    .font(AppFont.displayMedium)
                    .foregroundStyle(Palette.accent)
                    .padding(.top, 8)
                Text("\(Format.scansWord(data.scans)) w wybranym przedziale")
                    .font(AppFont.bodyMedium)
                    .mutedText()
                if let sentence = trendSentence {
                    Text(sentence)
                        .font(AppFont.bodyMedium)
                        .padding(.top, 8)
                }
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(Array(tilePairs.enumerated()), id: \.offset) { _, pair in
                        HStack(alignment: .top, spacing: 12) {
                            ForEach(pair) { tile in
                                StatTile(label: tile.label, value: tile.value, sub: tile.sub)
                            }
                            if pair.count == 1 {
                                Color.clear.frame(maxWidth: .infinity, maxHeight: 1)
                            }
                        }
                    }
                }
                .padding(.top, 20)
            }
            .padding(24)
        }
    }

    private var tilePairs: [[Tile]] {
        var tiles = [
            Tile(label: "Średnio dziennie", value: Format.avg(data.avgPerDay)),
            Tile(label: "Dni ze skanami", value: "\(data.activeDays) z \(data.days)"),
        ]
        if let best = data.bestDay {
            tiles.append(Tile(label: "Najlepszy dzień", value: Format.dayLabel(best.date), sub: "\(Format.count(best.count)) \(Format.scansWord(best.count))"))
        }
        if let hour = data.peakHour {
            tiles.append(Tile(label: "Najczęstsza godzina", value: Format.hourRange(hour)))
        }
        if let weekday = data.peakWeekday {
            tiles.append(Tile(label: "Najczęstszy dzień tygodnia", value: Format.weekdayFull(weekday)))
        }
        tiles.append(Tile(
            label: "Ostatni skan",
            value: data.lastScanAtEpoch.map { Format.lastScan(epochSeconds: $0, now: Date()) } ?? "jeszcze nie było"
        ))
        tiles.append(Tile(label: "Od początku razem", value: Format.count(data.scansEver)))
        return stride(from: 0, to: tiles.count, by: 2).map { Array(tiles[$0..<min($0 + 2, tiles.count)]) }
    }

    private var trendSentence: String? {
        guard let previous = data.scansPrev, let trend = Format.trend(current: data.scans, previous: previous) else { return nil }
        switch trend {
        case "nowe":
            return "W \(Format.previousPeriodIn(data.days)) nie było skanów."
        case "bez zmian":
            return "Tyle samo co w \(Format.previousPeriodIn(data.days)) (\(Format.count(previous)))."
        default:
            return "\(trend) względem \(Format.previousPeriodPhrase(data.days)) (\(Format.count(previous)) \(Format.scansWord(previous)))."
        }
    }
}

private struct Slot {
    let value: Int
    let title: String
    let axis: String
}

private func dailySlots(_ daily: [DayCount]) -> [Slot] {
    if daily.count <= weeklyThresholdDays {
        return daily.map { Slot(value: $0.count, title: Format.dayLabel($0.date), axis: Format.shortDate($0.date)) }
    }
    return stride(from: 0, to: daily.count, by: 7).map { start in
        let week = Array(daily[start..<min(start + 7, daily.count)])
        let first = Format.shortDate(week.first?.date ?? "")
        let last = Format.shortDate(week.last?.date ?? "")
        return Slot(value: week.reduce(0) { $0 + $1.count }, title: "tydzień \(first) – \(last)", axis: first)
    }
}

private struct DaysCard: View {
    let data: DetailsResponse
    @State private var selected: Int?

    var body: some View {
        let slots = dailySlots(data.daily)
        let weekly = data.daily.count > weeklyThresholdDays
        let picked = selected.flatMap { slots.indices.contains($0) ? slots[$0] : nil }
        let values = slots.map(\.value)
        let peak = values.max() ?? 0
        GlassCard {
            VStack(alignment: .leading, spacing: 0) {
                Text(weekly ? "Tydzień po tygodniu" : "Dzień po dniu")
                    .font(AppFont.labelLarge)
                    .mutedText()
                Text(caption(picked: picked, weekly: weekly))
                    .font(AppFont.bodyMedium)
                    .foregroundStyle(picked != nil ? Palette.onBackground : Palette.onSurfaceVariant)
                    .frame(minHeight: 40, alignment: .topLeading)
                    .padding(.top, 4)
                if data.scans > 0 {
                    BarChart(
                        values: values,
                        highlightIndex: values.lastIndex(of: peak),
                        showValues: slots.count <= 7,
                        gap: slots.count <= 14 ? 6 : (slots.count <= 40 ? 3 : 1),
                        description: "Wykres skanowań, razem \(data.scans)",
                        selectedIndex: selected,
                        onSelect: { index in selected = selected == index ? nil : index }
                    )
                    .padding(.top, 12)
                    Group {
                        if slots.count <= 7 && !weekly {
                            AxisLabels(labels: data.daily.map { Format.weekdayShort($0.date) }, spacing: 6, centered: true)
                        } else {
                            SpreadAxisLabels(labels: axisMarks(slots).map { slots[$0].axis })
                        }
                    }
                    .padding(.top, 6)
                }
            }
            .padding(24)
        }
        .onChange(of: data.daily) { _, _ in selected = nil }
    }

    private func caption(picked: Slot?, weekly: Bool) -> String {
        if data.scans == 0 { return "W tym przedziale nikt nie zeskanował wybranych breloków." }
        if let picked { return "\(picked.title): \(Format.count(picked.value)) \(Format.scansWord(picked.value))" }
        return "Dotknij słupka, żeby zobaczyć \(weekly ? "tydzień" : "dzień")."
    }

    private func axisMarks(_ slots: [Slot]) -> [Int] {
        let last = slots.count - 1
        guard last >= 0 else { return [] }
        var marks: [Int] = []
        for mark in [0, last / 4, last / 2, 3 * last / 4, last] where !marks.contains(mark) {
            marks.append(mark)
        }
        return marks
    }
}

private struct WeekdaysCard: View {
    let data: DetailsResponse

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 0) {
                Text("Dni tygodnia")
                    .font(AppFont.labelLarge)
                    .mutedText()
                Text(data.peakWeekday.map { "Najwięcej skanów: \(Format.weekdayFull($0))." } ?? "")
                    .font(AppFont.bodyMedium)
                    .mutedText()
                    .padding(.top, 4)
                BarChart(
                    values: data.weekdays,
                    highlightIndex: data.peakWeekday,
                    showValues: true,
                    gap: 8,
                    description: "Wykres skanowań według dnia tygodnia, najwięcej: \(data.peakWeekday.map { Format.weekdayFull($0) } ?? "")",
                    barAreaHeight: 88
                )
                .padding(.top, 12)
                AxisLabels(labels: Format.weekdayShortLabels, spacing: 8, centered: true)
                    .padding(.top, 6)
            }
            .padding(24)
        }
    }
}

private struct HoursCard: View {
    let data: DetailsResponse
    @State private var selected: Int?

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 0) {
                Text("Pora dnia")
                    .font(AppFont.labelLarge)
                    .mutedText()
                Text(caption)
                    .font(AppFont.bodyMedium)
                    .foregroundStyle(selected != nil ? Palette.onBackground : Palette.onSurfaceVariant)
                    .frame(minHeight: 40, alignment: .topLeading)
                    .padding(.top, 4)
                BarChart(
                    values: data.hourly,
                    highlightIndex: data.peakHour,
                    showValues: false,
                    gap: 2,
                    description: "Wykres skanowań według godziny doby, najwięcej około \(data.peakHour.map { String($0) } ?? "-"):00",
                    barAreaHeight: 72,
                    selectedIndex: selected,
                    onSelect: { index in selected = selected == index ? nil : index }
                )
                .padding(.top, 12)
                AxisLabels(labels: ["0:00", "6:00", "12:00", "18:00"])
                    .padding(.top, 6)
            }
            .padding(24)
        }
        .onChange(of: data.hourly) { _, _ in selected = nil }
    }

    private var caption: String {
        if let picked = selected, data.hourly.indices.contains(picked) {
            let count = data.hourly[picked]
            return "\(Format.hourRange(picked)): \(Format.count(count)) \(Format.scansWord(count))"
        }
        if let peak = data.peakHour {
            return "Najczęściej około \(Format.hourRange(peak)). Dotknij słupka, żeby zobaczyć godzinę."
        }
        return ""
    }
}

private struct BrelokiRangeCard: View {
    let data: DetailsResponse
    let selected: Int?
    let onSelect: (Int?) -> Void

    var body: some View {
        let rows = data.breloki.sorted { lhs, rhs in
            lhs.scans != rhs.scans ? lhs.scans > rhs.scans : lhs.number < rhs.number
        }
        let total = rows.reduce(0) { $0 + $1.scans }
        let most = rows.map(\.scans).max() ?? 0
        let now = Date()
        GlassCard {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Breloki w przedziale")
                        .font(AppFont.labelLarge)
                        .mutedText()
                    Text(rows.isEmpty
                         ? "Do folderu nie przypisano jeszcze breloków."
                         : "Dotknij breloka, żeby zobaczyć statystyki tylko jego. Dotknij jeszcze raz, żeby wrócić do wszystkich.")
                        .font(AppFont.bodyMedium)
                        .mutedText()
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 8)
                ForEach(Array(rows.enumerated()), id: \.element.number) { index, brelok in
                    if index > 0 {
                        CardDivider().padding(.horizontal, 24)
                    }
                    let isSelected = selected == brelok.number
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 0) {
                                Text(Format.brelokTitle(label: brelok.label, number: brelok.number))
                                    .font(AppFont.titleSmall)
                                    .lineLimit(1)
                                Text(brelok.lastScanAtEpoch.map { "Ostatni skan: \(Format.lastScan(epochSeconds: $0, now: now))" } ?? "Jeszcze nie skanowany")
                                    .font(AppFont.bodySmall)
                                    .mutedText()
                                Text("ID \(Format.shortUid(brelok.uid))")
                                    .font(AppFont.bodySmall)
                                    .foregroundStyle(Palette.onSurfaceVariant.opacity(0.7))
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            VStack(alignment: .trailing, spacing: 0) {
                                Text(Format.count(brelok.scans))
                                    .font(AppFont.titleLarge)
                                    .foregroundStyle(Palette.accent)
                                Text(total > 0 ? "\(Int((Double(brelok.scans) * 100 / Double(total)).rounded()))%" : "0%")
                                    .font(AppFont.bodySmall)
                                    .mutedText()
                            }
                        }
                        ProgressBar(fraction: most > 0 ? Double(brelok.scans) / Double(most) : 0)
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(isSelected ? Color.white.opacity(0.12) : Color.clear)
                    .cardTap { onSelect(isSelected ? nil : brelok.number) }
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
            .padding(.vertical, 20)
        }
    }
}

private struct DayListCard: View {
    let data: DetailsResponse
    @State private var visible = 10

    var body: some View {
        let rows = Array(data.daily.filter { $0.count > 0 }.reversed())
        let most = max(rows.map(\.count).max() ?? 1, 1)
        GlassCard {
            VStack(alignment: .leading, spacing: 0) {
                Text("Dni ze skanami (\(rows.count))")
                    .font(AppFont.labelLarge)
                    .mutedText()
                Text("Od najnowszego. Dni bez skanów pominięto.")
                    .font(AppFont.bodySmall)
                    .mutedText()
                    .padding(.top, 4)
                    .padding(.bottom, 8)
                ForEach(rows.prefix(visible), id: \.date) { day in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(Format.dayLabel(day.date))
                                .font(AppFont.bodyMedium)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text("\(Format.count(day.count)) \(Format.scansWord(day.count))")
                                .font(AppFont.titleSmall)
                                .foregroundStyle(Palette.accent)
                        }
                        ProgressBar(fraction: Double(day.count) / Double(most))
                    }
                    .padding(.vertical, 8)
                }
                if rows.count > visible {
                    TextLinkButton(title: "Pokaż więcej (\(rows.count - visible))", color: Palette.accent) {
                        visible += 30
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(24)
        }
        .onChange(of: data.daily) { _, _ in visible = 10 }
    }
}

private struct CustomRangeSheet: View {
    let today: LocalDate
    let onCancel: () -> Void
    let onConfirm: (LocalDate, LocalDate) -> Void

    @State private var from: Date
    @State private var to: Date

    init(
        initialFrom: LocalDate?,
        initialTo: LocalDate?,
        today: LocalDate,
        onCancel: @escaping () -> Void,
        onConfirm: @escaping (LocalDate, LocalDate) -> Void
    ) {
        self.today = today
        self.onCancel = onCancel
        self.onConfirm = onConfirm
        let start = initialFrom ?? today.adding(days: -6)
        _from = State(initialValue: start.date)
        _to = State(initialValue: (initialTo ?? initialFrom ?? today).date)
    }

    private var oldest: Date { today.adding(days: -729).date }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("Od", selection: $from, in: oldest...today.date, displayedComponents: .date)
                    DatePicker("Do", selection: $to, in: min(from, today.date)...today.date, displayedComponents: .date)
                } footer: {
                    Text("Możesz wybrać dni z ostatnich 2 lat.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.background)
            .navigationTitle("Własny przedział")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Anuluj", action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Zastosuj") {
                        let start = LocalDate(date: from)
                        let end = LocalDate(date: to)
                        onConfirm(start, max(start, end))
                    }
                }
            }
            .onChange(of: from) { _, value in
                if to < value { to = value }
            }
        }
        .tint(Palette.accent)
        .environment(\.locale, Format.polish)
    }
}
