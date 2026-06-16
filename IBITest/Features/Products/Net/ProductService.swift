//
//  ProductService.swift
//  IBITest
//

import Foundation

//class ProductService {
//    static let shared = ProductService()
//
//    private let decoder: JSONDecoder = {
//        let d = JSONDecoder()
//        d.dateDecodingStrategy = .iso8601
//        return d
//    }()
//
//    func fetchProducts(limit: Int = 30, skip: Int = 0) async throws -> ProductListDTO {
//        let url = URL(string: "https://dummyjson.com/products?limit=\(limit)&skip=\(skip)")!
//        let (data, _) = try await URLSession.shared.data(from: url)
//        return try decoder.decode(ProductListDTO.self, from: data)
//    }
//}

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
