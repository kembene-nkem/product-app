//
//  ProductListViewModel.swift
//  IBITest
//

import Foundation
import Combine
import CoreData

class ProductListViewModel: NSObject, ObservableObject {

    // MARK: - Published outputs

    @Published private(set) var displayedProducts: [ProductSnapshot] = []
    @Published var filterOptions = ProductFilterOptions()
    @Published var searchQuery: String = ""
    @Published private(set) var isLoading = false
    @Published private(set) var isLoadingMore = false
    @Published private(set) var isSyncing = false
    @Published private(set) var errorMessage: String?
    var hasLocalChanges: Bool {
        let (dirtyIds, deletedIds) = repository.syncCandidateIds()
        let allIds = Set(dirtyIds + deletedIds)
        return !allIds.isEmpty
    }

    // MARK: - Core Data

    private var resultController: NSFetchedResultsController<ProductItem>!
    let repository: ProductRepository
    private let storage: SimpleStorage

    // MARK: - Pagination

    /// Total items reported by the remote API, persisted across restarts.
    private var totalItems: Int {
        get { storage.getInteger(key: "com.ibitest.products.totalItems") }
        set { storage.put(key: "com.ibitest.products.totalItems", data: newValue) }
    }

    /// Index of the next page to request. Persisted so downloads resume from the
    /// correct offset after an app restart rather than re-fetching from page 0.
    private var nextPageToFetch: Int {
        get { storage.getInteger(key: "com.ibitest.products.nextPage") }
        set { storage.put(key: "com.ibitest.products.nextPage", data: newValue) }
    }

    /// Page size for each fetch request from the network
    private let pageSize = 20
    /// Network adapter to fetch product
    private let service: ProductService
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Derived

    /// Uses the remote-only DB count so locally-created products don't skew pagination.
    var hasMoreRemoteItem: Bool { repository.storedRemoteProductCount() < totalItems }

