import Foundation
import Observation

enum AppDestination: Equatable {
    case loading
    case onboarding(dismissible: Bool)
    case codeEntry
    case home(FolderEntity)

    var key: String {
        switch self {
        case .loading: return "loading"
        case .onboarding: return "onboarding"
        case .codeEntry: return "code"
        case .home: return "home"
        }
    }
}

enum CodeEntryState: Equatable {
    case idle
    case loading
    case error(String)
}

enum StoreState: Equatable {
    case loading
    case unavailable
    case ready([String: StoreProduct])
}

enum PackagesState: Equatable {
    case loading
    case error(String)
    case ready([PackageDto], store: StoreState)
}

struct AnalyticsUi: Equatable {
    var code: String?
    var data: AnalyticsResponse?
    var loading = false
    var error: String?
}

struct UserMessage: Identifiable, Equatable {
    let id = UUID()
    let text: String
    var actionLabel: String?
    var action: (() -> Void)?

    static func == (lhs: UserMessage, rhs: UserMessage) -> Bool {
        lhs.id == rhs.id
    }
}

@MainActor
@Observable
final class AppModel {
    private static let staleAfter: TimeInterval = 30
    private static let pendingMessage = "Płatność oczekuje na potwierdzenie. Pakiet pojawi się po jej zakończeniu."

    private(set) var codeEntryState: CodeEntryState = .idle
    private(set) var packagesState: PackagesState = .loading
    private(set) var isRefreshing = false
    private(set) var analytics = AnalyticsUi()
    private(set) var details = DetailsUi()
    private(set) var purchaseBusy = false
    private(set) var messages: [UserMessage] = []

    private var onboardingRequested = false

    @ObservationIgnored private let repository: FolderRepository
    @ObservationIgnored private let cache: FolderCache
    @ObservationIgnored private let preferences: AppPreferences
    @ObservationIgnored private let store: StoreManager
    @ObservationIgnored private var analyticsFetching = false
    @ObservationIgnored private var detailsTask: Task<Void, Never>?
    @ObservationIgnored private var purchaseChain: Task<Void, Never>?
    @ObservationIgnored private var handledTransactions: Set<String> = []

    init() {
        let cache = FolderCache()
        self.cache = cache
        self.preferences = AppPreferences()
        self.repository = FolderRepository(api: ApiClient(), cache: cache)
        self.store = StoreManager()
        store.onTransactionUpdate = { [weak self] transaction in
            await self?.handleUpdatedTransaction(transaction)
        }
        store.start()
    }

    var destination: AppDestination {
        if !preferences.onboardingCompleted { return .onboarding(dismissible: false) }
        if onboardingRequested { return .onboarding(dismissible: true) }
        guard let folder = cache.folder else { return .codeEntry }
        return .home(folder)
    }

    private var currentFolder: FolderEntity? {
        if case .home(let folder) = destination { return folder }
        return nil
    }

    func post(_ message: UserMessage) {
        messages.append(message)
    }

    func dismissMessage(_ message: UserMessage) {
        messages.removeAll { $0.id == message.id }
    }

    func completeOnboarding() {
        preferences.setOnboardingCompleted()
        onboardingRequested = false
    }

    func showOnboarding() {
        onboardingRequested = true
    }

    func submitCode(_ code: String) {
        if codeEntryState == .loading { return }
        codeEntryState = .loading
        Task {
            do {
                _ = try await repository.redeemCode(code)
                codeEntryState = .idle
            } catch {
                codeEntryState = .error(error.localizedDescription.isEmpty ? "Nie udało się połączyć" : error.localizedDescription)
            }
        }
    }

    func clearCodeError() {
        if case .error = codeEntryState { codeEntryState = .idle }
    }

    func onHomeAppear() {
        refreshIfStale()
        loadAnalytics()
        recoverPurchases()
    }

    func onBecameActive() {
        guard currentFolder != nil else { return }
        refreshIfStale()
        recoverPurchases()
    }

