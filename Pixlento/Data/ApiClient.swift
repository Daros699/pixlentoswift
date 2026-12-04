import Foundation

enum ApiFailure: Error {
    case http(status: Int, detail: String?)
    case network
    case decoding
}

final class ApiClient {
    private let baseURL: URL
    private let session: URLSession
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(baseURL: URL = AppConfig.apiBaseURL) {
        self.baseURL = baseURL
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 20
        configuration.timeoutIntervalForResource = 40
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.waitsForConnectivity = false
        session = URLSession(configuration: configuration, delegate: NoRedirectDelegate(), delegateQueue: nil)
    }

    func validateCode(_ request: ValidateCodeRequest) async throws -> FolderResponse {
        try await post("folders/validate", body: request)
    }

    func analytics(_ request: AnalyticsRequest) async throws -> AnalyticsResponse {
        try await post("folders/analytics", body: request)
    }

    func details(_ request: DetailsRequest) async throws -> DetailsResponse {
        try await post("folders/analytics/details", body: request)
    }

    func verifyApplePurchase(_ request: VerifyApplePurchaseRequest) async throws -> FolderResponse {
        try await post("purchases/apple/verify", body: request)
    }

    func packages() async throws -> [PackageDto] {
        var request = URLRequest(url: baseURL.appendingPathComponent("packages"))
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return try await send(request)
    }

    private func post<Body: Encodable, Response: Decodable>(_ path: String, body: Body) async throws -> Response {
        var request = URLRequest(url: baseURL.appendingPathComponent(path))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.httpBody = try encoder.encode(body)
        return try await send(request)
    }

    private func send<Response: Decodable>(_ request: URLRequest) async throws -> Response {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw ApiFailure.network
        }
        guard let http = response as? HTTPURLResponse else { throw ApiFailure.network }
        guard (200..<300).contains(http.statusCode) else {
            let detail = (try? decoder.decode(ApiErrorBody.self, from: data))?.detail
            throw ApiFailure.http(status: http.statusCode, detail: detail)
        }
        do {
            return try decoder.decode(Response.self, from: data)
        } catch {
            throw ApiFailure.decoding
        }
    }
}

private final class NoRedirectDelegate: NSObject, URLSessionTaskDelegate {
    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        completionHandler: @escaping (URLRequest?) -> Void
    ) {
        completionHandler(nil)
    }
}
