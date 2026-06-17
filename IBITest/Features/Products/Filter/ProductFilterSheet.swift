//
//  ProductFilterSheet.swift
//  IBITest
//

import SwiftUI

struct ProductFilterSheet: View {
    @Binding var options: ProductFilterOptions
    let availableCategories: [String]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                favouritesSection
                sortSection
                if !availableCategories.isEmpty {
                    categorySection
                }
                ratingSection
                if options.isActive {
                    resetSection
                }
            }
            .navigationTitle("Filter & Sort")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
    

    // MARK: - Favourites

    private var favouritesSection: some View {
        Section {
            Toggle(isOn: $options.showFavouritesOnly) {
                Label("Favourites Only", systemImage: "heart.fill")
            }
            .tint(.pink)
        }
    }

    // MARK: - Sort

    private var sortSection: some View {
        Section("Sort By") {
            ForEach(ProductSortOrder.allCases) { order in
                Button {
                    options.sortOrder = order
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: order.icon)
                            .frame(width: 20)
                            .foregroundStyle(.secondary)
                        Text(LocalizedStringKey(order.rawValue))
                            .foregroundStyle(.primary)
                        Spacer()
                        if options.sortOrder == order {
                            Image(systemName: "checkmark")
                                .foregroundStyle(.tint)
                                .fontWeight(.semibold)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Category

    private var categorySection: some View {
        Section("Category") {
            Picker("Category", selection: $options.selectedCategory) {
                Text("All Categories").tag(String?.none)
                ForEach(availableCategories, id: \.self) { cat in
                    Text(cat.capitalized).tag(String?.some(cat))
                }
            }
        }
    }

    // MARK: - Rating

    private var ratingSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Minimum Rating")
                    Spacer()
                    if options.minRating > 0 {
                        Text("\(options.minRating, specifier: "%.0f")+ ★")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.tint)
                    } else {
                        Text("Any")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                HStack(spacing: 0) {
                    ForEach(0...4, id: \.self) { i in
                        let value = Double(i + 1)
                        Button {
                            options.minRating = options.minRating == value ? 0 : value
                        } label: {
                            Image(systemName: value <= options.minRating ? "star.fill" : "star")
                                .font(.title3)
                                .foregroundStyle(value <= options.minRating ? .yellow : Color.secondary.opacity(0.4))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.vertical, 4)
        } header: {
            Text("Rating")
        }
    }

    // MARK: - Reset

    private var resetSection: some View {
        Section {
            Button("Reset All Filters", role: .destructive) {
                options.reset()
            }
        }
    }
}
