//
//  ProductInfo.swift
//  IBITest
//
//  Created by Kembene Nkem on 16/06/2026.
//

protocol ProductInfo {
    var itemIdentifier: String { get }
    var itemTitle: String? { get }
    var itemThumbnail: String? { get }
    var itemBrand: String? { get }
    var itemPrice: Double { get }
    var itemRating: Double { get }
}
