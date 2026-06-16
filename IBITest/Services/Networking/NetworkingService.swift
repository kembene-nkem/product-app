//
//  NetworkingService.swift
//  IBITest
//
//  Created by Kembene Nkem on 16/06/2026.
//

import Foundation

enum NetworkError: Error, LocalizedError {
    case invalidURL
    case invalidResponse
    case serverError(statusCode: Int)
    case decodingFailed(Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL:                return "Invalid URL."
        case .invalidResponse:           return "The server returned an unexpected response."
        case .serverError(let code):     return "Server error (HTTP \(code))."
        case .decodingFailed(let error): return "Decoding failed: \(error.localizedDescription)"
        }
    }
}

enum RequestMethod: String, Equatable {
    case get = "GET"
    case post = "POST"
}

protocol APIRoute {
    var baseURL: String? { get }
    var path: String { get }
    var method: RequestMethod { get }
    var query: [String: String]? { get }
    var body: Codable? { get }
}

extension APIRoute {
    var baseURL: String? { nil }
    var body: Codable? { nil }
    
    func buildBody() throws -> Data? {
        guard let body else {
            return nil
        }
        return try JSONEncoder().encode(body)
    }
    
    func buildRequest() throws -> RequestEnvelop {
        guard let url = try self.buildURL() else {
            throw NetworkError.invalidURL
        }
        return .init(
            url: url,
            method: method,
            body: try buildBody()
        )
    }
    
    func buildURL() throws -> URL? {
        let base = self.baseURL ?? AppConstants.baseURL
        guard var components = URLComponents(string: base) else {
            throw NetworkError.invalidURL
        }
        
        components.path = path
        if let queryParams = self.query {
            components.queryItems = queryParams.map {
                URLQueryItem(name: $0.key, value: $0.value)
            }
        }

        return components.url
    }
}


struct RequestEnvelop {
    let url: URL
    let method: RequestMethod
    let body: Data?
}

protocol NetworkingService {
    func fetch<T: Codable>(route: APIRoute) async throws -> T
}
