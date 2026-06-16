//
//  KeychainService.swift
//  IBITest
//
import Foundation

enum KeychainError: Error {
    case encodingFailed
    case decodingFailed
    case accessControlCreationFailed
    case unexpectedStatus(OSStatus)
}

class KeychainService {
    let service: String
    let account: String
    
    init(service: String = "com.ibi.generic.version.1", account: String = "general") {
        self.service = service
        self.account = account
    }
    
    func effectiveKey(key: String) -> String {
        return "\(account)_\(key)"
    }
    
    func read<T: Codable>(_ type: T.Type, key: String) throws -> T? {
        guard let data = read(key: key) else {
            return nil
        }

        return try JSONDecoder().decode(T.self, from: data)
    }
    
    func readString(key: String) throws -> String? {

        guard let data = read(key: key) else {
            return nil
        }

        return String(data: data, encoding: .utf8)
    }
    
    func read(key: String) -> Data? {
        let account = effectiveKey(key: key)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?

        let status = SecItemCopyMatching(
            query as CFDictionary,
            &result
        )

        guard
            status == errSecSuccess,
            let data = result as? Data
        else {
            return nil
        }

        return data
    }
    
    @discardableResult
    func deleteItem(key: String) -> Bool {
        let account = effectiveKey(key: key)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        let status = SecItemDelete(
            query as CFDictionary
        )

        return status == errSecSuccess ||
               status == errSecItemNotFound
    }
    
    func save(string: String, key: String) throws {
        guard let data = string.data(using: .utf8) else {
            throw KeychainError.encodingFailed
        }

        try save(data, key: key)
    }
    
    func save<T: Codable>(_ value: T, key: String) throws {
        
        let data = try JSONEncoder().encode(value)
        try save(data, key: key)
    }
    
    func saveAny(_ value: Any?, key: String) throws {
        switch value {
        case let value as String:
            try save(string: value, key: key)

        case let value as Int:
            try save(value, key: key)

        case let value as Double:
            try save(value, key: key)

        case let value as Bool:
            try save(value, key: key)

        case let value as Data:
            try save(value, key: key)

        case let value as any Codable:
            try save(value, key: key)

        case nil:
            deleteItem(key: key)

        default:
            throw KeychainError.encodingFailed
        }
    }
    
    func save(_ value: Data, key: String) throws {
        let account = effectiveKey(key: key)

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: value,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        SecItemDelete(query as CFDictionary)

        let status = SecItemAdd(query as CFDictionary, nil)

        guard status == errSecSuccess else {
            throw NSError(domain: NSOSStatusErrorDomain,
                          code: Int(status))
        }
    }
    
}

extension KeychainService: SimpleStorage {
    func delete(key: String) {
        deleteItem(key: key)
    }
    
    func put(key: String, data: Any?) {
        try? saveAny(data, key: key)
    }
    
    func getInteger(key: String) -> Int {
        (try? read(Int.self, key: key)) ?? 0
    }
    
    func getDouble(key: String) -> Double {
        (try? read(Double.self, key: key)) ?? 0
    }
    
    func getString(key: String) -> String? {
        try? readString(key: key)
    }
    
    func getBool(key: String) -> Bool {
        (try? read(Bool.self, key: key)) ?? false
    }
    
    func get<T: Codable>(_ type: T.Type, key: String) -> T? {
        try? read(type, key: key)
    }
    
}

//struct AnyCodable: Codable {
//
//    let value: Any
//
//    init(_ value: Any) {
//        self.value = value
//    }
//
//    func encode(to encoder: Encoder) throws {
//
//        var container = encoder.singleValueContainer()
//
//        switch value {
//
//        case let value as String:
//            try container.encode(value)
//
//        case let value as Int:
//            try container.encode(value)
//
//        case let value as Double:
//            try container.encode(value)
//
//        case let value as Bool:
//            try container.encode(value)
//
//        case let value as any Encodable:
//            try container.encode(value)
//
//        default:
//            throw EncodingError.invalidValue(
//                value,
//                EncodingError.Context(
//                    codingPath: [],
//                    debugDescription: "Unsupported type"
//                )
//            )
//        }
//    }
//
//    init(from decoder: Decoder) throws {
//
//        let container = try decoder.singleValueContainer()
//
//        if let value = try? container.decode(String.self) {
//            self.value = value
//        } else if let value = try? container.decode(Int.self) {
//            self.value = value
//        } else if let value = try? container.decode(Double.self) {
//            self.value = value
//        } else if let value = try? container.decode(Bool.self) {
//            self.value = value
//        } else {
//            throw DecodingError.dataCorruptedError(
//                in: container,
//                debugDescription: "Unsupported type"
//            )
//        }
//    }
//}
