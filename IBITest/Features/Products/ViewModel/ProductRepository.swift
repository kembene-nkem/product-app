//
//  ProductRepository.swift
//  IBITest
//

import CoreData
import Combine

class ProductRepository {
    private let viewContext: NSManagedObjectContext
    private let writeContext: NSManagedObjectContext

    init(container: NSPersistentContainer) {
        self.viewContext = container.viewContext
        self.writeContext = container.newBackgroundContext()
        // Last writer wins when the same object is updated concurrently
        self.writeContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }

    // MARK: - FRC

    func makeFetchedResultsController(
        predicate: NSPredicate? = nil,
        sortDescriptors: [NSSortDescriptor] = [NSSortDescriptor(keyPath: \ProductItem.remoteId, ascending: true)],
        fetchBatchSize: Int = 20
    ) -> NSFetchedResultsController<ProductItem> {
        let request = ProductItem.fetchRequest()
        request.predicate = predicate
        request.sortDescriptors = sortDescriptors
        request.fetchBatchSize = fetchBatchSize
        return NSFetchedResultsController(
            fetchRequest: request,
            managedObjectContext: viewContext,
            sectionNameKeyPath: nil,
            cacheName: nil
        )
    }

    // MARK: - Queries

    /// Count used for pagination: remote products still in the store plus any that
    /// were deleted by the user. Adding deleted items back ensures their pages aren't
    /// re-fetched and that `hasMore` becomes false once all remote pages are loaded.
    func storedRemoteProductCount() -> Int {
        let productRequest = ProductItem.fetchRequest()
        productRequest.predicate = NSPredicate(format: "remoteId > 0")
        let stored = (try? viewContext.count(for: productRequest)) ?? 0
        let deleted = (try? viewContext.count(for: DeletedProductItemReference.fetchRequest())) ?? 0
        return stored + deleted
    }

    /// Distinct categories via a single SQLite SELECT DISTINCT query.
    func fetchDistinctCategories() -> [String] {
        let request = NSFetchRequest<NSDictionary>(entityName: "ProductItem")
        request.resultType = .dictionaryResultType
        request.returnsDistinctResults = true
        request.propertiesToFetch = ["category"]
        request.predicate = NSPredicate(format: "category != nil")
        let rows = (try? viewContext.fetch(request)) ?? []
        return rows.compactMap { $0["category"] as? String }.sorted()
    }

