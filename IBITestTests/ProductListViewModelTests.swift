//
//  ProductListViewModelTests.swift
//  IBITestTests
//

import XCTest
import Combine
import CoreData
@testable import IBITest

@MainActor
final class ProductListViewModelTests: XCTestCase {

    private var service: MockProductService!
    private var repository: ProductRepository!
    private var storage: MockSimpleStorage!
    private var viewModel: ProductListViewModel!
    private var cancellables = Set<AnyCancellable>()

    override func setUp() {
        super.setUp()
        service = MockProductService()
        storage = MockSimpleStorage()
        repository = ProductRepositoryImpl(container: makeInMemoryContainer())
        viewModel = ProductListViewModel(service: service, repository: repository, storage: storage)
    }

    // MARK: - Initial state

    func test_initialState_displayedProductsEmpty() {
        XCTAssertTrue(viewModel.displayedProducts.isEmpty)
    }

    func test_initialState_notLoading() {
        XCTAssertFalse(viewModel.isLoading)
    }

    func test_initialState_noErrorMessage() {
        XCTAssertNil(viewModel.errorMessage)
    }

    // MARK: - isInSearchMode

    func test_isInSearchMode_false_whenQueryEmpty() {
        viewModel.searchQuery = ""
        XCTAssertFalse(viewModel.isInSearchMode)
    }

    func test_isInSearchMode_false_whenQueryWhitespaceOnly() {
        viewModel.searchQuery = "   "
        XCTAssertFalse(viewModel.isInSearchMode)
    }

    func test_isInSearchMode_true_whenQueryHasContent() {
        viewModel.searchQuery = "phone"
        XCTAssertTrue(viewModel.isInSearchMode)
    }

    // MARK: - hasMore

    func test_hasMore_false_whenTotalItemsIsZero() {
        XCTAssertFalse(viewModel.hasMoreRemoteItem)
    }

    func test_hasMore_true_whenStoredCountBelowTotal() async {
        service.result = .success(ProductListDTO(
            products: [makeProductDTO(id: 1)],
            total: 100,
            skip: 0,
            limit: 20
        ))
        await viewModel.loadProducts()
        // After sync, 1 product is stored; total is 100
        XCTAssertTrue(viewModel.hasMoreRemoteItem)
    }

    // MARK: - isFilteredEmpty

    func test_isFilteredEmpty_false_whenNoProductsAndNotLoaded() {
        // totalItems = 0, displayedProducts empty
        XCTAssertFalse(viewModel.isFilteredEmpty)
    }

    func test_isFilteredEmpty_true_whenTotalPositive_andDisplayedEmpty() async {
        // Set totalItems via a successful load (even if no products come back visible)
        service.result = .success(ProductListDTO(products: [], total: 50, skip: 0, limit: 20))
        await viewModel.loadProducts()
        // totalItems = 50 but no products stored → isFilteredEmpty = true
        XCTAssertTrue(viewModel.isFilteredEmpty)
    }

    // MARK: - loadProducts: loading state cycle

    func test_loadProducts_setsIsLoadingTrueThenFalse() async {
        var loadingValues: [Bool] = []
        viewModel.$isLoading
            .sink { loadingValues.append($0) }
            .store(in: &cancellables)

        await viewModel.loadProducts()

        // Sequence: false (initial), true (started), false (finished)
        XCTAssertEqual(loadingValues, [false, true, false])
    }

    func test_loadProducts_doesNotLoad_whenAlreadyLoading() async {
        // Prime with one successful load
        service.result = .success(ProductListDTO(products: [], total: 0, skip: 0, limit: 20))
        await viewModel.loadProducts()

        let firstCallCount = service.fetchCallCount

        // Simulate a concurrent call by calling again immediately
        // (the guard !isLoading means it won't fire a second network call while the first is in flight)
        service.result = .success(ProductListDTO(products: [], total: 0, skip: 0, limit: 20))
        async let first: () = viewModel.loadProducts()
        async let second: () = viewModel.loadProducts()
        _ = await (first, second)

        // Only one of the two concurrent calls should have actually fetched
        XCTAssertLessThanOrEqual(service.fetchCallCount - firstCallCount, 1)
    }

    // MARK: - loadProducts: success → displayedProducts populated

