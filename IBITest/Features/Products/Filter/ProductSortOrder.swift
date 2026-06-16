//
//  ProductSortOrder.swift
//  IBITest
//

enum ProductSortOrder: String, CaseIterable, Identifiable {
    case `default`     = "Default"
    case priceLowHigh  = "Price: Low → High"
    case priceHighLow  = "Price: High → Low"
    case ratingHighLow = "Rating: High → Low"
    case ratingLowHigh = "Rating: Low → High"
    case titleAZ       = "Title: A → Z"
    case titleZA       = "Title: Z → A"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .default:     return "arrow.up.arrow.down"
        case .priceLowHigh:  return "arrow.up.circle"
        case .priceHighLow:  return "arrow.down.circle"
        case .ratingHighLow: return "star.circle.fill"
        case .ratingLowHigh: return "star.circle"
        case .titleAZ:       return "textformat.abc"
        case .titleZA:       return "textformat.abc.dottedunderline"
        }
    }
}
