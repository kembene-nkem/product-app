//
//  AuthManager.swift
//  IBITest
//

import Combine
import Foundation

@MainActor
class AuthManager: ObservableObject {

    // MARK: - Constants

    static let LoggedInUserKey  = "com.ibitest.auth.lastLoginUser"
    static let accessTokenKey   = "com.ibitest.auth.accessToken"

    // MARK: - Injected

    let biometricLogin: BiometricAuthService
    let storage: SimpleStorage
    let securedStorage: SimpleStorage
    let tokenLifeSpanMinutes: Int

    var lastLoggedInUser: String? { storage.getString(key: Self.LoggedInUserKey) }

    // MARK: - Private

    private var allowedUsers: Set<TestUserCombination>
    private var expiryTask: Task<Void, Never>?

    // MARK: - Published state

    @Published var isAuthenticated: Bool = false
    @Published var isLoading: Bool = false
    @Published var errorMessage: String? = nil

    // MARK: - Computed

    var hasEnabledBiometrics: Bool {
        biometricLogin.isBiometricsEnabled().enabled
    }

    var biometricType: BiometricType? {
        try? biometricLogin.canUseBiometrics().get()
    }

    // MARK: - Init

    init(
        biometrics: BiometricAuthService,
        preferenceStorage: SimpleStorage,
        securedStorage: SimpleStorage,
        tokenTTLMinutes: Int = AppConstants.TOKEN_TIME_TO_LIVE_MINUTES,
        testUsers: Set<TestUserCombination>? = nil
    ) {
        biometricLogin = biometrics
        self.storage = preferenceStorage
        self.securedStorage = securedStorage
        self.tokenLifeSpanMinutes = tokenTTLMinutes
        allowedUsers = testUsers ?? [
            .init(username: "sample1@ibi.com", password: "Test123@"),
            .init(username: "sample2@ibi.com", password: "Test123@"),
            .init(username: "sample3@ibi.com", password: "Test123@"),
        ]
        if let token = securedStorage.get(AccessToken.self, key: Self.accessTokenKey) {
            accessTokenIsAvailable(token: token)
        }
    }

    // MARK: - Public interface

    /// Validates credentials and logs in. Simulates a 3-second auth round-trip.
    func login(email: String, password: String) async {
        guard !isLoading else { return }
        errorMessage = nil
        isLoading = true

        try? await Task.sleep(for: .seconds(3))

        let user = TestUserCombination(username: email, password: password)
        
        if allowedUsers.contains(user) {
            didCompleteLogin(user: user)
        } else {
            errorMessage = "Invalid username or password"
        }
        isLoading = false
    }

    /// Authenticates using the device biometric sensor.
    func loginWithBiometrics() async {
        guard !isLoading else { return }

        let result = await biometricLogin.authenticateUser(prompt: "Login")
        isLoading = true
        try? await Task.sleep(for: .seconds(3))

        switch result {
        case .success(let secret):
            guard let rawUsername = secret.split(separator: ":").first else {
                errorMessage = "Unable to retrieve stored credentials."
                return
            }
            didCompleteLogin(user: .init(username: String(rawUsername), password: ""))
        case .failure(let error):
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    /// Enables or disables biometric login for the current user.
    func toggleBiometrics(state: Bool) {
        if state {
            if let username = lastLoggedInUser {
                try? biometricLogin.saveBiometricData("\(username):-")
            }
        } else {
            try? biometricLogin.disableBiometrics()
        }
    }

    func logoutUser() {
        expiryTask?.cancel()
        expiryTask = nil
        securedStorage.delete(key: Self.accessTokenKey)
        isAuthenticated = false
    }

    // MARK: - Private helpers

    private func scheduleExpiryCheck(token: AccessToken) {
        expiryTask?.cancel()

        let interval = token.expireIn.timeIntervalSinceNow
        guard interval > 0 else {
            logoutUser()
            return
        }

        expiryTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(interval))
            guard !Task.isCancelled else { return }
            self?.logoutUser()
        }
    }

    private func accessTokenIsAvailable(token: AccessToken) {
        if token.isExpired {
            isAuthenticated = false
            securedStorage.delete(key: Self.accessTokenKey)
        } else {
            isAuthenticated = true
            scheduleExpiryCheck(token: token)
        }
    }

    private func didCompleteLogin(user: TestUserCombination) {
        storage.put(key: Self.LoggedInUserKey, data: user.username)
        let accessToken = AccessToken(timeToLive: tokenLifeSpanMinutes)
        securedStorage.put(key: Self.accessTokenKey, data: accessToken)
        accessTokenIsAvailable(token: accessToken)
    }
}

// MARK: -

struct TestUserCombination: Hashable {
    var username: String
    var password: String
}

fileprivate struct AccessToken: Codable {
    var token = UUID()
    var expireIn: Date

    var isExpired: Bool { Date() >= expireIn }

    init(timeToLive: Int) {
        expireIn = Calendar.current.date(byAdding: .minute, value: timeToLive, to: Date()) ?? Date()
    }
}
