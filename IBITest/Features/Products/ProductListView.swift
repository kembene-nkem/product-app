//
//  ProductListView.swift
//  IBITest
//

import SwiftUI

struct ProductListView: View {
    @StateObject private var viewModel = ProductListViewModel(service: DefaultProductService.default)

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isLoading && viewModel.products.isEmpty {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let error = viewModel.errorMessage, viewModel.products.isEmpty {
                    errorView(message: error)
                } else {
                    productList
                }
            }
            .navigationTitle("Products")
        }
        .task {
            try? await viewModel.loadProductFromRemote()
        }
    }

    private var productList: some View {
        List(viewModel.products, id: \.itemIdentifier) { product in
            NavigationLink {
                ProductDetailView(product: product)
            } label: {
                ProductRowView(product: product)
            }
            .listRowSeparator(.hidden)
            .listRowInsets(.init(top: 6, leading: 16, bottom: 6, trailing: 16))
        }
        .listStyle(.plain)
        .refreshable {
            try? await viewModel.loadProductFromRemote()
        }
    }

    private func errorView(message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.largeTitle)
                .foregroundStyle(.orange)
            Text(LocalizedStringKey(message))
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button("Retry") {
                Task {
                    try? await viewModel.loadProductFromRemote()
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
