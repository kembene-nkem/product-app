//
//  DefaultNetworkingServiceTests.swift
//  IBITestTests
//

import XCTest
@testable import IBITest

final class DefaultNetworkingServiceTests: XCTestCase {

    private var service: DefaultNetworkingService!

    override func setUp() {
        super.setUp()
        MockURLProtocol.requestHandler = nil
        service = DefaultNetworkingService(session: makeMockedURLSession())
    }

    // MARK: - Helpers

    private struct SimpleRoute: APIRoute {
        var path: String = "/products"
        var method: RequestMethod = .get
        var query: [String: String]? = nil
    }

    private func makeResponse(statusCode: Int, url: URL? = nil) -> HTTPURLResponse {
        HTTPURLResponse(
            url: url ?? URL(string: "https://dummyjson.com/products")!,
            statusCode: statusCode,
            httpVersion: nil,
            headerFields: nil
        )!
    }

    // MARK: - Success

    func test_fetch_decodesValidJSON() async throws {
        let payload = ProductListDTO(products: [], total: 5, skip: 0, limit: 20)
        let data = try JSONEncoder().encode(payload)
        MockURLProtocol.requestHandler = { [self] _ in
            (makeResponse(statusCode: 200), data)
        }

        let result: ProductListDTO = try await service.fetch(route: SimpleRoute())
        XCTAssertEqual(result.total, 5)
    }

    func test_fetch_passesCorrectHTTPMethod() async throws {
        let payload = ProductListDTO(products: [], total: 0, skip: 0, limit: 20)
        let data = try JSONEncoder().encode(payload)
        var capturedRequest: URLRequest?
        MockURLProtocol.requestHandler = { req in
            capturedRequest = req
            return (self.makeResponse(statusCode: 200), data)
        }

        let _: ProductListDTO = try await service.fetch(route: SimpleRoute())
        XCTAssertEqual(capturedRequest?.httpMethod, "GET")
    }

    // MARK: - HTTP error

    func test_fetch_throwsServerError_on4xx() async {
        MockURLProtocol.requestHandler = { [self] _ in
            (makeResponse(statusCode: 404), Data())
        }
        do {
            let _: ProductListDTO = try await service.fetch(route: SimpleRoute())
            XCTFail("Expected serverError")
        } catch NetworkError.serverError(let code) {
            XCTAssertEqual(code, 404)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func test_fetch_throwsServerError_on5xx() async {
        MockURLProtocol.requestHandler = { [self] _ in
            (makeResponse(statusCode: 500), Data())
        }
        do {
            let _: ProductListDTO = try await service.fetch(route: SimpleRoute())
            XCTFail("Expected serverError")
        } catch NetworkError.serverError(let code) {
            XCTAssertEqual(code, 500)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    // MARK: - Decode failure

    func test_fetch_throwsInvalidResponse_onBadJSON() async {
        MockURLProtocol.requestHandler = { [self] _ in
            (makeResponse(statusCode: 200), Data("not-json".utf8))
        }
        do {
            let _: ProductListDTO = try await service.fetch(route: SimpleRoute())
            XCTFail("Expected invalidResponse")
        } catch NetworkError.invalidResponse {
            // expected
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    // MARK: - Network error

    func test_fetch_propagatesURLError() async {
        MockURLProtocol.requestHandler = { _ in throw URLError(.notConnectedToInternet) }
        do {
            let _: ProductListDTO = try await service.fetch(route: SimpleRoute())
            XCTFail("Expected URLError")
        } catch is URLError {
            // expected
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
}
