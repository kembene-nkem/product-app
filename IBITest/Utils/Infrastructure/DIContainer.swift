//
//  DIContainer.swift
//  IBITest
//

import Foundation

/// A lightweight dependency injection container.
///
/// Dependencies can be registered under a **type key** or a **string key**.
/// Each registration is either:
/// - a **factory** — a closure that receives the container (so it can resolve its own
///   sub-dependencies) and is invoked on every `resolve` call, or
/// - an **instance** — a pre-built value returned as-is on every `resolve` call.
///
/// ```swift
/// let container = DIContainer()
///
/// // Factory — sub-dependencies resolved at call time
/// container.register(NetworkingService.self) { _ in DefaultNetworkingService() }
/// container.register(ProductService.self) { c in
///     DefaultProductService(networkingService: c.resolve(NetworkingService.self))
/// }
///
/// // Direct instance
/// container.register(NSPersistentContainer.self, instance: PersistenceController.shared.container)
///
/// // String key
/// container.register("analyticsKey") { _ in AnalyticsService() }
///
/// // Resolution
/// let service: ProductService = container.resolve(ProductService.self)
/// let analytics: AnalyticsService = container.resolve("analyticsKey")
/// ```
final class DIContainer {

    static let instance = DIContainer()
    private typealias Factory = (DIContainer) -> Any

    private var typeRegistrations: [ObjectIdentifier: Factory] = [:]
    private var keyRegistrations: [String: Factory] = [:]
    private let lock = NSLock()

    // MARK: - Register by type

    /// Registers a factory for `type`. The factory receives the container so it can
    /// resolve sub-dependencies when it is eventually invoked.
    func register<T>(_ type: T.Type, factory: @escaping (DIContainer) -> T) {
        lock.withLock {
            typeRegistrations[ObjectIdentifier(type)] = { container in factory(container) }
        }
    }

    /// Registers a pre-built `instance` for `type`. Every `resolve` returns the same value.
    func register<T>(_ type: T.Type, instance: T) {
        register(type, factory: { _ in instance })
    }

    // MARK: - Register by string key

    /// Registers a factory under `key`. The factory receives the container so it can
    /// resolve sub-dependencies when it is eventually invoked.
    func register<T>(_ key: String, factory: @escaping (DIContainer) -> T) {
        lock.withLock {
            keyRegistrations[key] = { container in factory(container) }
        }
    }

    /// Registers a pre-built `instance` under `key`. Every `resolve` returns the same value.
    func register<T>(_ key: String, instance: T) {
        register(key, factory: { _ in instance })
    }

    // MARK: - Resolve by type

    /// Returns the registered value for `type`.
    /// Crashes with a descriptive message if no registration exists — missing registrations
    /// are programmer errors that should surface immediately.
    func resolve<T>(_ type: T.Type) -> T {
        guard let value = tryResolve(type) else {
            fatalError("[DIContainer] No registration found for type '\(T.self)'")
        }
        return value
    }

    /// Returns the registered value for `type`, or `nil` if no registration exists.
    func tryResolve<T>(_ type: T.Type) -> T? {
        let factory = lock.withLock { typeRegistrations[ObjectIdentifier(type)] }
        return factory?(self) as? T
    }

    // MARK: - Resolve by string key

    /// Returns the registered value for `key`.
    /// Crashes with a descriptive message if no registration exists.
    func resolve<T>(_ key: String) -> T {
        guard let value: T = tryResolve(key) else {
            fatalError("[DIContainer] No registration found for key '\(key)'")
        }
        return value
    }

    /// Returns the registered value for `key`, or `nil` if no registration exists.
    func tryResolve<T>(_ key: String) -> T? {
        let factory = lock.withLock { keyRegistrations[key] }
        return factory?(self) as? T
    }
}

func registerID(container: DIContainer) {
    
}
