//
//  ProductEditSheet.swift
//  IBITest
//

import SwiftUI
import CoreData

struct ProductEditSheet: View {
    let product: any IdentifiableProductInfo
    let repository: ProductRepository
    
    @State var isSaving: Bool = false

    @Environment(\.dismiss) private var dismiss

    
    @StateObject var formManager = FormManager()
    var updateCallback: DualValueReceiver<Bool, NSManagedObjectID?>?

    init(product: any IdentifiableProductInfo, repository: ProductRepository, callback: DualValueReceiver<Bool, NSManagedObjectID?>? = nil) {
        self.product = product
        self.repository = repository
        self.updateCallback = callback
    }

    var body: some View {
        NavigationStack {
            formInformation
                .padding()
            .navigationTitle("Edit Product")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .disabled(isSaving)
                }
                ToolbarItem(placement: .confirmationAction) {
                    if isSaving {
                        ProgressView()
                    } else {
                        Button("Save") { Task { await save() } }
                    }
                }
            }
        }
    }
    
    let fieldTitle = "title"
    let fieldCategory = "category"
    let fieldPrice = "Price"
    let fieldDescription = "description"
    let fieldThumbnail = "thumbnail"
    let fieldImages = "imageURL"
    let fieldBrand = "brand"
    
    private var formInformation: some View {
        ScrollView {
            VStack(spacing: 15) {
                
                FormFieldView(fieldName: fieldTitle, label: "Title") {
                    InputTextfield()
                        .validate(
                            .required(),
                        )
                }
                
                FormFieldView(fieldName: fieldCategory, label: "Category") {
                    InputTextfield()
                        .validate(
                            .required(),
                        )
                }
                
                FormFieldView(fieldName: fieldBrand, label: "Brand") {
                    InputTextfield()
                        .validate(
                            .required(),
                        )
                }
                
                FormFieldView(fieldName: fieldPrice, label: "Pricing") {
                    InputTextfield()
                        .validate(
                         .required(),
                         .isNumeric(),
                         .greaterThan(value: 0.0)
                        )
                        .keyboardType(.decimalPad)
                }
                
                VStack {
                    FormFieldView(fieldName: fieldThumbnail, label: "Thumbnail") {
                        InputTextfield()
                            .validate(
                                .required(), .link()
                            )
                            .keyboardType(.URL)
                    }
                    
                    FormFieldView(fieldName: fieldImages, label: "Images") {
                        MultiLineTextField()
                            .validate(
                                .required(), .multipleLinks()
                            )
                    }
                }
                
                
                FormFieldView(fieldName: fieldDescription, label: "Description") {
                    MultiLineTextField()
                        .validate(
                         .required()
                        )
                }
            }
        }
        .environmentObject(formManager)
        .onAppear {
            formManager.usingDefaultValues(values: [
                fieldTitle: product.itemTitle ?? "",
                fieldCategory: product.itemCategory ?? "",
                fieldPrice: String(format: "%.2f", product.itemPrice),
                fieldDescription: product.itemDescription ?? "",
                fieldBrand: product.itemBrand ?? "",
                fieldThumbnail: product.itemThumbnail ?? "",
                fieldImages: product.itemImages?.joined(separator: ",") ?? ""
            ])
        }
    }


    // MARK: - Save

    private func save() async {
        guard formManager.isValid(), let price = Double(formManager.getValue(fieldName: fieldPrice) ?? "0") else { return }
        
        isSaving = true
        await repository.updateProduct(
            objectId: product.objectIdentifier,
            title: formManager.getValue(fieldName: fieldTitle)?.trimmed ?? "",
            description: formManager.getValue(fieldName: fieldDescription)?.trimmed ?? "",
            price: price,
            category: formManager.getValue(fieldName: fieldCategory)?.trimmed,
            thumbnail: formManager.getValue(fieldName: fieldThumbnail)?.trimmed,
            images: formManager.getValue(fieldName: fieldImages)?.trimmed,
            brand: formManager.getValue(fieldName: fieldBrand)?.trimmed
        )
        // Yield once so the viewContext merges before the sheet dismisses,
        // ensuring the detail view re-renders with fresh values.
        await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
            DispatchQueue.main.async { cont.resume() }
        }
        isSaving = false
        updateCallback?(true, product.objectIdentifier)
        dismiss()
    }
}
