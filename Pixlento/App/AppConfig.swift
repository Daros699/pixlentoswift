import Foundation

enum AppConfig {
    static let apiBaseURL: URL = {
        let raw = (Bundle.main.object(forInfoDictionaryKey: "API_BASE_URL") as? String ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let normalized = raw.hasSuffix("/") ? raw : raw + "/"
        guard !raw.isEmpty, let url = URL(string: normalized) else {
            return URL(string: "http://localhost:8000/")!
        }
        return url
    }()
}
