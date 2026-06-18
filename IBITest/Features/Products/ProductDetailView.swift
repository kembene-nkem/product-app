//
//  ProductDetailView.swift
//  IBITest
//

import SwiftUI

struct ProductDetailView: View {
    @StateObject private var viewModel: ProductDetailViewModel

    @State private var showEditSheet = false
    @State private var showDeleteConfirmation = false

    @Environment(\.dismiss) private var dismiss

    init(snapshot: ProductSnapshot, repository: ProductRepository) {
        _viewModel = StateObject(wrappedValue: ProductDetailViewModel(snapshot: snapshot, repository: repository))
    }

    private var product: ProductSnapshot { viewModel.product }

    private var carouselImages: [String] {
        let images = product.itemImages ?? []
        return images.isEmpty
            ? (product.itemThumbnail.map { [$0] } ?? [])
            : images
    }

    private var hasDiscount: Bool { (product.itemDiscountPercentage ?? 0) > 0 }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                imageCarousel

                VStack(alignment: .leading, spacing: 20) {
                    headerSection
                    priceSection
                    Divider()
                    descriptionSection
                    if let reviews = product.itemReviews, !reviews.isEmpty {
                        Divider()
                        reviewsSection(reviews: reviews)
                    }
                }
                .padding()
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if viewModel.showUndoSnackbar { undoSnackbar }
        }
        .navigationTitle(product.itemTitle ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showDeleteConfirmation = true } label: {
                    Image(systemName: "trash")
                }
                .accessibilityLabel("Delete product")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { showEditSheet = true } label: {
                    Image(systemName: "pencil")
                }
                .accessibilityLabel("Edit product")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { viewModel.toggleFavourite() } label: {
                    Image(systemName: viewModel.isFavourited ? "heart.fill" : "heart")
                        .foregroundStyle(viewModel.isFavourited ? .pink : .primary)
                }
                .accessibilityLabel(viewModel.isFavourited ? "Remove from favourites" : "Add to favourites")
            }
        }
        .sheet(isPresented: $showEditSheet) {
            ProductEditSheet(product: viewModel.product, repository: viewModel.repository)
        }
        .alert("Delete Product?", isPresented: $showDeleteConfirmation) {
            Button("Delete", role: .destructive) {
                Task { await viewModel.delete() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This cannot be undone.")
        }
        .onChange(of: viewModel.isDeleted) { deleted in
            if deleted { dismiss() }
        }
        .onDisappear {
            viewModel.commitPendingUnfavourite()
        }
    }
    

    // MARK: - Undo snackbar

    private var undoSnackbar: some View {
        HStack(spacing: 12) {
            Image(systemName: "heart.slash")
                .foregroundStyle(.secondary)
            Text("Removed from favourites")
                .font(.subheadline)
            Spacer()
            Button("Undo", action: viewModel.undoUnfavourite)
                .font(.subheadline.weight(.bold))
                .tint(.pink)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.regularMaterial)
                .shadow(color: .black.opacity(0.12), radius: 8, y: 4)
        )
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    // MARK: - Image Carousel

    @ViewBuilder
    private var imageCarousel: some View {
        if !carouselImages.isEmpty {
            TabView {
                ForEach(carouselImages, id: \.self) { urlString in
                    CachedAsyncImage(url: URL(string: urlString)) { image in
                        image
                            .resizable()
                            .scaledToFill()
                    } placeholder: {
                        Color.secondary.opacity(0.15)
                    }
                    .frame(maxWidth: .infinity)
                    .clipped()
                }
            }
            .tabViewStyle(.page(indexDisplayMode: carouselImages.count > 1 ? .always : .never))
            .frame(height: 300)
            .background(Color(.secondarySystemBackground))
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            categoryBadge
            Text(product.itemTitle ?? "")
                .font(.title2.bold())
            if let brand = product.itemBrand {
                Text(brand)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private var categoryBadge: some View {
        if let category = product.itemCategory {
            Text(category.capitalized)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Color.accentColor.opacity(0.12))
                .foregroundStyle(.tint)
                .clipShape(Capsule())
        }
    }

    // MARK: - Price

    private var priceSection: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(product.discountedPrice, format: .currency(code: "USD"))
                .font(.title3.bold())
                .foregroundStyle(.tint)

            if hasDiscount {
                Text(product.itemPrice, format: .currency(code: "USD"))
                    .font(.subheadline)
                    .strikethrough()
                    .foregroundStyle(.secondary)

                if let pct = product.itemDiscountPercentage {
                    Text("-\(Int(pct.rounded()))%")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.red.opacity(0.12))
                        .foregroundStyle(.red)
                        .clipShape(Capsule())
                }
            }
        }
    }

    // MARK: - Description

    private var descriptionSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Description")
                .font(.headline)
            Text(product.itemDescription ?? "")
                .font(.body)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Reviews

    private func reviewsSection(reviews: [any ReviewInfo]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Reviews")
                    .font(.headline)
                Spacer()
                Text("(\(reviews.count))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            ForEach(Array(reviews.enumerated()), id: \.offset) { _, review in
                ReviewRowView(review: review)
            }
        }
    }
}

// MARK: - Review Row

private struct ReviewRowView: View {
    let review: any ReviewInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(review.commentorName ?? "Anonymous")
                        .font(.subheadline.weight(.semibold))
                    starRow
                }
                Spacer()
                if let date = review.dateReviewed {
                    Text(date, style: .date)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
            if let comment = review.reviewComment {
                Text(comment)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var starRow: some View {
        HStack(spacing: 3) {
            ForEach(1...5, id: \.self) { star in
                Image(systemName: star <= review.reviewRate ? "star.fill" : "star")
                    .font(.caption2)
                    .foregroundStyle(star <= review.reviewRate ? .yellow : Color.secondary.opacity(0.4))
            }
        }
    }
}
