//
//  AuthManager.swift
//  IBITest
//

import Combine
import Foundation

class AuthManager: ObservableObject {
    
    static let TOKEN_TIME_TO_LIVE_MINUTES = 10
    
    // MARK: Constants
    
    static let LoggedInUserKey = "com.ibitest.products.lastLoginUser"
    static let accessTokenKey = "com.ibitest.products.accessToken"
    
    
    // MARK: Injected Properties
    
    let biometricLogin: BiometricAuthService
    let storage: SimpleStorage
    let securedStorage: SimpleStorage
    let tokenLifeSpanMinutes: Int
    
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
        securedStorage: SimpleStorage,
        tokenTTLMinutes: Int = AuthManager.TOKEN_TIME_TO_LIVE_MINUTES,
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
            self.accessTokenIsAvailable(token: token)
        }
    }
    
    // MARK: Public interface
    
    /// Logs in the user using username and password
    func login(email: String, password: String) async {
        errorMessage = nil
        isLoading = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            let user = TestUserCombination(username: email, password: password)
            if self.allowedUsers.contains(user) {
                Task {@MainActor in
                    self.didCompleteLogin(user: user)
                }
            } else {
                self.errorMessage = "Invalid username or password"
            }
            self.isLoading = false
        }
    }
    
    /// Logs in the usr using biometrics
    func loginWithBiometrics() {
        biometricLogin.authenticateUser(prompt: "Login") { result in
            self.isLoading = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                self.isLoading = false
                switch result {
                case .success(let success):
                    let username = success.split(separator: ":").first!
                    self.didCompleteLogin(user: .init(username: String(username), password: ""))
                case .failure(let failure):
                    self.errorMessage = failure.localizedDescription
                }
            }
        }
    }
    
    /// Turns on or off biometrics login
    func toggleBiometrics(state: Bool) {
        if state {
            if let username = lastLoggedInUser {
                try? biometricLogin.saveBiometricData("\(username):-")
            }
        } else {
            try? biometricLogin.disableBiometrics()
        }
    }
    
    /// Schedules the access token for expiry and logs the user out after token expires
    private func scheduleExpiryCheck(token: AccessToken) {
        timer?.invalidate()

        let interval = token.expireIn.timeIntervalSinceNow
        /// Log out the user if token is already expired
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
        let accessToken = AccessToken(timeToLive: tokenLifeSpanMinutes)
        securedStorage.put(key: Self.accessTokenKey, data: accessToken)
        accessTokenIsAvailable(token: accessToken)
    }
    
    func logoutUser() {
        securedStorage.delete(key: Self.accessTokenKey)
        isAuthenticated = false
    }
}

struct TestUserCombination: Hashable {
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
