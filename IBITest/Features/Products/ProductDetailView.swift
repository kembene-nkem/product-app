//
//  ProductDetailView.swift
//  IBITest
//

import SwiftUI

struct ProductDetailView: View {
    let product: any ProductInfo

    private var carouselImages: [String] {
        let images = product.itemImages ?? []
        return images.isEmpty
            ? (product.itemThumbnail.map { [$0] } ?? [])
            : images
    }

    private var discountedPrice: Double {
        product.discountedPrice
    }

    private var hasDiscount: Bool {
        (product.itemDiscountPercentage ?? 0) > 0
    }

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
        .navigationTitle(product.itemTitle ?? "")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Image Carousel

    @ViewBuilder
    private var imageCarousel: some View {
        if !carouselImages.isEmpty {
            TabView {
                ForEach(carouselImages, id: \.self) { urlString in
                    AsyncImage(url: URL(string: urlString)) { image in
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

    // MARK: - Header (category badge, title, brand)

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
            Text(discountedPrice, format: .currency(code: "USD"))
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
