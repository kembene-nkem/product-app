//
//  ProductListView.swift
//  IBITest
//

import SwiftUI

struct ProductListView: View {
    @Binding var isInListingScreen: Bool?
    @StateObject private var viewModel: ProductListViewModel
    @State private var showingFilter = false
    @State private var showingCreate = false
    @State private var showSyncConfirmation = false
    

    init(isInListingScreen: Binding<Bool?>) {
        self._isInListingScreen = isInListingScreen
        self._viewModel = StateObject(wrappedValue: DI.resolve(ProductListViewModel.self))
    }

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isLoading && viewModel.displayedProducts.isEmpty {
                    ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let error = viewModel.errorMessage, viewModel.displayedProducts.isEmpty {
                    errorView(message: error)
                } else if viewModel.isFilteredEmpty {
                    emptyFilterView
                } else {
                    productList
                }
            }
            .navigationTitle("Products")
            .searchable(text: $viewModel.searchQuery, prompt: "Search products…")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    filterButton
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingCreate = true } label: {
                        Image(systemName: "plus")
                    }
                }
                if viewModel.hasLocalChanges {
                    ToolbarItem(placement: .topBarTrailing) {
                        syncButton
                    }
                }
            }
            .onAppear {
                isInListingScreen = true
            }
        }
        .sheet(isPresented: $showingFilter) {
            ProductFilterSheet(
                options: $viewModel.filterOptions,
                availableCategories: viewModel.availableCategories
            )
        }
        .sheet(isPresented: $showingCreate) {
            ProductEditSheet(product: nil, repository: viewModel.repository)
        }
        .alert("Reset local changes?", isPresented: $showSyncConfirmation) {
            Button("Yes") {
                Task { await viewModel.syncWithRemote() }
            }
            Button("No", role: .cancel) {}
        } message: {
            Text("This cannot be undone.")
        }
        .task {
            await viewModel.loadProducts()
        }
    }

    // MARK: - Toolbar

    private var syncButton: some View {
        Button {
            showSyncConfirmation = true
        } label: {
            if viewModel.isSyncing {
                ProgressView()
            } else {
                Image(systemName: "arrow.triangle.2.circlepath")
            }
        }
        .disabled(viewModel.isSyncing || viewModel.isLoading || viewModel.isLoadingMore)
    }

    private var filterButton: some View {
        Button {
            showingFilter = true
        } label: {
            ZStack(alignment: .topTrailing) {
                Image(systemName: "line.3.horizontal.decrease.circle")
                    .symbolVariant(viewModel.filterOptions.isActive ? .fill : .none)
                if viewModel.filterOptions.activeCount > 0 {
                    Text("\(viewModel.filterOptions.activeCount)")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 14, height: 14)
                        .background(.tint)
                        .clipShape(Circle())
                        .offset(x: 7, y: -7)
                }
            }
        }
    }

    // MARK: - List

    private var productList: some View {
        List {
            ForEach(viewModel.displayedProducts, id: \.id) { product in
                NavigationLink {
                    ProductDetailView(snapshot: product, repository: viewModel.repository)
                        .onAppear {
                            isInListingScreen = false
                        }
                } label: {
                    ProductRowView(product: product)
                }
                .listRowSeparator(.hidden)
                .listRowInsets(.init(top: 6, leading: 16, bottom: 6, trailing: 16))
                .onAppear {
                    if product.itemIdentifier == viewModel.displayedProducts.last?.itemIdentifier {
                        Task { await viewModel.loadNextPage() }
                    }
                }
            }
            .onDelete { indexSet in
                viewModel.delete(at: indexSet)
            }

            if viewModel.isLoadingMore {
                HStack {
                    Spacer()
                    ProgressView()
                    Spacer()
                }
                .listRowSeparator(.hidden)
                .padding(.vertical, 8)
            }
        }
        .listStyle(.plain)
        .refreshable {
            await viewModel.loadProducts()
        }
    }

    // MARK: - Empty states

    private func errorView(message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.largeTitle)
                .foregroundStyle(.orange)
            Text(LocalizedStringKey(message))
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button("Retry") {
                Task { await viewModel.loadProducts() }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyFilterView: some View {
        VStack(spacing: 16) {
            Image(systemName: viewModel.isInSearchMode ? "magnifyingglass" : "line.3.horizontal.decrease.circle")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            if viewModel.isInSearchMode {
                Text("No results for \"\(viewModel.searchQuery)\"")
                    .font(.headline)
                Text("Try a different search term or clear your filters.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            } else {
                Text("No products match your filters")
                    .font(.headline)
                Text("Try adjusting or resetting your filters.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            Button("Reset Filters") {
                viewModel.filterOptions.reset()
            }
            .buttonStyle(.bordered)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
