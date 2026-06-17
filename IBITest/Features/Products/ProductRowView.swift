//
//  ProductRowView.swift
//  IBITest
//

import SwiftUI

struct ProductRowView: View {
    @ObservedObject var product: ProductItem

    var body: some View {
        HStack(spacing: 12) {
            AsyncImage(url: URL(string: product.itemThumbnail ?? "")) { image in
                image
                    .resizable()
                    .scaledToFill()
            } placeholder: {
                Color.secondary.opacity(0.15)
            }
            .frame(width: 64, height: 64)
            .clipShape(RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 4) {
                Text(product.itemTitle ?? "-")
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)

                if let brand = product.itemBrand {
                    Text(brand)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                HStack {
                    HStack {
                        Text(product.itemPrice, format: .currency(code: "USD"))
                            .font(.subheadline)
                            .foregroundStyle(.tint)
                        if product.isFavorited {
                            Image(systemName: "heart.fill")
                                .foregroundStyle(.pink)
                        }
                    }

                    Spacer()

                    HStack(spacing: 2) {
                        Image(systemName: "star.fill")
                            .font(.caption2)
                            .foregroundStyle(.yellow)
                        Text(product.itemRating, format: .number.precision(.fractionLength(1)))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}
