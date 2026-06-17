//
//  ProductService.swift
//  IBITest
//

import Foundation

protocol ProductService {
    func fetchProducts(limit: Int, page: Int) async throws -> ProductListDTO
}

class DefaultProductService: ProductService {

    let networkingService: NetworkingService

    static var `default`: ProductService {
        DefaultProductService(networkingService: DefaultNetworkingService())
    }

    init(networkingService: NetworkingService) {
        self.networkingService = networkingService
    }

    func fetchProducts(limit: Int, page: Int) async throws -> ProductListDTO {
        try await networkingService.fetch(route: ProductsRoute.getProducts(page: page, limit: limit))
    }
}
