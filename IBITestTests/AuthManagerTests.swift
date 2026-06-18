//
//  AuthManagerTests.swift
//  IBITestTests
//

import XCTest
import Combine
@testable import IBITest

@MainActor
final class AuthManagerTests: XCTestCase {

    private var biometrics: MockBiometricAuthService!
    private var storage: MockSimpleStorage!
    private var securedStorage: MockSimpleStorage!
    private var cancellables = Set<AnyCancellable>()

    override func setUp() {
        super.setUp()
        biometrics = MockBiometricAuthService()
        storage = MockSimpleStorage()
        securedStorage = MockSimpleStorage()
    }

    private func makeManager(tokenTTLMinutes: Int = 300) -> AuthManager {
        AuthManager(
            biometrics: biometrics,
            preferenceStorage: storage,
            securedStorage: securedStorage,
            tokenTTLMinutes: tokenTTLMinutes,
            testUsers: [.init(username: "valid@ibi.com", password: "Pass123@")]
        )
    }

    // MARK: - Initial state

    func test_init_notAuthenticated_whenNoStoredToken() {
        let manager = makeManager()
        XCTAssertFalse(manager.isAuthenticated)
    }

    func test_init_notLoading() {
        let manager = makeManager()
        XCTAssertFalse(manager.isLoading)
    }

    func test_init_noErrorMessage() {
        let manager = makeManager()
        XCTAssertNil(manager.errorMessage)
    }

    // MARK: - lastLoggedInUser

    func test_lastLoggedInUser_returnsNil_whenNeverLoggedIn() {
        let manager = makeManager()
        XCTAssertNil(manager.lastLoggedInUser)
    }

    func test_lastLoggedInUser_returnsStoredValue() {
        storage.put(key: AuthManager.LoggedInUserKey, data: "valid@ibi.com")
        let manager = makeManager()
        XCTAssertEqual(manager.lastLoggedInUser, "valid@ibi.com")
    }

    // MARK: - hasEnabledBiometrics / biometricType

    func test_hasEnabledBiometrics_reflectsMockState() {
        biometrics.biometricsEnabled = true
        let manager = makeManager()
        XCTAssertTrue(manager.hasEnabledBiometrics)
    }

    func test_hasEnabledBiometrics_false_whenDisabled() {
        biometrics.biometricsEnabled = false
        let manager = makeManager()
        XCTAssertFalse(manager.hasEnabledBiometrics)
    }

    func test_biometricType_returnsType_onSuccess() {
        biometrics.canUseBiometricsResult = .success(.fingerprint)
        let manager = makeManager()
        XCTAssertEqual(manager.biometricType, .fingerprint)
    }

    func test_biometricType_returnsNil_onFailure() {
        biometrics.canUseBiometricsResult = .failure(.notEnrolled)
        let manager = makeManager()
        XCTAssertNil(manager.biometricType)
    }

    // MARK: - logoutUser

    func test_logoutUser_setsIsAuthenticatedFalse() {
        let manager = makeManager()
        manager.logoutUser()
        XCTAssertFalse(manager.isAuthenticated)
    }

    func test_logoutUser_deletesTokenFromStorage() {
        securedStorage.put(key: AuthManager.accessTokenKey, data: "token")
        let manager = makeManager()
        manager.logoutUser()
        XCTAssertNil(securedStorage.store[AuthManager.accessTokenKey])
    }

    // MARK: - toggleBiometrics

    func test_toggleBiometrics_enable_savesBiometricData_withLastUser() {
        storage.put(key: AuthManager.LoggedInUserKey, data: "alice@ibi.com")
        let manager = makeManager()
        manager.toggleBiometrics(state: true)
        XCTAssertEqual(biometrics.savedSecret, "alice@ibi.com:-")
    }

    func test_toggleBiometrics_enable_doesNothing_whenNoLastUser() {
        let manager = makeManager()
        manager.toggleBiometrics(state: true)
        XCTAssertNil(biometrics.savedSecret)
    }

    func test_toggleBiometrics_disable_callsDisable() {
        let manager = makeManager()
        manager.toggleBiometrics(state: false)
        XCTAssertTrue(biometrics.disableCalled)
    }

    // MARK: - login (immediate observable state)
    // Note: login uses DispatchQueue.main.asyncAfter(+3s). Tests below verify the
    // immediate effect (isLoading = true) and the eventual outcome (isLoading = false
    // after the scheduled callback) using an expectation with a 4-second timeout.

    func test_login_setsIsLoadingTrue_immediately() async {
        let manager = makeManager()
        let loadingStarted = expectation(description: "isLoading becomes true")

        manager.$isLoading
            .filter { $0 }
            .first()
            .sink { _ in loadingStarted.fulfill() }
            .store(in: &cancellables)

        Task { await manager.login(email: "valid@ibi.com", password: "Pass123@") }
        await fulfillment(of: [loadingStarted], timeout: 1)
    }

    func test_login_validCredentials_setsAuthenticated() async {
        let manager = makeManager()
        let authenticated = expectation(description: "isAuthenticated becomes true")

        manager.$isAuthenticated
            .filter { $0 }
            .first()
            .sink { _ in authenticated.fulfill() }
            .store(in: &cancellables)

        await manager.login(email: "valid@ibi.com", password: "Pass123@")
        await fulfillment(of: [authenticated], timeout: 5)
    }

    func test_login_invalidCredentials_setsErrorMessage() async {
        let manager = makeManager()
        let errorSet = expectation(description: "errorMessage set")

        manager.$errorMessage
            .compactMap { $0 }
            .first()
            .sink { _ in errorSet.fulfill() }
            .store(in: &cancellables)

        await manager.login(email: "wrong@ibi.com", password: "wrong")
        await fulfillment(of: [errorSet], timeout: 5)
        XCTAssertNotNil(manager.errorMessage)
    }

    func test_login_validCredentials_storesLastLoggedInUser() async {
        let manager = makeManager()
        let authenticated = expectation(description: "isAuthenticated becomes true")

        manager.$isAuthenticated
            .filter { $0 }
            .first()
            .sink { _ in authenticated.fulfill() }
            .store(in: &cancellables)

        await manager.login(email: "valid@ibi.com", password: "Pass123@")
        await fulfillment(of: [authenticated], timeout: 5)
        XCTAssertEqual(manager.lastLoggedInUser, "valid@ibi.com")
    }
}
