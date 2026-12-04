import Foundation

struct AccessRevokedError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

struct FriendlyError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

struct PurchaseError: LocalizedError {
    enum Kind {
        case pending
        case rejected
        case retry
    }

    let kind: Kind
    let message: String
    var errorDescription: String? { message }
}

@MainActor
final class FolderRepository {
    private let api: ApiClient
    private let cache: FolderCache

    init(api: ApiClient, cache: FolderCache) {
        self.api = api
        self.cache = cache
    }

    func redeemCode(_ code: String) async throws -> FolderEntity {
        do {
            let entity = try await api.validateCode(ValidateCodeRequest(code: code)).toEntity()
            cache.upsert(entity)
            return entity
        } catch {
            throw Self.friendly(error)
        }
    }

    func refresh(code: String) async throws -> FolderEntity {
        do {
            let entity = try await api.validateCode(ValidateCodeRequest(code: code)).toEntity()
            cache.updateIfPresent(entity)
            return entity
        } catch ApiFailure.http(let status, let detail) where status == 403 || status == 404 {
            cache.clear()
            let message = status == 403
                ? Self.friendlyMessage(ApiFailure.http(status: status, detail: detail))
                : "Ten kod folderu nie jest już aktywny"
            throw AccessRevokedError(message: message)
        } catch {
            throw Self.friendly(error)
        }
    }

    func analytics(code: String, timeZone: String) async throws -> AnalyticsResponse {
        do {
            return try await api.analytics(AnalyticsRequest(code: code, timeZone: timeZone))
        } catch {
            throw Self.friendly(error)
        }
    }

    func details(
        code: String,
        timeZone: String,
        dateFrom: String?,
        dateTo: String?,
        brelokNumber: Int?
    ) async throws -> DetailsResponse {
        do {
            return try await api.details(
                DetailsRequest(code: code, timeZone: timeZone, dateFrom: dateFrom, dateTo: dateTo, brelokNumber: brelokNumber)
            )
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw FriendlyError(message: Self.detailsMessage(error))
        }
    }

    func verifyApplePurchase(code: String, productId: String, transactionId: String, signedTransaction: String) async throws -> FolderEntity {
        do {
            let entity = try await api.verifyApplePurchase(
                VerifyApplePurchaseRequest(
                    code: code,
                    productId: productId,
                    transactionId: transactionId,
                    signedTransaction: signedTransaction
                )
            ).toEntity()
            cache.updateIfPresent(entity)
            return entity
        } catch {
            throw Self.purchaseError(error)
        }
    }

    func packages() async throws -> [PackageDto] {
        do {
            return try await api.packages()
        } catch {
            throw Self.friendly(error)
        }
    }

    func signOut() {
        cache.clear()
    }

    private static func friendly(_ error: Error) -> Error {
        if error is CancellationError || error is AccessRevokedError { return error }
        return FriendlyError(message: friendlyMessage(error))
    }

    private static func purchaseError(_ error: Error) -> PurchaseError {
        guard case let ApiFailure.http(status, detail) = error else {
            return PurchaseError(kind: .retry, message: friendlyMessage(error))
        }
        switch (status, detail) {
        case (409, "pending"):
            return PurchaseError(kind: .pending, message: "Płatność oczekuje na potwierdzenie.")
        case (409, "taken"):
            return PurchaseError(kind: .rejected, message: "Ten zakup został już wykorzystany w innym folderze.")
        case (404, "unknown_product"):
            return PurchaseError(kind: .rejected, message: "Ten pakiet nie jest już dostępny.")
        case (400, _):
            return PurchaseError(
                kind: .rejected,
                message: "App Store nie potwierdził tego zakupu. Jeśli płatność została pobrana, skontaktuj się ze sprzedawcą."
            )
        case (403, _), (404, _):
            return PurchaseError(kind: .rejected, message: friendlyMessage(error))
        default:
            return PurchaseError(kind: .retry, message: friendlyMessage(error))
        }
    }

    private static func detailsMessage(_ error: Error) -> String {
        guard case let ApiFailure.http(status, detail) = error else { return friendlyMessage(error) }
        switch (status, detail) {
        case (400, "range_too_long"):
            return "Wybrany przedział jest za długi. Maksymalnie 2 lata."
        case (400, _):
            return "Wybrany przedział jest nieprawidłowy. Zmień daty i spróbuj ponownie."
        case (404, "unknown_brelok"):
            return "Nie ma już takiego breloka w folderze. Odśwież widok."
        default:
            return friendlyMessage(error)
        }
    }

    static func friendlyMessage(_ error: Error) -> String {
        switch error {
        case ApiFailure.http(404, _):
            return "Nieprawidłowy kod folderu"
        case ApiFailure.http(403, _):
            return "Ten folder jest zablokowany — skontaktuj się ze sprzedawcą"
        case ApiFailure.http(429, _):
            return "Zbyt wiele prób. Odczekaj kilka minut i spróbuj ponownie."
        case let ApiFailure.http(status, _):
            return "Błąd serwera (\(status))"
        case ApiFailure.network:
            return "Brak połączenia z serwerem. Sprawdź internet i spróbuj ponownie."
        default:
            return "Coś poszło nie tak, spróbuj ponownie"
        }
    }
}

private extension FolderResponse {
    func toEntity() -> FolderEntity {
        FolderEntity(
            code: code,
            brelokCount: brelokCount,
            scanCount: scanCount,
            packageName: packageName,
            daysRemaining: daysRemaining,
            subscriptionActive: subscriptionActive,
            lastSyncedAt: Date()
        )
    }
}
