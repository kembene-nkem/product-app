//
//  ProductsRoute.swift
//  IBITest
//
//  Created by Kembene Nkem on 16/06/2026.
//

enum ProductsRoute: APIRoute {

    case getProducts(page: Int, limit: Int)

    var path: String {
        switch self {
        case .getProducts: return "/products"
        }
    }

    var method: RequestMethod { .get }

    var query: [String: String]? {
        switch self {
        case let .getProducts(page, limit):
            return ["limit": "\(limit)", "skip": "\(page * limit)"]
        }
    }
}
