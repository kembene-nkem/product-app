//
//  ProductListViewModel.swift
//  IBITest
//

import Foundation
import Combine


class ProductListViewModel: ObservableObject {
    @Published var products: [any ProductInfo] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    var remoteLoadPage = 0
    var remoteLoadLimit = 10

    private let service: ProductService

    init(service: ProductService) {
        self.service = service
    }

//    func loadProducts() async {
//        guard !isLoading else { return }
//        isLoading = true
//        errorMessage = nil
//        do {
//            let result = try await service.fetchProducts()
//            products = result.products
//        } catch {
//            errorMessage = error.localizedDescription
//        }
//        isLoading = false
//    }
    
    func loadNextPage() async throws {
        
    }
    
    func loadPreviousPage() async throws {
        
    }
    
    func loadProductFromRemote() async throws -> [ProductDTO] {
        let result: ProductListDTO = try await service.fetchProducts(limit: remoteLoadLimit, page: remoteLoadPage)
        self.products = result.products
        let total = result.total
        return result.products
        
    }
}
