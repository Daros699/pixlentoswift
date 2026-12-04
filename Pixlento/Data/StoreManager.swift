import CryptoKit
import Foundation
import StoreKit

struct StoreProduct: Equatable {
    let productId: String
    let displayPrice: String
    let price: Decimal
    let currencyCode: String
}

struct StoreTransaction {
    let id: String
    let productId: String
    let signedTransaction: String
    let appAccountToken: UUID?
    let transaction: Transaction
}

enum PurchaseOutcome {
    case purchased(StoreTransaction)
    case pending
    case canceled
    case failed(String)
}

@MainActor
final class StoreManager {
    private static let unavailableMessage = "App Store jest teraz niedostępny. Spróbuj za chwilę."
    private static let productUnavailableMessage = "Ten pakiet nie jest teraz dostępny w sklepie."

    private var products: [String: Product] = [:]
    private var updatesTask: Task<Void, Never>?

    var onTransactionUpdate: ((StoreTransaction) async -> Void)?

    func start() {
        guard updatesTask == nil else { return }
        updatesTask = Task { [weak self] in
            for await result in Transaction.updates {
                guard let self, let transaction = Self.storeTransaction(from: result) else { continue }
                await self.onTransactionUpdate?(transaction)
            }
        }
    }

    func stop() {
        updatesTask?.cancel()
        updatesTask = nil
    }

    static func accountToken(for folderCode: String) -> UUID {
        var bytes = Array(SHA256.hash(data: Data("nfctag:\(folderCode)".utf8)).prefix(16))
        bytes[6] = (bytes[6] & 0x0F) | 0x50
        bytes[8] = (bytes[8] & 0x3F) | 0x80
        return UUID(uuid: (
            bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
            bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]
        ))
    }

    func loadProducts(_ productIds: [String]) async -> [String: StoreProduct] {
        guard !productIds.isEmpty else { return [:] }
        guard let loaded = try? await Product.products(for: Set(productIds)) else { return [:] }
        var result: [String: StoreProduct] = [:]
        for product in loaded {
            products[product.id] = product
            result[product.id] = StoreProduct(
                productId: product.id,
                displayPrice: product.displayPrice,
                price: product.price,
                currencyCode: product.priceFormatStyle.currencyCode
            )
        }
        return result
    }

    func purchase(productId: String, accountToken: UUID) async -> PurchaseOutcome {
        guard let product = products[productId] else { return .failed(Self.productUnavailableMessage) }
        do {
            let result = try await product.purchase(options: [.appAccountToken(accountToken)])
            switch result {
            case .success(let verification):
                guard let transaction = Self.storeTransaction(from: verification) else {
                    return .failed("Nie udało się potwierdzić zakupu w App Store. Spróbuj ponownie.")
                }
                return .purchased(transaction)
            case .pending:
                return .pending
            case .userCancelled:
                return .canceled
            @unknown default:
                return .failed("Nie udało się rozpocząć płatności. Spróbuj ponownie.")
            }
        } catch {
            return Self.outcome(for: error)
        }
    }

    func unfinishedTransactions() async -> [StoreTransaction] {
        var result: [StoreTransaction] = []
        for await verification in Transaction.unfinished {
            if let transaction = Self.storeTransaction(from: verification) {
                result.append(transaction)
            }
        }
        return result
    }

    func finish(_ transaction: StoreTransaction) async {
        await transaction.transaction.finish()
    }

    private static func storeTransaction(from verification: VerificationResult<Transaction>) -> StoreTransaction? {
        guard case .verified(let transaction) = verification else { return nil }
        guard transaction.revocationDate == nil else { return nil }
        return StoreTransaction(
            id: String(transaction.id),
            productId: transaction.productID,
            signedTransaction: verification.jwsRepresentation,
            appAccountToken: transaction.appAccountToken,
            transaction: transaction
        )
    }

    private static func outcome(for error: Error) -> PurchaseOutcome {
        if let storeError = error as? StoreKitError {
            switch storeError {
            case .userCancelled:
                return .canceled
            case .networkError, .systemError:
                return .failed(unavailableMessage)
            case .notAvailableInStorefront:
                return .failed(productUnavailableMessage)
            case .notEntitled:
                return .failed("Zakupy nie są poprawnie skonfigurowane w tej wersji aplikacji.")
            default:
                return .failed("Nie udało się rozpocząć płatności. Spróbuj ponownie.")
            }
        }
        if let purchaseError = error as? Product.PurchaseError {
            switch purchaseError {
            case .productUnavailable:
                return .failed(productUnavailableMessage)
            case .purchaseNotAllowed:
                return .failed("Zakupy są zablokowane na tym urządzeniu.")
            default:
                return .failed("Nie udało się rozpocząć płatności. Spróbuj ponownie.")
            }
        }
        return .failed("Nie udało się rozpocząć płatności. Spróbuj ponownie.")
    }
}
