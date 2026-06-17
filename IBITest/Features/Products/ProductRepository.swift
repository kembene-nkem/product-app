//
//  ProductRepository.swift
//  IBITest
//

import CoreData

class ProductRepository {
    private let context: NSManagedObjectContext

    init(context: NSManagedObjectContext) {
        self.context = context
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
            managedObjectContext: context,
            sectionNameKeyPath: nil,
            cacheName: nil
        )
    }

    // MARK: - Queries

    /// Total number of stored products (unfiltered) — used for pagination.
    func storedProductCount() -> Int {
        (try? context.count(for: ProductItem.fetchRequest())) ?? 0
    }

    /// Distinct categories via a single SQLite SELECT DISTINCT query.
    func fetchDistinctCategories() -> [String] {
        let request = NSFetchRequest<NSDictionary>(entityName: "ProductItem")
        request.resultType = .dictionaryResultType
        request.returnsDistinctResults = true
        request.propertiesToFetch = ["category"]
        request.predicate = NSPredicate(format: "category != nil")
        let rows = (try? context.fetch(request)) ?? []
        return rows.compactMap { $0["category"] as? String }.sorted()
    }

    // MARK: - Upsert

    /// Inserts or updates products from a network response batch.
    func sync(from dtos: [ProductDTO]) {
        let incomingIds = dtos.map { Int64($0.id) }

        let request = ProductItem.fetchRequest()
        request.predicate = NSPredicate(format: "remoteId IN %@", incomingIds)
        let existing = (try? context.fetch(request)) ?? []
        let byId = Dictionary(uniqueKeysWithValues: existing.map { ($0.remoteId, $0) })

        for dto in dtos {
            let item = byId[Int64(dto.id)] ?? ProductItem(context: context)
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

            // The model defines a to-one review relationship; persist the first review.
            if let first = dto.reviews.first {
                let review        = item.reviews ?? ProductReview(context: context)
                review.rating     = Int64(first.rating)
                review.comment    = first.comment
                review.authorName = first.reviewerName
                review.reviewDate = first.date
                item.reviews      = review
            }
        }

        if context.hasChanges {
            try? context.save()
        }
    }
}