    // MARK: - Upsert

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
    ) async {
        await writeContext.perform {
            var item: ProductItem
            
            if let objectId, let val = try? self.writeContext.existingObject(with: objectId) as? ProductItem {
                item = val
            }
            else {
                item = ProductItem(context: self.writeContext)
            }
            item.title                  = title
            item.productDescription     = description
            item.price                  = price
            item.thumbnail              = thumbnail
            item.images                 = images?.split(separator: ",").map{ "\($0)" }
            item.brand                  = brand
            item.category               = category
            item.isDirty                = true
            if self.writeContext.hasChanges { try? self.writeContext.save() }
        }
    }
    
    func fetchObject<T: NSManagedObject>(objectId: NSManagedObjectID) -> T? {
        (try? self.viewContext.existingObject(with: objectId)) as? T
    }

    /// Publishes every `NSManagedObjectContextObjectsDidChange` notification fired by
    /// the view context. Subscribers can inspect the notification's userInfo to decide
    /// whether a relevant object was inserted, updated, refreshed, or deleted.
    var objectReadChangePublisher: AnyPublisher<Notification, Never> {
        NotificationCenter.default
            .publisher(for: NSManagedObjectContext.didChangeObjectsNotification, object: viewContext)
            .eraseToAnyPublisher()
    }
    
    /// Publishes every `NSManagedObjectContextObjectsDidChange` notification fired by
    /// the write view context. Subscribers can inspect the notification's userInfo to decide
    /// whether a relevant object was inserted, updated, refreshed, or deleted.
    var objectWriteChangePublisher: AnyPublisher<Notification, Never> {
        NotificationCenter.default
            .publisher(for: NSManagedObjectContext.didChangeObjectsNotification, object: writeContext)
            .eraseToAnyPublisher()
    }

    func delete(objectId: NSManagedObjectID) async {
        await writeContext.perform {
            guard let item = try? self.writeContext.existingObject(with: objectId) else { return }
            /// We keep track of a remote object that was deleted, this is because when we sync, we are only going to be re-downloading deleted and edited products
            if let product = item as? ProductItem, product.remoteId > 0 {
                let ref = DeletedProductItemReference(context: self.writeContext)
                ref.remoteId = product.remoteId
            }
            self.writeContext.delete(item)
            if self.writeContext.hasChanges { try? self.writeContext.save() }
        }
    }

    /// Toggles the favourite flag for a single product on the background queue.
    func setFavourite(_ favourited: Bool, forProductId objectId: NSManagedObjectID) async {
        await writeContext.perform {
            guard let item = try? self.writeContext.existingObject(with: objectId) as? ProductItem else { return }
            item.isFavorited = favourited
            if self.writeContext.hasChanges { try? self.writeContext.save() }
        }
    }

    /// Inserts or updates products from a network response batch on a background queue.
    /// Because `viewContext.automaticallyMergesChangesFromParent = true`, the save
    /// automatically propagates to the view context and triggers the FRC delegate.
    func sync(from dtos: [ProductDTO]) async {
        await writeContext.perform {
            let incomingIds = dtos.map { Int64($0.id) }

            let deletedRequest = NSFetchRequest<DeletedProductItemReference>(entityName: "DeletedProductItemReference")
            deletedRequest.predicate = NSPredicate(format: "remoteId IN %@", incomingIds)
            let deletedIds = Set((try? self.writeContext.fetch(deletedRequest))?.map(\.remoteId) ?? [])

            let request = ProductItem.fetchRequest()
            request.predicate = NSPredicate(format: "remoteId IN %@", incomingIds)
            let existing = (try? self.writeContext.fetch(request)) ?? []
            let byId = Dictionary(uniqueKeysWithValues: existing.map { ($0.remoteId, $0) })

            for dto in dtos {
                guard !deletedIds.contains(Int64(dto.id)) else { continue }
                let item = byId[Int64(dto.id)] ?? ProductItem(context: self.writeContext)
                self.syncItem(dto: dto, model: item)
            }

            if self.writeContext.hasChanges {
                try? self.writeContext.save()
            }
        }
    }

    /// Returns the IDs of all sync candidates:
    /// - dirty remote products: have local edits that need to be reconciled with the server
    /// - locally deleted products: were deleted by the user and tracked in DeletedProductItemReference
    func syncCandidateIds() -> (dirtyRemoteIds: [Int], locallyDeletedIds: [Int]) {
        let dirtyRequest = ProductItem.fetchRequest()
        dirtyRequest.predicate = NSPredicate(format: "remoteId > 0 AND isDirty == YES")
        let dirtyIds = ((try? viewContext.fetch(dirtyRequest)) ?? [])
            .map { Int($0.remoteId) }

        let deletedRequest = DeletedProductItemReference.fetchRequest()
        let deletedIds = ((try? viewContext.fetch(deletedRequest)) ?? [])
            .map { Int($0.remoteId) }

        return (dirtyIds, deletedIds)
    }

    /// Applies a freshly-fetched remote DTO to the local store.
    /// - If a matching `ProductItem` exists (dirty candidate): overwrites its fields and clears `isDirty`.
    /// - If no `ProductItem` exists (deleted candidate): removes the `DeletedProductItemReference`
    ///   and re-inserts the product so it reflects the current remote state.
    func applyFetchedProduct(dto: ProductDTO) async {
        await writeContext.perform {
            let itemRequest = ProductItem.fetchRequest()
            itemRequest.predicate = NSPredicate(format: "remoteId == %lld", Int64(dto.id))
            itemRequest.fetchLimit = 1
            let existingItem = (try? self.writeContext.fetch(itemRequest))?.first

            let item = existingItem ?? ProductItem(context: self.writeContext)

            if existingItem == nil {
                let refRequest = NSFetchRequest<DeletedProductItemReference>(entityName: "DeletedProductItemReference")
                refRequest.predicate = NSPredicate(format: "remoteId == %lld", Int64(dto.id))
                (try? self.writeContext.fetch(refRequest))?.forEach { self.writeContext.delete($0) }
            }

            self.syncItem(dto: dto, model: item)

            if self.writeContext.hasChanges { try? self.writeContext.save() }
        }
    }
    
    private func syncItem(dto: ProductDTO, model item: ProductItem) {
        item.remoteId           = Int64(dto.id)
        item.title              = dto.title
        item.productDescription = dto.description
        item.category           = dto.category
        item.price              = dto.price
        item.discountPercent    = dto.discountPercentage
        item.rating             = dto.rating
        item.brand              = dto.brand
        item.thumbnail          = dto.thumbnail
        item.images             = dto.images
        item.isDirty            = false
        
        if let existing = item.reviews as? Set<ProductReview> {
            existing.forEach { self.writeContext.delete($0) }
        }
        for reviewDTO in dto.reviews {
            let review = ProductReview(context: self.writeContext)
            review.rating     = Int64(reviewDTO.rating)
            review.comment    = reviewDTO.comment
            review.authorName = reviewDTO.reviewerName
            review.reviewDate = reviewDTO.date
            item.addToReviews(review)
        }
    }
}
