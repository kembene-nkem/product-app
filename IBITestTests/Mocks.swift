//
//  Mocks.swift
//  IBITestTests
//

import Foundation
import CoreData
@testable import IBITest

// MARK: - MockSimpleStorage

final class MockSimpleStorage: SimpleStorage {
    var store: [String: Any] = [:]

    func put(key: String, data: Any?) {
        if let data { store[key] = data } else { store.removeValue(forKey: key) }
    }
    func delete(key: String) { store.removeValue(forKey: key) }
    func getInteger(key: String) -> Int { store[key] as? Int ?? 0 }
    func getDouble(key: String) -> Double { store[key] as? Double ?? 0.0 }
    func getString(key: String) -> String? { store[key] as? String }
    func getBool(key: String) -> Bool { store[key] as? Bool ?? false }
    func get<T: Codable>(_ type: T.Type, key: String) -> T? { store[key] as? T }
}

// MARK: - MockBiometricAuthService

final class MockBiometricAuthService: BiometricAuthService {
    var canUseBiometricsResult: Result<BiometricType, BiometricAuthError> = .success(.facial)
    var authenticateResult: Result<String, BiometricAuthError> = .success("user@test.com:-")
    var savedSecret: String?
    var disableCalled = false
    var biometricsEnabled = false
    var enabledType: BiometricType? = .facial

    func canUseBiometrics() -> Result<BiometricType, BiometricAuthError> { canUseBiometricsResult }

    func authenticateUser(prompt: String?) async -> Result<String, BiometricAuthError> {
        authenticateResult
    }

    func saveBiometricData(_ secret: String) throws { savedSecret = secret }

    func disableBiometrics() throws { disableCalled = true }

    func isBiometricsEnabled() -> (enabled: Bool, type: BiometricType?) {
        (biometricsEnabled, enabledType)
    }
}

// MARK: - MockProductService

final class MockProductService: ProductService {
    func getProductDetails(id: Int) async throws -> IBITest.ProductDTO {
        try resultDetail.get()
    }
    
    var result: Result<ProductListDTO, Error> = .success(
        ProductListDTO(products: [], total: 0, skip: 0, limit: 20)
    )
    
    var resultDetail: Result<ProductDTO, Error> = .success(
        ProductDTO(id: 0, title: "", description: "", category: "", price: 23, discountPercentage: 23, rating: 23, stock: 2, tags: [], brand: nil, sku: "", weight: 2, dimensions: .init(width: 0, height: 0, depth: 0), warrantyInformation: "", shippingInformation: "", availabilityStatus: "", reviews: [], returnPolicy: "", minimumOrderQuantity: 1, meta: .init(createdAt: .now, updatedAt: .now, barcode: "", qrCode: ""), images: [], thumbnail: "")
    )
        
    var fetchCallCount = 0
    var lastPage: Int?
    var lastLimit: Int?

    func fetchProducts(limit: Int, page: Int) async throws -> ProductListDTO {
        fetchCallCount += 1
        lastLimit = limit
        lastPage = page
        return try result.get()
    }
}

// MARK: - MockURLProtocol

final class MockURLProtocol: URLProtocol {
    static var requestHandler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = Self.requestHandler else {
            client?.urlProtocol(self, didFailWithError: URLError(.unknown))
            return
        }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

// MARK: - Test helpers

func makeInMemoryContainer() -> NSPersistentContainer {
    let container = NSPersistentContainer(name: "IBITest")
    container.persistentStoreDescriptions.first!.url = URL(fileURLWithPath: "/dev/null")
    container.loadPersistentStores { _, error in
        if let error { fatalError(error.localizedDescription) }
    }
    container.viewContext.automaticallyMergesChangesFromParent = true
    return container
}

func makeProductDTO(
    id: Int = 1,
    title: String = "Widget",
    category: String = "gadgets",
    price: Double = 9.99,
    rating: Double = 4.0,
    brand: String? = "Acme",
    discountPercentage: Double = 10.0
) -> ProductDTO {
    ProductDTO(
        id: id,
        title: title,
        description: "A fine widget",
        category: category,
        price: price,
        discountPercentage: discountPercentage,
        rating: rating,
        stock: 5,
        tags: [],
        brand: brand,
        sku: "SKU-\(id)",
        weight: 1,
        dimensions: DimensionsDTO(width: 1, height: 1, depth: 1),
        warrantyInformation: "1 year",
        shippingInformation: "Ships in 3 days",
        availabilityStatus: "In Stock",
        reviews: [
            ReviewDTO(
                rating: 5,
                comment: "Great!",
                date: Date(),
                reviewerName: "Alice",
                reviewerEmail: "alice@example.com"
            )
        ],
        returnPolicy: "30 days",
        minimumOrderQuantity: 1,
        meta: ProductMetaDTO(
            createdAt: Date(),
            updatedAt: Date(),
            barcode: "BAR\(id)",
            qrCode: "QR\(id)"
        ),
        images: ["https://example.com/img\(id).png"],
        thumbnail: "https://example.com/thumb\(id).png"
    )
}

func makeMockedURLSession() -> URLSession {
    let config = URLSessionConfiguration.ephemeral
    config.protocolClasses = [MockURLProtocol.self]
    return URLSession(configuration: config)
}
