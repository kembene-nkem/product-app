//
//  ProductSnapshot.swift
//  IBITest
//

import CoreData

/// A value-type snapshot of a `ProductItem` at a point in time.
/// Views hold `ProductSnapshot` values rather than live `NSManagedObject` references,
/// keeping Core Data entirely out of the view layer.
struct ProductSnapshot: IdentifiableProductInfo, Identifiable {

    let objectIdentifier: NSManagedObjectID
    let itemIdentifier: String
    let itemTitle: String?
    let itemThumbnail: String?
    let itemBrand: String?
    let itemPrice: Double
    let itemRating: Double
    let itemDescription: String?
    let itemCategory: String?
    let itemImages: [String]?
    let itemQrCodeURL: String?
    let itemDiscountPercentage: Double?
    let itemReviews: [ReviewInfo]?
    let itemIsFavorited: Bool
    let itemIsDirty: Bool

    var id: String { itemIdentifier }

    init(_ item: ProductItem) {
        objectIdentifier       = item.objectID
        itemIdentifier         = item.itemIdentifier
        itemTitle              = item.itemTitle
        itemThumbnail          = item.itemThumbnail
        itemBrand              = item.itemBrand
        itemPrice              = item.itemPrice
        itemRating             = item.itemRating
        itemDescription        = item.itemDescription
        itemCategory           = item.itemCategory
        itemImages             = item.itemImages
        itemQrCodeURL          = item.itemQrCodeURL
        itemDiscountPercentage = item.itemDiscountPercentage
        itemReviews            = item.itemReviews
        itemIsFavorited        = item.itemIsFavorited
        self.itemIsDirty       = item.isDirty
    }
}
