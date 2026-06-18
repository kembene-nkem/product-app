//
//  ProductsRoute.swift
//  IBITest
//

enum ProductsRoute: APIRoute {

    case getProducts(page: Int, limit: Int)
    case getProduct(id: Int)

    var path: String {
        switch self {
        case .getProducts: return "/products"
        case let .getProduct(id): return "/products/\(id)"
        }
    }

    var method: RequestMethod { .get }

    var query: [String: String]? {
        switch self {
        case let .getProducts(page, limit):
            return ["limit": "\(limit)", "skip": "\(page * limit)"]
        case .getProduct:
            return nil
        }
    }
}
