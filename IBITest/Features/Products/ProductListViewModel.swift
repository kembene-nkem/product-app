//
//  ProductListViewModel.swift
//  IBITest
//

import Foundation
import Combine
import CoreData

class ProductListViewModel: NSObject, ObservableObject, NSFetchedResultsControllerDelegate {

    // MARK: - Published outputs

    @Published private(set) var displayedProducts: [any ProductInfo] = []
    @Published var filterOptions = ProductFilterOptions()
    @Published var searchQuery: String = ""
    @Published private(set) var isLoading = false
    @Published private(set) var isLoadingMore = false
    @Published private(set) var errorMessage: String?

    // MARK: - Core Data

    private var frc: NSFetchedResultsController<ProductItem>!
    private let repository: ProductRepository

    // MARK: - Pagination

    /// Total items on the remote server, persisted across restarts.
    private var totalItems: Int {
        get { UserDefaults.standard.integer(forKey: "com.ibitest.products.totalItems") }
        set { UserDefaults.standard.set(newValue, forKey: "com.ibitest.products.totalItems") }
    }

    private let pageSize = 10
    private let service: ProductService
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Derived

    /// Uses the unfiltered DB count so pagination is not affected by active filters.
    var hasMore: Bool { repository.storedProductCount() < totalItems }

    private var nextPage: Int { repository.storedProductCount() / pageSize }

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
        context: NSManagedObjectContext = PersistenceController.shared.container.viewContext
    ) {
        self.service = service
        self.repository = ProductRepository(context: context)
        super.init()
        setupFRC()
        setupReactivity()
    }

    // MARK: - FRC Setup

    private func setupFRC() {
        frc = repository.makeFetchedResultsController()
        frc.delegate = self
        try? frc.performFetch()
        displayedProducts = frc.fetchedObjects ?? []
    }

    /// Rebuilds the FRC predicate and sort descriptors from current state,
    /// then re-performs the fetch. SQLite does the heavy lifting.
    private func updateFetchRequest(filter: ProductFilterOptions?, search: String?) {
        frc.fetchRequest.predicate = buildPredicate(filter: filter, search: search)
        frc.fetchRequest.sortDescriptors = buildSortDescriptors(filter: filter)
        try? frc.performFetch()
        displayedProducts = frc.fetchedObjects ?? []
    }

    // MARK: - Reactivity

    private func setupReactivity() {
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

    // MARK: - NSFetchedResultsControllerDelegate

    /// Called by Core Data when the store changes (e.g. after a network sync).
    func controllerDidChangeContent(
        _ controller: NSFetchedResultsController<NSFetchRequestResult>
    ) {
        displayedProducts = (controller.fetchedObjects as? [ProductItem]) ?? []
    }

    // MARK: - Network → Core Data

    func loadProducts() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        do {
            let result: ProductListDTO = try await service.fetchProducts(limit: pageSize, page: 0)
            totalItems = result.total
            repository.sync(from: result.products)
        } catch {
            if displayedProducts.isEmpty {
                errorMessage = error.localizedDescription
            }
        }
        isLoading = false
    }

    func loadNextPage() async {
        guard !isLoadingMore, hasMore, !isLoading else { return }
        isLoadingMore = true
        do {
            let result: ProductListDTO = try await service.fetchProducts(limit: pageSize, page: nextPage)
            totalItems = result.total
            repository.sync(from: result.products)
        } catch {}
        isLoadingMore = false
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
}
