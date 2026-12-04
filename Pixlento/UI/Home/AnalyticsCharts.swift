import SwiftUI

private let barBright = LinearGradient(colors: [Color(hex: 0xFFD7B0), Color(hex: 0xF99A3C)], startPoint: .top, endPoint: .bottom)
private let barDim = LinearGradient(colors: [Color(argb: 0x8CFFD7B0), Color(argb: 0x8CF99A3C)], startPoint: .top, endPoint: .bottom)
private let barEmpty = LinearGradient(colors: [Color.white.opacity(0.18), Color.white.opacity(0.18)], startPoint: .top, endPoint: .bottom)

struct BarChart: View {
    let values: [Int]
    let highlightIndex: Int?
    let showValues: Bool
    let gap: CGFloat
    let description: String
    var barAreaHeight: CGFloat = 112
    var selectedIndex: Int? = nil
    var onSelect: ((Int) -> Void)? = nil

    var body: some View {
        if !values.isEmpty {
            chart
        }
    }

    private var chart: some View {
        let peak = max(values.max() ?? 0, 1)
        let valueRoom: CGFloat = showValues ? 18 : 0
        let bright = selectedIndex ?? highlightIndex
        return HStack(alignment: .bottom, spacing: gap) {
            ForEach(Array(values.enumerated()), id: \.offset) { index, value in
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    if showValues && value > 0 {
                        Text(Format.count(value))
                            .font(AppFont.labelSmall)
                            .mutedText()
                            .lineLimit(1)
                            .fixedSize()
                    }
                    UnevenRoundedRectangle(
                        topLeadingRadius: 6,
                        bottomLeadingRadius: 2,
                        bottomTrailingRadius: 2,
                        topTrailingRadius: 6,
                        style: .continuous
                    )
                    .fill(value == 0 ? barEmpty : (index == bright ? barBright : barDim))
                    .frame(height: barHeight(value, peak: peak))
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: barAreaHeight + valueRoom)
        .animation(.easeInOut(duration: 0.35), value: values)
        .animation(.easeInOut(duration: 0.2), value: selectedIndex)
        .overlay {
            if let onSelect {
                GeometryReader { geometry in
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture(coordinateSpace: .local) { location in
                            guard geometry.size.width > 0 else { return }
                            let index = Int(location.x / geometry.size.width * CGFloat(values.count))
                            onSelect(min(max(index, 0), values.count - 1))
                        }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(description)
    }

    private func barHeight(_ value: Int, peak: Int) -> CGFloat {
        if value == 0 { return 2 }
        return max(barAreaHeight * CGFloat(value) / CGFloat(peak), 6)
    }
}

struct FilterPill: View {
    let text: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(text)
                .font(AppFont.labelMedium)
                .foregroundStyle(selected ? Color.white : Palette.onSurfaceVariant)
                .lineLimit(1)
                .padding(.horizontal, 14)
                .frame(minHeight: 36)
                .background(Capsule().fill(Color.white.opacity(selected ? 0.22 : 0)))
                .overlay(Capsule().strokeBorder(Color.white.opacity(selected ? 0.55 : 0.25), lineWidth: 1))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}

struct DetailsHint: View {
    var body: some View {
        HStack(spacing: 2) {
            Text("Szczegóły")
                .font(AppFont.labelMedium)
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
        }
        .foregroundStyle(Palette.accent)
    }
}

struct StatTile: View {
    let label: String
    let value: String
    var sub: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(label)
                .font(AppFont.bodySmall)
                .mutedText()
            Text(value)
                .font(AppFont.titleMedium)
                .lineLimit(2)
            if let sub {
                Text(sub)
                    .font(AppFont.bodySmall)
                    .mutedText()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct AxisLabels: View {
    let labels: [String]
    var spacing: CGFloat = 0
    var centered = false

    var body: some View {
        HStack(spacing: spacing) {
            ForEach(Array(labels.enumerated()), id: \.offset) { _, label in
                Text(label)
                    .font(AppFont.labelSmall)
                    .mutedText()
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: centered ? .center : .leading)
            }
        }
    }
}

struct SpreadAxisLabels: View {
    let labels: [String]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(labels.enumerated()), id: \.offset) { index, label in
                if index > 0 { Spacer(minLength: 4) }
                Text(label)
                    .font(AppFont.labelSmall)
                    .mutedText()
                    .lineLimit(1)
            }
        }
    }
}