    func test_loadProducts_success_populatesDisplayedProducts() async throws {
        let dtos = [makeProductDTO(id: 1, title: "Phone"), makeProductDTO(id: 2, title: "Tablet")]
        service.result = .success(ProductListDTO(products: dtos, total: 2, skip: 0, limit: 20))

        let populated = expectation(description: "displayedProducts populated")
        viewModel.$displayedProducts
            .filter { $0.count == 2 }
            .first()
            .sink { _ in populated.fulfill() }
            .store(in: &cancellables)

        await viewModel.loadProducts()
        await fulfillment(of: [populated], timeout: 3)
        XCTAssertEqual(viewModel.displayedProducts.count, 2)
    }

    // MARK: - loadProducts: network failure

    func test_loadProducts_failure_setsErrorMessage_whenNoLocalData() async {
        service.result = .failure(URLError(.notConnectedToInternet))
        await viewModel.loadProducts()
        XCTAssertNotNil(viewModel.errorMessage)
    }

    func test_loadProducts_failure_doesNotSetErrorMessage_whenProductsAlreadyShown() async throws {
        // First load succeeds and populates local data
        let dtos = [makeProductDTO(id: 1)]
        service.result = .success(ProductListDTO(products: dtos, total: 1, skip: 0, limit: 20))
        let populated = expectation(description: "initial load")
        viewModel.$displayedProducts
            .filter { !$0.isEmpty }
            .first()
            .sink { _ in populated.fulfill() }
            .store(in: &cancellables)
        await viewModel.loadProducts()
        await fulfillment(of: [populated], timeout: 3)

        // Second load fails — error should NOT surface since products are visible
        service.result = .failure(URLError(.notConnectedToInternet))
        await viewModel.loadProducts()
        XCTAssertNil(viewModel.errorMessage)
    }

    // MARK: - loadProducts: calls service with page 0

    func test_loadProducts_requestsPage0() async {
        service.result = .success(ProductListDTO(products: [], total: 0, skip: 0, limit: 20))
        await viewModel.loadProducts()
        XCTAssertEqual(service.lastPage, 0)
    }

    // MARK: - loadNextPage

    func test_loadNextPage_doesNotFetch_whenHasMoreFalse() async {
        // hasMore is false (totalItems = 0)
        await viewModel.loadNextPage()
        XCTAssertEqual(service.fetchCallCount, 0)
    }

    func test_loadNextPage_fetches_whenHasMore() async throws {
        // Seed with 1 product; totalItems = 100 so hasMore = true
        service.result = .success(ProductListDTO(
            products: [makeProductDTO(id: 1)],
            total: 100, skip: 0, limit: 20
        ))
        let populated = expectation(description: "initial load")
        viewModel.$displayedProducts
            .filter { !$0.isEmpty }
            .first()
            .sink { _ in populated.fulfill() }
            .store(in: &cancellables)
        await viewModel.loadProducts()
        await fulfillment(of: [populated], timeout: 3)

        service.result = .success(ProductListDTO(products: [], total: 100, skip: 1, limit: 20))
        await viewModel.loadNextPage()
        XCTAssertEqual(service.fetchCallCount, 2)
    }

    func test_loadNextPage_isLoadingMore_cyclesCorrectly() async throws {
        // Seed hasMore = true
        service.result = .success(ProductListDTO(
            products: [makeProductDTO(id: 1)],
            total: 100, skip: 0, limit: 20
        ))
        let populated = expectation(description: "initial load")
        viewModel.$displayedProducts
            .filter { !$0.isEmpty }
            .first()
            .sink { _ in populated.fulfill() }
            .store(in: &cancellables)
        await viewModel.loadProducts()
        await fulfillment(of: [populated], timeout: 3)

        var moreValues: [Bool] = []
        viewModel.$isLoadingMore
            .sink { moreValues.append($0) }
            .store(in: &cancellables)

        service.result = .success(ProductListDTO(products: [], total: 100, skip: 1, limit: 20))
        await viewModel.loadNextPage()

        XCTAssertEqual(moreValues, [false, true, false])
    }

    // MARK: - availableCategories

    func test_availableCategories_reflectsRepository() async throws {
        let dtos = [
            makeProductDTO(id: 1, category: "furniture"),
            makeProductDTO(id: 2, category: "electronics"),
        ]
        service.result = .success(ProductListDTO(products: dtos, total: 2, skip: 0, limit: 20))
        let populated = expectation(description: "products loaded")
        viewModel.$displayedProducts
            .filter { $0.count == 2 }
            .first()
            .sink { _ in populated.fulfill() }
            .store(in: &cancellables)
        await viewModel.loadProducts()
        await fulfillment(of: [populated], timeout: 3)

        let cats = viewModel.availableCategories
        XCTAssertEqual(cats, ["electronics", "furniture"])
    }
}