    var isInSearchMode: Bool {
        !searchQuery.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var availableCategories: [String] { repository.fetchDistinctCategories() }

    /// True when Core Data has products but the current predicate returns nothing.
    var isFilteredEmpty: Bool {
        totalItems > 0 && !isLoading && displayedProducts.isEmpty
    }

    // MARK: - Init

    init(
        service: ProductService,
        repository: ProductRepository,
        storage: SimpleStorage = UserDefaults.standard
    ) {
        self.service = service
        self.repository = repository
        self.storage = storage
        super.init()
        setupFRC()
        setupObservation()
    }

    // MARK: - FRC Setup

    @MainActor
    private func setupFRC() {
        resultController = repository.makeFetchedResultsController()
        resultController.delegate = self
        try? resultController.performFetch()
        displayedProducts = (resultController.fetchedObjects ?? []).map(ProductSnapshot.init)
    }

    /// Rebuilds the FRC predicate and sort descriptors from the provided state data or falls back to the current state,
    /// then re-performs the fetch. SQLite does the heavy lifting.
    @MainActor
    private func updateFetchRequest(filter: ProductFilterOptions?, search: String?) {
        resultController.fetchRequest.predicate = buildPredicate(filter: filter, search: search)
        resultController.fetchRequest.sortDescriptors = buildSortDescriptors(filter: filter)
        try? resultController.performFetch()
        displayedProducts = (resultController.fetchedObjects ?? []).map(ProductSnapshot.init)
    }

    // MARK: - Reactivity
    /// setup observation that reacts to searchQuery or filterOptions change
    private func setupObservation() {
        // Debounce search so we don't re-query SQLite on every keystroke.
        $searchQuery
            .debounce(for: .milliseconds(200), scheduler: DispatchQueue.main)
            .dropFirst()
            .removeDuplicates()
            .sink { [weak self] val in
                self?.updateFetchRequest(filter: nil, search: val)
            }
            .store(in: &cancellables)

        $filterOptions
            .dropFirst()
            .sink { [weak self] val in
                self?.updateFetchRequest(filter: val, search: nil)
            }
            .store(in: &cancellables)
    }

    // MARK: - Predicate Builder

    private func buildPredicate(filter: ProductFilterOptions?, search: String?) -> NSPredicate? {
        let filterOptions = filter ?? self.filterOptions
        var parts: [NSPredicate] = []

        let term = (search ?? searchQuery).trimmingCharacters(in: .whitespaces)
        if !term.isEmpty {
            parts.append(NSPredicate(
                format: "title CONTAINS[cd] %@ OR brand CONTAINS[cd] %@ OR category CONTAINS[cd] %@ OR productDescription CONTAINS[cd] %@",
                term, term, term, term
            ))
        }

        if let cat = filterOptions.selectedCategory {
            parts.append(NSPredicate(format: "category == %@", cat))
        }

        if filterOptions.minRating > 0 {
            parts.append(NSPredicate(format: "rating >= %lf", filterOptions.minRating))
        }

        if filterOptions.showFavouritesOnly {
            parts.append(NSPredicate(format: "isFavorited == YES"))
        }

        return parts.isEmpty ? nil : NSCompoundPredicate(andPredicateWithSubpredicates: parts)
    }

    // MARK: - Sort Descriptor Builder

    private func buildSortDescriptors(filter: ProductFilterOptions?) -> [NSSortDescriptor] {
        let sort = filter?.sortOrder ?? filterOptions.sortOrder
        switch sort {
        case .default:
            return [NSSortDescriptor(keyPath: \ProductItem.remoteId,  ascending: true)]
        case .priceLowHigh:
            return [NSSortDescriptor(keyPath: \ProductItem.price,     ascending: true)]
        case .priceHighLow:
            return [NSSortDescriptor(keyPath: \ProductItem.price,     ascending: false)]
        case .ratingHighLow:
            return [NSSortDescriptor(keyPath: \ProductItem.rating,    ascending: false)]
        case .ratingLowHigh:
            return [NSSortDescriptor(keyPath: \ProductItem.rating,    ascending: true)]
        case .titleAZ:
            return [NSSortDescriptor(keyPath: \ProductItem.title,     ascending: true)]
        case .titleZA:
            return [NSSortDescriptor(keyPath: \ProductItem.title,     ascending: false)]
        }
    }
    
    // MARK: - Network → Core Data

    func loadProducts() async {
        guard !isLoading else { return }
        // Skip if every remote page has already been downloaded. `totalItems == 0`
        // passes through on first launch before we know the server total.
        guard hasMoreRemoteItem || totalItems == 0 else { return }
        isLoading = true
        errorMessage = nil
        do {
            let result: ProductListDTO = try await service.fetchProducts(limit: pageSize, page: nextPageToFetch)
            totalItems = result.total
            nextPageToFetch += 1
            await repository.sync(from: result.products)
        } catch {
            if displayedProducts.isEmpty {
                errorMessage = error.localizedDescription
            }
        }
        isLoading = false
    }

    /// Fetches the latest remote state for all sync candidates and writes it to the database.
    /// The FRC delegate propagates any resulting Core Data changes to the UI automatically.
    func syncWithRemote() async {
        guard !isSyncing, !isLoading, !isLoadingMore else { return }
        isSyncing = true

        let (dirtyIds, deletedIds) = repository.syncCandidateIds()
        let allIds = Set(dirtyIds + deletedIds)

        let service = service
        let repository = repository
        await withTaskGroup(of: Void.self) { group in
            for id in allIds {
                group.addTask {
                    guard let dto = try? await service.getProductDetails(id: id) else { return }
                    await repository.applyFetchedProduct(dto: dto)
                }
            }
        }

        isSyncing = false
    }

    func delete(at indexSet: IndexSet) {
        for index in indexSet {
            let snapshot = displayedProducts[index]
            Task { [weak self] in
                await self?.repository.delete(objectId: snapshot.objectIdentifier)
            }
        }
    }

    func loadNextPage() async {
        guard !isLoadingMore, hasMoreRemoteItem, !isLoading else { return }
        isLoadingMore = true
        do {
            let result: ProductListDTO = try await service.fetchProducts(limit: pageSize, page: nextPageToFetch)
            totalItems = result.total
            nextPageToFetch += 1
            await repository.sync(from: result.products)
        } catch {}
        isLoadingMore = false
    }
}

// MARK: - NSFetchedResultsControllerDelegate

extension ProductListViewModel: NSFetchedResultsControllerDelegate {
    /// Called by Core Data when the store changes (e.g. after a network sync).
    @MainActor
    func controllerDidChangeContent(
        _ controller: NSFetchedResultsController<NSFetchRequestResult>
    ) {
        displayedProducts = ((controller.fetchedObjects as? [ProductItem]) ?? []).map(ProductSnapshot.init)
    }
}