    func refreshIfStale() {
        guard let folder = currentFolder else { return }
        if Date().timeIntervalSince(folder.lastSyncedAt) > Self.staleAfter {
            triggerRefresh()
        }
    }

    func triggerRefresh() {
        Task { await refresh() }
    }

    func refresh() async {
        guard let folder = currentFolder, !isRefreshing else { return }
        isRefreshing = true
        let analyticsTask = Task { await self.fetchAnalytics(code: folder.code) }
        do {
            _ = try await repository.refresh(code: folder.code)
        } catch let error as AccessRevokedError {
            closeDetails()
            analytics = AnalyticsUi()
            codeEntryState = .error(error.message)
        } catch {
            post(UserMessage(
                text: "Nie udało się odświeżyć. Widzisz ostatnio zapisane dane.",
                actionLabel: "Ponów",
                action: { [weak self] in self?.triggerRefresh() }
            ))
        }
        await analyticsTask.value
        isRefreshing = false
    }

    func loadAnalytics(force: Bool = false) {
        guard let folder = currentFolder else { return }
        if !force && analytics.code == folder.code && analytics.data != nil { return }
        Task { await fetchAnalytics(code: folder.code) }
    }

    private func fetchAnalytics(code: String) async {
        if analyticsFetching { return }
        analyticsFetching = true
        defer { analyticsFetching = false }
        if analytics.code == code {
            analytics.loading = true
            analytics.error = nil
        } else {
            analytics = AnalyticsUi(code: code, loading: true)
        }
        do {
            let data = try await repository.analytics(code: code, timeZone: TimeZone.current.identifier)
            if currentFolder?.code == code {
                analytics = AnalyticsUi(code: code, data: data)
            }
        } catch {
            if currentFolder?.code == code {
                analytics.loading = false
                analytics.error = error.localizedDescription.isEmpty ? "Nie udało się pobrać analityki." : error.localizedDescription
            }
        }
    }

    func openDetails(section: DetailsSection, preset: RangePreset = .month, brelokNumber: Int? = nil) {
        details = DetailsUi(open: true, section: section, query: DetailsQuery(preset: preset, brelokNumber: brelokNumber))
        loadDetails()
    }

    func closeDetails() {
        detailsTask?.cancel()
        detailsTask = nil
        details = DetailsUi()
    }

    func setDetailsPreset(_ preset: RangePreset) {
        changeQuery { $0.preset = preset }
    }

    func setDetailsCustomRange(from: LocalDate, to: LocalDate) {
        changeQuery {
            $0.preset = .custom
            $0.customFrom = from
            $0.customTo = to
        }
    }

    func setDetailsBrelok(_ number: Int?) {
        changeQuery { $0.brelokNumber = number }
    }

    private func changeQuery(_ change: (inout DetailsQuery) -> Void) {
        var updated = details.query
        change(&updated)
        guard details.open, updated != details.query else { return }
        details.query = updated
        loadDetails()
    }

    func loadDetails() {
        guard let folder = currentFolder else { return }
        let query = details.query
        detailsTask?.cancel()
        details.loading = true
        details.error = nil
        detailsTask = Task {
            let range = query.dates(today: LocalDate.today())
            do {
                let data = try await repository.details(
                    code: folder.code,
                    timeZone: TimeZone.current.identifier,
                    dateFrom: range.from?.iso,
                    dateTo: range.to.iso,
                    brelokNumber: query.brelokNumber
                )
                guard !Task.isCancelled, details.query == query else { return }
                details.data = data
                details.loading = false
            } catch {
                guard !Task.isCancelled, !(error is CancellationError), details.query == query else { return }
                details.loading = false
                details.error = error.localizedDescription.isEmpty ? "Nie udało się pobrać szczegółów." : error.localizedDescription
            }
        }
    }

