//
//  ProductDetailViewModel.swift
//  IBITest
//

import CoreData
import Combine
import SwiftUI

@MainActor
class ProductDetailViewModel: ObservableObject {

    @Published private(set) var product: ProductSnapshot
    @Published var isFavourited: Bool
    @Published private(set) var showUndoSnackbar = false
    @Published private(set) var isDeleted = false

    let repository: ProductRepository
    private var cancellables = Set<AnyCancellable>()
    private var pendingUnfavourite: Task<Void, Never>?

    init(snapshot: ProductSnapshot, repository: ProductRepository) {
        self.product = snapshot
        self.isFavourited = snapshot.itemIsFavorited
        self.repository = repository
        observeContextChanges()
    }

    // MARK: - Core Data observation

    private func observeContextChanges() {
        repository.objectReadChangePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] notification in
                self?.handleContextChange(notification)
            }
            .store(in: &cancellables)
        repository.objectWriteChangePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] notification in
                self?.handleContextChange(notification)
            }
            .store(in: &cancellables)
    }

    private func handleContextChange(_ notification: Notification) {
        let deleted = notification.userInfo?[NSDeletedObjectsKey] as? Set<NSManagedObject> ?? []
        if deleted.contains(where: { $0.objectID == product.objectIdentifier }) {
            isDeleted = true
            return
        }

        let updated  = notification.userInfo?[NSUpdatedObjectsKey]  as? Set<NSManagedObject> ?? []
        let refreshed = notification.userInfo?[NSRefreshedObjectsKey] as? Set<NSManagedObject> ?? []

        if let item = updated.union(refreshed)
            .first(where: { $0.objectID == product.objectIdentifier }) as? ProductItem {
            product = ProductSnapshot(item)
            // Don't clobber a pending local undo state with the DB value
            if pendingUnfavourite == nil {
                isFavourited = product.itemIsFavorited
            }
        }
    }

    // MARK: - Favourite

    func toggleFavourite() {
        if isFavourited {
            withAnimation(.spring(response: 0.35)) {
                isFavourited = false
                showUndoSnackbar = true
            }
            pendingUnfavourite?.cancel()
            pendingUnfavourite = Task { [weak self] in
                guard let self else { return }
                try? await Task.sleep(for: .seconds(4))
                guard !Task.isCancelled else { return }
                await repository.setFavourite(false, forProductId: product.objectIdentifier)
                withAnimation(.spring(response: 0.35)) { self.showUndoSnackbar = false }
                pendingUnfavourite = nil
            }
        } else {
            pendingUnfavourite?.cancel()
            pendingUnfavourite = nil
            withAnimation(.spring(response: 0.35)) {
                isFavourited = true
                showUndoSnackbar = false
            }
            Task { [weak self] in
                guard let self else { return }
                await repository.setFavourite(true, forProductId: product.objectIdentifier)
            }
        }
    }

    func undoUnfavourite() {
        pendingUnfavourite?.cancel()
        pendingUnfavourite = nil
        withAnimation(.spring(response: 0.35)) {
            isFavourited = true
            showUndoSnackbar = false
        }
    }

    /// Commits a pending unfavourite immediately — call from the view's `onDisappear`.
    func commitPendingUnfavourite() {
        guard let pending = pendingUnfavourite, !pending.isCancelled else { return }
        pending.cancel()
        Task { [weak self] in
            guard let self else { return }
            await repository.setFavourite(false, forProductId: product.objectIdentifier)
        }
    }

    // MARK: - Delete

    func delete() async {
        await repository.delete(objectId: product.objectIdentifier)
        // `isDeleted` is set reactively by `handleContextChange` when Core Data confirms the deletion.
    }
}
