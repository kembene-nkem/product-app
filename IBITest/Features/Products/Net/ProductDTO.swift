//
//  ProductDTO.swift
//  IBITest
//

import Foundation

struct ProductDTO: Codable {
    let id: Int
    let title: String
    let description: String
    let category: String
    let price: Double
    let discountPercentage: Double
    let rating: Double
    let stock: Int
    let tags: [String]
    let brand: String?
    let sku: String
    let weight: Int
    let dimensions: DimensionsDTO
    let warrantyInformation: String
    let shippingInformation: String
    let availabilityStatus: String
    let reviews: [ReviewDTO]
    let returnPolicy: String
    let minimumOrderQuantity: Int
    let meta: ProductMetaDTO
    let images: [String]
    let thumbnail: String
}

struct DimensionsDTO: Codable {
    let width: Double
    let height: Double
    let depth: Double
}

struct ReviewDTO: Codable {
    let rating: Int
    let comment: String
    let date: Date
    let reviewerName: String
    let reviewerEmail: String
}

struct ProductMetaDTO: Codable {
    let createdAt: Date
    let updatedAt: Date
    let barcode: String
    let qrCode: String
}

struct ProductListDTO: Codable {
    let products: [ProductDTO]
    let total: Int
    let skip: Int
    let limit: Int
}


extension ProductDTO: ProductInfo {
    var itemIdentifier: String { "\(id)" }

    var itemTitle: String? { title }
    var itemThumbnail: String? { thumbnail }
    var itemBrand: String? { brand }
    var itemPrice: Double { price }
    var itemRating: Double { rating }
    var itemIsDirty: Bool { false }
    
    var itemDescription: String? { description }
    var itemCategory: String? { category }
    var itemImages: [String]? { images }
    var itemQrCodeURL: String? { meta.qrCode }
    var itemDiscountPercentage: Double? { discountPercentage }
    var itemReviews: [ReviewInfo]? { reviews }
    var itemIsFavorited: Bool { false }
}

extension ReviewDTO: ReviewInfo {
    var reviewRate: Int { rating }
    var reviewComment: String? { comment }
    var commentorName: String? { reviewerName }
    var dateReviewed: Date? { date }
}
