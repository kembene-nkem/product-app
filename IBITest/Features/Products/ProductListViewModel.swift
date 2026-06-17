//
//  ProductListViewModel.swift
//  IBITest
//

import Foundation
import Combine
import CoreData

//@MainActor
class ProductListViewModel: NSObject, ObservableObject, NSFetchedResultsControllerDelegate {

    // MARK: - Published outputs

    @Published private(set) var displayedProducts: [any ProductInfo] = []
    @Published var filterOptions = ProductFilterOptions()
    @Published var searchQuery: String = ""
    @Published private(set) var isLoading = false
    @Published private(set) var isLoadingMore = false
    @Published private(set) var errorMessage: String?

    // MARK: - Internal state

    @Published private var allProducts: [any ProductInfo] = []
    private var frc: NSFetchedResultsController<ProductItem>!

    /// Persisted so `hasMore` survives app restarts without a full re-fetch.
    private var totalItems: Int {
        get { UserDefaults.standard.integer(forKey: "com.ibitest.products.totalItems") }
        set { UserDefaults.standard.set(newValue, forKey: "com.ibitest.products.totalItems") }
    }

    private let pageSize = 10
    private let service: ProductService
    private let repository: ProductRepository
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Derived

    var hasMore: Bool { allProducts.count < totalItems }

    /// Next page index derived from the number of items already in Core Data,
    /// so pagination resumes correctly after app restarts.
    private var nextPage: Int { allProducts.count / pageSize }

    var isInSearchMode: Bool {
        !searchQuery.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var availableCategories: [String] {
        Array(Set(allProducts.compactMap(\.itemCategory))).sorted()
    }

    var isFilteredEmpty: Bool {
        !allProducts.isEmpty && displayedProducts.isEmpty
    }

    // MARK: - Init

    init(
        service: ProductService,
        context: NSManagedObjectContext = PersistenceController.shared.container.viewContext
    ) {
        self.service = service
        self.repository = ProductRepository(context: context)
        super.init()
        setupPipeline()
        setupFRC()
    }

    private func setupPipeline() {
        Publishers.CombineLatest3($allProducts, $searchQuery, $filterOptions)
            .map { products, query, options in
                var result = products
                let term = query.trimmingCharacters(in: .whitespaces).lowercased()
                if !term.isEmpty {
                    result = result.filter { p in
                        (p.itemTitle?.lowercased().contains(term) ?? false) ||
                        (p.itemBrand?.lowercased().contains(term) ?? false) ||
                        (p.itemCategory?.lowercased().contains(term) ?? false) ||
                        (p.itemDescription?.lowercased().contains(term) ?? false)
                    }
                }
                return ProductListViewModel.applyFiltersAndSort(to: result, options: options)
            }
            .receive(on: DispatchQueue.main)
            .assign(to: &$displayedProducts)
    }

    private func setupFRC() {
        frc = repository.makeFetchedResultsController()
        frc.delegate = self
        try? frc.performFetch()
        allProducts = frc.fetchedObjects ?? []
    }

    // MARK: - NSFetchedResultsControllerDelegate

    nonisolated func controllerDidChangeContent(
        _ controller: NSFetchedResultsController<NSFetchRequestResult>
    ) {
        Task { @MainActor [weak self] in
            self?.allProducts = (controller.fetchedObjects as? [ProductItem]) ?? []
        }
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
            // Only surface the error when there is nothing cached to show.
            if allProducts.isEmpty {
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

    // MARK: - Filter & Sort

    private static func applyFiltersAndSort(
        to products: [any ProductInfo],
        options: ProductFilterOptions
    ) -> [any ProductInfo] {
        var result = products

        if let cat = options.selectedCategory {
            result = result.filter { $0.itemCategory == cat }
        }
        if options.minRating > 0 {
            result = result.filter { $0.itemRating >= options.minRating }
        }

        switch options.sortOrder {
        case .default:       break
        case .priceLowHigh:  result.sort { $0.itemPrice < $1.itemPrice }
        case .priceHighLow:  result.sort { $0.itemPrice > $1.itemPrice }
        case .ratingHighLow: result.sort { $0.itemRating > $1.itemRating }
        case .ratingLowHigh: result.sort { $0.itemRating < $1.itemRating }
        case .titleAZ:       result.sort { ($0.itemTitle ?? "") < ($1.itemTitle ?? "") }
        case .titleZA:       result.sort { ($0.itemTitle ?? "") > ($1.itemTitle ?? "") }
        }

        return result
    }
}
