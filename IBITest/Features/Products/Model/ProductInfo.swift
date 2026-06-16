//
//  ProductInfo.swift
//  IBITest
//
//  Created by Kembene Nkem on 16/06/2026.
//
import Foundation

protocol ProductInfo {
    var itemIdentifier: String { get }
    var itemTitle: String? { get }
    var itemThumbnail: String? { get }
    var itemBrand: String? { get }
    var itemPrice: Double { get }
    var itemRating: Double { get }
    
    var itemDescription: String? { get }
    var itemCategory: String? { get }
    var itemImages: [String]? { get }
    var itemQrCodeURL: String? { get }
    var itemDiscountPercentage: Double? { get }
    var itemReviews: [ReviewInfo]? { get }
}

protocol ReviewInfo {
    var reviewRate: Int { get }
    var reviewComment: String? { get }
    var commentorName: String? { get }
    var dateReviewed: Date? { get }
}

extension ProductInfo {
    var discountedPrice: Double {
        guard let pct = itemDiscountPercentage, pct > 0 else { return itemPrice }
        return itemPrice * (1 - pct / 100)
    }
}
