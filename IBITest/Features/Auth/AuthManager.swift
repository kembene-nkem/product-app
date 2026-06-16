//
//  AuthManager.swift
//  IBITest
//

import Combine
import Foundation

class AuthManager: ObservableObject {
    
    // MARK: Constants
    static let LoggedInUserKey = "lastLoginUser"
    static let accessTokenKey = "accessToken"
    static let tokenLifeSpanMinutes = 300
    
    // MARK: Injected Properties
    let biometricLogin: BiometricAuthService
    let storage: SimpleStorage
    let securedStorage: SimpleStorage
    
    var lastLoggedInUser: String? { storage.getString(key: Self.LoggedInUserKey) }
    
    // MARK: Private variables
    private var allowedUsers: Set<TestUserCombination>
    private var timer: Timer?
    
    // MARK: - State
    @Published var isAuthenticated: Bool = false
    @Published var isLoading: Bool = false
    @Published var errorMessage: String? = nil
    
    // MARK: Computed properties
    var hasEnabledBiometrics: Bool {
        biometricLogin.isBiometricsEnabled().enabled
    }
    
    var biometricType: BiometricType? {
        try? biometricLogin.canUseBiometrics().get()
    }
    
    init(
        biometrics: BiometricAuthService,
        preferenceStorage: SimpleStorage,
        securedStorage: SimpleStorage
    ) {
        biometricLogin = biometrics
        self.storage = preferenceStorage
        self.securedStorage = securedStorage
        allowedUsers = [
            .init(username: "sample1@ibi.com", password: "Test123@"),
            .init(username: "sample2@ibi.com", password: "Test123@"),
            .init(username: "sample3@ibi.com", password: "Test123@"),
        ]
        if let token = securedStorage.get(AccessToken.self, key: Self.accessTokenKey) {
            self.accessTokenIsAvailable(token: token)
        }
    }
    
    func login(email: String, password: String) async {
        errorMessage = nil
        let user = TestUserCombination(username: email, password: password)
        if allowedUsers.contains(user) {
            Task {@MainActor in
                didCompleteLogin(user: user)
            }
        } else {
            errorMessage = "Invalid username or password"
        }
    }
    
    func loginWithBiometrics() {
        biometricLogin.authenticateUser(prompt: "Login") { result in
            switch result {
            case .success(let success):
                let username = success.split(separator: ":").first!
                self.didCompleteLogin(user: .init(username: String(username), password: ""))
            case .failure(let failure):
                self.errorMessage = failure.localizedDescription
            }
        }
    }
    
    private func scheduleExpiryCheck(token: AccessToken) {
        timer?.invalidate()

        let interval = token.expireIn.timeIntervalSinceNow

        if interval <= 0 {
            logoutUser()
            return
        }

        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: false) { [weak self] _ in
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
    
    @MainActor
    private func didCompleteLogin(user: TestUserCombination) {
        storage.put(key: Self.LoggedInUserKey, data: user.username)
        let accessToken = AccessToken(timeToLive: Self.tokenLifeSpanMinutes)
        securedStorage.put(key: Self.accessTokenKey, data: accessToken)
        accessTokenIsAvailable(token: accessToken)
    }
    
    private func logoutUser() {
        securedStorage.delete(key: Self.accessTokenKey)
        isAuthenticated = false
    }
}

fileprivate struct TestUserCombination: Hashable {
    var username: String
    var password: String
}

fileprivate struct AccessToken: Codable {
    var token = UUID()
    var expireIn: Date
    
    var isExpired: Bool {
        Date() >= expireIn
    }
    
    init(timeToLive: Int) {
        expireIn = Calendar.current.date(byAdding: .minute, value: timeToLive, to: Date()) ?? Date()
    }

}
