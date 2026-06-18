//
//  ProductInfo.swift
//  IBITest
//

import Foundation
import CoreData

protocol ProductInfo {
    var itemIdentifier: String { get }
    var itemTitle: String? { get }
    var itemThumbnail: String? { get }
    var itemBrand: String? { get }
    var itemPrice: Double { get }
    var itemRating: Double { get }
    var itemIsDirty: Bool { get }
    
    var itemDescription: String? { get }
    var itemCategory: String? { get }
    var itemImages: [String]? { get }
    var itemQrCodeURL: String? { get }
    var itemDiscountPercentage: Double? { get }
    var itemReviews: [ReviewInfo]? { get }
    var itemIsFavorited: Bool { get }
}

protocol ReviewInfo {
    var reviewRate: Int { get }
    var reviewComment: String? { get }
    var commentorName: String? { get }
    var dateReviewed: Date? { get }
}

protocol IdentifiableProductInfo: ProductInfo {
    var objectIdentifier: NSManagedObjectID { get }
}

extension ProductInfo {
    var discountedPrice: Double {
        guard let pct = itemDiscountPercentage, pct > 0 else { return itemPrice }
        return itemPrice * (1 - pct / 100)
    }
}

extension ProductItem: IdentifiableProductInfo {
    
    var objectIdentifier: NSManagedObjectID { self.objectID }
    
    var itemIdentifier: String { "\(self.id)" }

    var itemTitle: String? { self.title }
    
    var itemThumbnail: String? { self.thumbnail }
    
    var itemBrand: String? { self.brand }
    
    var itemPrice: Double { self.price }
    
    var itemRating: Double { self.rating }
    
    var itemDescription: String? { self.productDescription }
    
    var itemCategory: String? { self.category }
    
    var itemImages: [String]? { self.images }
    
    var itemIsDirty: Bool { self.isDirty }
    
    var itemQrCodeURL: String? {
        nil
    }
    
    var itemIsFavorited: Bool { isFavorited }
    
    var itemDiscountPercentage: Double? {
        self.discountPercent
    }
    
    var itemReviews: [ReviewInfo]? {
        guard let set = reviews as? Set<ProductReview>, !set.isEmpty else { return nil }
        return Array(set)
    }
}

extension ProductReview: ReviewInfo {
    var reviewRate: Int { Int(self.rating) }
    
    var reviewComment: String? { self.comment }
    
    var commentorName: String? {
        self.authorName
    }
    
    var dateReviewed: Date? {
        self.reviewDate
    }
    
    
}
