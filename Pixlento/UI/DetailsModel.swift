import Foundation

enum RangePreset: CaseIterable, Hashable {
    case today
    case week
    case twoWeeks
    case month
    case quarter
    case year
    case all
    case custom

    var label: String {
        switch self {
        case .today: return "Dziś"
        case .week: return "7 dni"
        case .twoWeeks: return "14 dni"
        case .month: return "30 dni"
        case .quarter: return "90 dni"
        case .year: return "Rok"
        case .all: return "Cały okres"
        case .custom: return "Własny"
        }
    }

    var days: Int? {
        switch self {
        case .today: return 1
        case .week: return 7
        case .twoWeeks: return 14
        case .month: return 30
        case .quarter: return 90
        case .year: return 365
        case .all, .custom: return nil
        }
    }
}

enum DetailsSection: Hashable {
    case summary
    case days
    case hours
    case breloki
}

struct DetailsQuery: Equatable {
    var preset: RangePreset = .month
    var customFrom: LocalDate?
    var customTo: LocalDate?
    var brelokNumber: Int?

    func dates(today: LocalDate) -> (from: LocalDate?, to: LocalDate) {
        switch preset {
        case .all:
            return (nil, today)
        case .custom:
            let from = customFrom ?? today
            return (from, customTo ?? customFrom ?? today)
        default:
            return (today.adding(days: -((preset.days ?? 1) - 1)), today)
        }
    }
}

struct DetailsUi: Equatable {
    var open = false
    var section: DetailsSection = .summary
    var query = DetailsQuery()
    var data: DetailsResponse?
    var loading = false
    var error: String?
}
