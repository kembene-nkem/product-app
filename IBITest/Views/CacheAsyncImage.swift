//
//  CacheAsyncImage.swift
//  IBITest
//
//  Created by Kembene Nkem on 18/06/2026.
//

import SwiftUI
import Combine

struct CachedAsyncImage<Content: View, Placeholder: View>: View {

    private let url: URL?
    private let content: (Image) -> Content
    private let placeholder: () -> Placeholder

    init(
        url: URL?,
        @ViewBuilder content: @escaping (Image) -> Content,
        @ViewBuilder placeholder: @escaping () -> Placeholder
    ) {
        self.url = url
        self.content = content
        self.placeholder = placeholder
    }

    @StateObject private var loader = ImageLoaderV()

    var body: some View {
        Group {
            if let image = loader.image {
                content(image)
            } else {
                placeholder()
            }
        }
        .task(id: url) {
            await loader.load(from: url)
        }
    }
}

@MainActor
final class ImageLoaderV: ObservableObject {

    @Published var image: Image?

    private static let cache = URLCache(
        memoryCapacity: 50 * 1024 * 1024,   // 50 MB
        diskCapacity: 200 * 1024 * 1024,    // 200 MB
        diskPath: "image_cache"
    )

    func load(from url: URL?) async {
        guard let url else { return }

        let request = URLRequest(url: url, cachePolicy: .returnCacheDataElseLoad)

        // Return cached data immediately — no network hit
        if let cached = Self.cache.cachedResponse(for: request),
           let uiImage = UIImage(data: cached.data) {
            image = Image(uiImage: uiImage)
            return
        }

        // Not cached — fetch, store, display
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let uiImage = UIImage(data: data) {
                let cachedResponse = CachedURLResponse(response: response, data: data)
                Self.cache.storeCachedResponse(cachedResponse, for: request)
                image = Image(uiImage: uiImage)
            }
        } catch {
            // Silently fail — placeholder stays visible
        }
    }
}
