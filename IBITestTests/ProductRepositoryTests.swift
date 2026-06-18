//
//  ProductRepositoryTests.swift
//  IBITestTests
//

import XCTest
import CoreData
@testable import IBITest

final class ProductRepositoryTests: XCTestCase {

    private var container: NSPersistentContainer!
    private var repository: ProductRepository!

    override func setUp() {
        super.setUp()
        container = makeInMemoryContainer()
        repository = ProductRepositoryImpl(container: container)
    }

    // MARK: - storedProductCount

    func test_storedProductCount_returnsZero_whenEmpty() {
        XCTAssertEqual(repository.storedRemoteProductCount(), 0)
    }

    func test_storedProductCount_reflectsInsertedRecords() async {
        let dtos = [makeProductDTO(id: 1), makeProductDTO(id: 2)]
        await repository.sync(from: dtos)
        await waitForViewContextMerge()
        XCTAssertEqual(repository.storedRemoteProductCount(), 2)
    }

    // MARK: - fetchDistinctCategories

    func test_fetchDistinctCategories_returnsEmpty_whenNoProducts() {
        XCTAssertTrue(repository.fetchDistinctCategories().isEmpty)
    }

    func test_fetchDistinctCategories_returnsSortedUniqueCategories() async {
        let dtos = [
            makeProductDTO(id: 1, category: "zebra"),
            makeProductDTO(id: 2, category: "apple"),
            makeProductDTO(id: 3, category: "zebra"),
        ]
        await repository.sync(from: dtos)
        await waitForViewContextMerge()
        XCTAssertEqual(repository.fetchDistinctCategories(), ["apple", "zebra"])
    }

    // MARK: - sync: insert

    func test_sync_insertsNewProducts() async {
        let dtos = [makeProductDTO(id: 10, title: "Gadget", price: 49.99)]
        await repository.sync(from: dtos)
        await waitForViewContextMerge()

        XCTAssertEqual(repository.storedRemoteProductCount(), 1)
        let items = fetchAll()
        XCTAssertEqual(items.first?.title, "Gadget")
        XCTAssertEqual(items.first?.price, 49.99)
        XCTAssertEqual(items.first?.remoteId, 10)
    }

    func test_sync_savesReviewRelationship() async {
        await repository.sync(from: [makeProductDTO(id: 1)])
        await waitForViewContextMerge()

        let item = fetchAll().first
        let reviews = (item?.reviews as? Set<ProductReview>)
        XCTAssertNotNil(item?.reviews)
        XCTAssertEqual(reviews?.first?.authorName, "Alice")
        XCTAssertEqual(reviews?.first?.rating, 5)
    }

    func test_sync_setsCategory_andBrand() async {
        await repository.sync(from: [makeProductDTO(id: 1, category: "tools", brand: "Bosch")])
        await waitForViewContextMerge()
        let item = fetchAll().first
        XCTAssertEqual(item?.category, "tools")
        XCTAssertEqual(item?.brand, "Bosch")
    }

    // MARK: - sync: upsert (no duplicates)

    func test_sync_updatesExistingProduct_doesNotDuplicate() async {
        await repository.sync(from: [makeProductDTO(id: 5, title: "Old Title")])
        await waitForViewContextMerge()

        await repository.sync(from: [makeProductDTO(id: 5, title: "New Title")])
        await waitForViewContextMerge()

        let items = fetchAll()
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items.first?.title, "New Title")
    }

    func test_sync_partialBatch_doesNotRemoveOtherProducts() async {
        await repository.sync(from: [makeProductDTO(id: 1), makeProductDTO(id: 2)])
        await waitForViewContextMerge()

        // Sync only product 2 — product 1 must remain
        await repository.sync(from: [makeProductDTO(id: 2, title: "Updated")])
        await waitForViewContextMerge()

        XCTAssertEqual(repository.storedRemoteProductCount(), 2)
    }

    // MARK: - makeFetchedResultsController

    func test_makeFetchedResultsController_returnsControllerOnViewContext() {
        let frc = repository.makeFetchedResultsController()
        XCTAssertEqual(frc.managedObjectContext, container.viewContext)
    }

    func test_makeFetchedResultsController_usesBatchSize() {
        let frc = repository.makeFetchedResultsController(fetchBatchSize: 10)
        XCTAssertEqual(frc.fetchRequest.fetchBatchSize, 10)
    }

    func test_makeFetchedResultsController_appliesPredicate() {
        let predicate = NSPredicate(format: "category == %@", "tools")
        let frc = repository.makeFetchedResultsController(predicate: predicate)
        XCTAssertEqual(frc.fetchRequest.predicate, predicate)
    }

    // MARK: - Helpers

    private func fetchAll() -> [ProductItem] {
        let request = ProductItem.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \ProductItem.remoteId, ascending: true)]
        return (try? container.viewContext.fetch(request)) ?? []
    }

    private func waitForViewContextMerge() async {
        // Yield to let the automatic merge notification be processed on the main queue.
        await withCheckedContinuation { cont in
            DispatchQueue.main.async { cont.resume() }
        }
    }
}
