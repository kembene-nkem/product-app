//
//  BiometricAuthService.swift
//  IBITest
//

enum BiometricAuthError: Error {
    case notAvailable
    case noPasscode
    case notEnrolled
    case authFailed
    case itemNotFound
    case unexpectedData
}

enum BiometricType {
    case facial
    case fingerprint
    case optical
    case none
    
    var imageName: String {
        switch self {
        case .facial:
            return "faceid"
        case .optical:
            return "opticid"
        case .fingerprint:
            return "touchid"
        default:
            return ""
        }
    }
}

enum BiometricPurpose: String {
    case login = "biometric-loging"
    
    var contextMessage: String {
        switch self {
        case .login:
            return "Authenticate to login"
        }
    }
}

protocol BiometricAuthService {
    func authenticateUser(prompt: String?,completion: @escaping (Result<String, BiometricAuthError>) -> Void)
    func canUseBiometrics() -> Result<BiometricType, BiometricAuthError>
    func saveBiometricData(_ secret: String) throws
    func disableBiometrics() throws
    func isBiometricsEnabled() -> (enabled: Bool, type: BiometricType?)
}


