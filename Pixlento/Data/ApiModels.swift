import Foundation

struct FolderResponse: Codable, Equatable {
    let code: String
    let brelokCount: Int
    let scanCount: Int
    let packageName: String
    let daysRemaining: Int
    let subscriptionActive: Bool
}

struct PackageDto: Codable, Equatable, Identifiable {
    let id: String
    let name: String
    let durationMonths: Int
    let priceCents: Int
    let description: String?
    let features: [String]?
    let productId: String?
}

struct ValidateCodeRequest: Encodable {
    let code: String
}

struct AnalyticsRequest: Encodable {
    let code: String
    let timeZone: String
}

struct DayCount: Codable, Equatable, Hashable {
    let date: String
    let count: Int
}

struct DetailsRequest: Encodable {
    let code: String
    let timeZone: String
    let dateFrom: String?
    let dateTo: String?
    let brelokNumber: Int?
}

struct BrelokRangeStats: Codable, Equatable, Identifiable {
    let number: Int
    let label: String
    let uid: String
    let scans: Int
    let lastScanAtEpoch: Int64?
    let addedAtEpoch: Int64

    var id: Int { number }
}

struct DetailsResponse: Codable, Equatable {
    let dateFrom: String
    let dateTo: String
    let days: Int
    let scans: Int
    let scansPrev: Int?
    let avgPerDay: Double
    let activeDays: Int
    let bestDay: DayCount?
    let peakHour: Int?
    let peakWeekday: Int?
    let scansEver: Int
    let firstScanAtEpoch: Int64?
    let lastScanAtEpoch: Int64?
    let daily: [DayCount]
    let hourly: [Int]
    let weekdays: [Int]
    let selectedBrelokNumber: Int?
    let breloki: [BrelokRangeStats]
}

struct BrelokStats: Codable, Equatable, Identifiable {
    let number: Int
    let label: String
    let uid: String
    let scansTotal: Int
    let scans7Days: Int
    let lastScanAtEpoch: Int64?
    let addedAtEpoch: Int64

    var id: Int { number }
}

struct AnalyticsResponse: Codable, Equatable {
    let scansTotal: Int
    let scansToday: Int
    let scans7Days: Int
    let scansPrev7Days: Int
    let scans30Days: Int
    let lastScanAtEpoch: Int64?
    let daily: [DayCount]
    let hourly: [Int]
    let breloki: [BrelokStats]
}

struct VerifyApplePurchaseRequest: Encodable {
    let code: String
    let productId: String
    let transactionId: String
    let signedTransaction: String
}

struct ApiErrorBody: Decodable {
    let detail: String?
}