    func loadPackages(force: Bool = false) {
        if !force, case .ready = packagesState { return }
        packagesState = .loading
        Task {
            do {
                let packages = try await repository.packages()
                packagesState = .ready(packages, store: .loading)
                let products = await store.loadProducts(packages.compactMap(\.productId))
                if case .ready(let current, _) = packagesState, current == packages {
                    packagesState = .ready(packages, store: products.isEmpty ? .unavailable : .ready(products))
                }
            } catch {
                packagesState = .error(error.localizedDescription.isEmpty ? "Spróbuj ponownie za chwilę." : error.localizedDescription)
            }
        }
    }

    func startCheckout(_ pkg: PackageDto) {
        guard let folder = currentFolder, let productId = pkg.productId, !purchaseBusy else { return }
        purchaseBusy = true
        Task {
            let outcome = await store.purchase(productId: productId, accountToken: StoreManager.accountToken(for: folder.code))
            switch outcome {
            case .purchased(let transaction):
                await handlePurchase(transaction, recovered: false)
                purchaseBusy = false
            case .pending:
                purchaseBusy = false
                post(UserMessage(text: Self.pendingMessage))
            case .canceled:
                purchaseBusy = false
            case .failed(let message):
                purchaseBusy = false
                post(UserMessage(text: message))
            }
        }
    }

    private func recoverPurchases() {
        guard let folder = currentFolder else { return }
        let token = StoreManager.accountToken(for: folder.code)
        Task {
            for transaction in await store.unfinishedTransactions() where transaction.appAccountToken == token {
                await handlePurchase(transaction, recovered: true)
            }
        }
    }

    private func handleUpdatedTransaction(_ transaction: StoreTransaction) async {
        guard let folder = currentFolder,
              transaction.appAccountToken == StoreManager.accountToken(for: folder.code) else { return }
        await handlePurchase(transaction, recovered: true)
    }

    private func handlePurchase(_ transaction: StoreTransaction, recovered: Bool) async {
        let previous = purchaseChain
        let task = Task {
            await previous?.value
            await self.processPurchase(transaction, recovered: recovered)
        }
        purchaseChain = task
        await task.value
    }

    private func processPurchase(_ transaction: StoreTransaction, recovered: Bool) async {
        guard let folder = currentFolder else { return }
        if handledTransactions.contains(transaction.id) {
            await store.finish(transaction)
            return
        }
        purchaseBusy = true
        defer { purchaseBusy = false }
        do {
            let updated = try await repository.verifyApplePurchase(
                code: folder.code,
                productId: transaction.productId,
                transactionId: transaction.id,
                signedTransaction: transaction.signedTransaction
            )
            handledTransactions.insert(transaction.id)
            await store.finish(transaction)
            let extended = updated.daysRemaining > folder.daysRemaining || (updated.subscriptionActive && !folder.subscriptionActive)
            if !recovered {
                post(UserMessage(text: "Pakiet przedłużony. Dziękujemy!"))
            } else if extended {
                post(UserMessage(text: "Odzyskaliśmy Twój zakup: pakiet został przedłużony."))
            }
        } catch {
            if !recovered { reportPurchaseFailure(error, transaction: transaction) }
        }
    }

    private func reportPurchaseFailure(_ error: Error, transaction: StoreTransaction) {
        let failure = error as? PurchaseError
        switch failure?.kind {
        case .pending:
            post(UserMessage(text: Self.pendingMessage))
        case .rejected:
            post(UserMessage(text: failure?.message ?? "Nie udało się zatwierdzić zakupu."))
        default:
            post(UserMessage(
                text: "Nie udało się potwierdzić zakupu. Nie zostaniesz obciążony drugi raz, spróbujemy też przy następnym uruchomieniu.",
                actionLabel: "Ponów",
                action: { [weak self] in
                    Task { await self?.handlePurchase(transaction, recovered: false) }
                }
            ))
        }
    }

    func signOut() {
        repository.signOut()
        closeDetails()
        analytics = AnalyticsUi()
        codeEntryState = .idle
        packagesState = .loading
    }
}
