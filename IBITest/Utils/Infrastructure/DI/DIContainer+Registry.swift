//
//  DIContainer+Registry.swift
//  IBITest
//
//  Created by Kembene Nkem on 18/06/2026.
//
import Foundation
import CoreData

enum DIKeys: String {
    case simpleStorage = "simpleStorage"
    case securedStorage = "securedStorage"
}

extension DIContainer {
    static func registerID(container: DIContainer) {
        container.register(DIKeys.simpleStorage) { _ in UserDefaults.standard }
        container.register(.securedStorage) { _ in KeychainService() }
        container.register(BiometricAuthService.self) { _ in LABiometricAuthService(purpose: .login) }
        container.register(NetworkingService.self) { _ in DefaultNetworkingService() }
        container.register(NSPersistentContainer.self, instance: PersistenceController.shared.container)
        container.register(ProductService.self) { di in
            DefaultProductService(networkingService: di.resolve(NetworkingService.self))
        }
        container.register(ProductRepository.self) { di in
            ProductRepositoryImpl(container: di.resolve(NSPersistentContainer.self))
        }
        registerViewModels(container: container)
    }
    
    private static func registerViewModels(container: DIContainer) {
        container.register(AuthManager.self) { di in
            let biometric = di.resolve(BiometricAuthService.self)
            let storage: SimpleStorage = di.resolve(.simpleStorage)
            let securedStorage: SimpleStorage = di.resolve(.securedStorage)
            return .init(biometrics: biometric, preferenceStorage: storage, securedStorage: securedStorage)
        }
        container.register(ProductListViewModel.self) { di in
            ProductListViewModel(
                service: di.resolve(ProductService.self),
                repository: di.resolve(ProductRepository.self),
                storage: di.resolve(.simpleStorage)
            )
        }
        container.register(AppSettings.self, instance: AppSettings())
    }
}
