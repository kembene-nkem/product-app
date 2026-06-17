//
//  LABiometricAuthService.swift
//  IBITest
//
import LocalAuthentication

final class LABiometricAuthService: BiometricAuthService {
    private let service: String
    private let purpose: BiometricPurpose
    private var account: String { purpose.rawValue }
    
    init(service: String = "com.ibi.version.1", purpose: BiometricPurpose) {
        self.purpose = purpose
        self.service = service
    }
    
    func canUseBiometrics() -> Result<BiometricType, BiometricAuthError> {
        let context = LAContext()
        var error: NSError?

        let canEvaluate = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)

        guard canEvaluate else {
            if let laError = error as? LAError {
                switch laError.code {
                case .passcodeNotSet:
                    return .failure(.noPasscode)
                case .biometryNotEnrolled:
                    return .failure(.notEnrolled)
                default:
                    return .failure(.notAvailable)
                }
            }
            return .failure(.notAvailable)
        }
        let type = context.biometryType.asBiometricType
        
        if type == .none {
            return .failure(.notAvailable)
        }

        return .success(type)
    }
    
    func saveBiometricData(_ secret: String) throws {
        var error: Unmanaged<CFError>?

        guard let accessControl = SecAccessControlCreateWithFlags(
            nil,
            kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly,
            [.biometryCurrentSet],
            &error
        ) else {
            throw error?.takeRetainedValue() as Error? ?? BiometricAuthError.authFailed
        }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: secret.data(using: .utf8)!,
            kSecAttrAccessControl as String: accessControl
        ]

        SecItemDelete(query as CFDictionary)

        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw BiometricAuthError.authFailed
        }
    }
    
    func authenticateUser(
        prompt: String?,
        completion: @escaping (Result<String, BiometricAuthError>) -> Void
    ) {
        DispatchQueue.global(qos: .userInitiated).async {
            let context = LAContext()
            context.localizedCancelTitle = "Cancel"
            context.localizedReason = self.purpose.contextMessage

            let query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: self.service,
                kSecAttrAccount as String: self.account,
                kSecReturnData as String: true,
                kSecUseAuthenticationContext as String: context
            ]

            var item: CFTypeRef?
            let status = SecItemCopyMatching(query as CFDictionary, &item)

            DispatchQueue.main.async {
                switch status {
                case errSecSuccess:
                    guard let data = item as? Data, let result = String(data: data, encoding: .utf8) else {
                        completion(.failure(.unexpectedData))
                        return
                    }
                    completion(.success(result))

                case errSecItemNotFound:
                    completion(.failure(.itemNotFound))

                case errSecAuthFailed, errSecUserCanceled, errSecInteractionNotAllowed:
                    completion(.failure(.authFailed))

                default:
                    completion(.failure(.authFailed))
                }
            }
        }
    }
    
    func disableBiometrics() throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw BiometricAuthError.authFailed
        }
    }
    
    func isBiometricsEnabled() -> (enabled: Bool, type: BiometricType?) {
        let canUse = canUseBiometrics()
        var type: BiometricType
        do {
            type = try canUse.get()
        } catch {
            return (false, nil)
        }
        
        let context = LAContext()
        context.interactionNotAllowed = true
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnAttributes as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
            kSecUseAuthenticationContext as String: context
        ]

        let status = SecItemCopyMatching(query as CFDictionary, nil)
        switch status {
        case errSecSuccess:
            return (true, type)
        case errSecItemNotFound:
            return (false, nil)
        case errSecInteractionNotAllowed:
            return (true, type)
        default:
            return (false, nil)
        }
    }
}

fileprivate extension LABiometryType {
    var asBiometricType: BiometricType {
        switch self {
        case .touchID:
            return .fingerprint
        case .faceID:
            return .facial
        case .opticID:
            return .optical
        default:
            return .none
        }
    }
}
