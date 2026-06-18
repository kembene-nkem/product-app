//
//  ProductRepository.swift
//  IBITest
//

import CoreData
import Combine

protocol ProductRepository {
    
    /// Publishes every `NSManagedObjectContextObjectsDidChange` notification fired by
    /// the view context. Subscribers can inspect the notification's userInfo to decide
    /// whether a relevant object was inserted, updated, refreshed, or deleted.
    var objectReadChangePublisher: AnyPublisher<Notification, Never> { get }
    
    /// Publishes every `NSManagedObjectContextObjectsDidChange` notification fired by
    /// the write view context. Subscribers can inspect the notification's userInfo to decide
    /// whether a relevant object was inserted, updated, refreshed, or deleted.
    var objectWriteChangePublisher: AnyPublisher<Notification, Never> { get }
    
    func makeFetchedResultsController(
        predicate: NSPredicate?,
        sortDescriptors: [NSSortDescriptor],
        fetchBatchSize: Int
    ) -> NSFetchedResultsController<ProductItem>
    
    /// Count used for pagination: remote products still in the store plus any that
    /// were deleted by the user. Adding deleted items back ensures their pages aren't
    /// re-fetched and that `hasMore` becomes false once all remote pages are loaded.
    func storedRemoteProductCount() -> Int
    
    /// Distinct categories via a single SQLite SELECT DISTINCT query.
    func fetchDistinctCategories() -> [String]
    
    /// Persists user-facing edits for a single product on the background queue.
    func updateOrInsertProduct(
        objectId: NSManagedObjectID?,
        title: String,
        description: String,
        price: Double,
        category: String?,
        thumbnail: String?,
        images: String?,
        brand: String?
    ) async
    
    func fetchObject<T: NSManagedObject>(objectId: NSManagedObjectID) -> T?
    
    func delete(objectId: NSManagedObjectID) async
    
    /// Toggles the favourite flag for a single product on the background queue.
    func setFavourite(_ favourited: Bool, forProductId objectId: NSManagedObjectID) async
    
    /// Inserts or updates products from a network response batch on a background queue.
    /// Because `viewContext.automaticallyMergesChangesFromParent = true`, the save
    /// automatically propagates to the view context and triggers the FRC delegate.
    func sync(from dtos: [ProductDTO]) async
    
    /// Returns the IDs of all sync candidates:
    /// - dirty remote products: have local edits that need to be reconciled with the server
    /// - locally deleted products: were deleted by the user and tracked in DeletedProductItemReference
    func syncCandidateIds() -> (dirtyRemoteIds: [Int], locallyDeletedIds: [Int])
    
    /// Applies a freshly-fetched remote DTO to the local store.
    /// - If a matching `ProductItem` exists (dirty candidate): overwrites its fields and clears `isDirty`.
    /// - If no `ProductItem` exists (deleted candidate): removes the `DeletedProductItemReference`
    ///   and re-inserts the product so it reflects the current remote state.
    func applyFetchedProduct(dto: ProductDTO) async
}

extension ProductRepository {
    func makeFetchedResultsController(
        predicate: NSPredicate? = nil,
        sortDescriptors: [NSSortDescriptor] = [NSSortDescriptor(keyPath: \ProductItem.remoteId, ascending: true)],
        fetchBatchSize: Int = 20
    ) -> NSFetchedResultsController<ProductItem> {
        makeFetchedResultsController(predicate: predicate, sortDescriptors: sortDescriptors, fetchBatchSize: fetchBatchSize)
    }
}
