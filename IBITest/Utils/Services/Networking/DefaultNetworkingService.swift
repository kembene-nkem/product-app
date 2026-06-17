//
//  DefaultNetworkingService.swift
//  IBITest
//
import Foundation

class DefaultNetworkingService: NetworkingService {

    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetch<T: Codable>(route: APIRoute) async throws -> T {
        let request = try route.buildRequest()

        var urlRequest = URLRequest(url: request.url)
        if let data = request.body {
            urlRequest.httpBody = data
        }

        urlRequest.httpMethod = request.method.rawValue

        let (data, response) = try await session.data(for: urlRequest)
        
        guard let response = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }
        
        guard (response.statusCode >= 200 && response.statusCode <= 299) else {
            throw NetworkError.serverError(statusCode: response.statusCode)
        }
        do {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let result = try decoder.decode(T.self, from: data)
            return result
        } catch {
            throw NetworkError.invalidResponse
        }
    }
    
}
