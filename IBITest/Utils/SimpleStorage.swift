//
//  SimpleStorage.swift
//  IBITest
//
import Foundation

protocol SimpleStorage {
    func put(key: String, data: Any?)
    func delete(key: String)
    func getInteger(key: String) -> Int
    func getDouble(key: String) -> Double
    func getString(key: String) -> String?
    func getBool(key: String) -> Bool
    func get<T: Codable>(_ type: T.Type, key: String) -> T?
}

extension UserDefaults: SimpleStorage {
    func put(key: String, data: Any?) {
        guard let data else {
            removeObject(forKey: key)
            return
        }

        if let value = data as? String {
            set(value, forKey: key)
        } else if let value = data as? Int {
            set(value, forKey: key)
        } else if let value = data as? Double {
            set(value, forKey: key)
        } else if let value = data as? Bool {
            set(value, forKey: key)
        } else if let encodable = data as? Encodable {
            let encoded = try? JSONEncoder().encode(encodable)
            set(encoded, forKey: key)
        } else {
            set(data, forKey: key)
        }
    }
    func delete(key: String) {self.removeObject(forKey: key) }
    func getInteger(key: String) -> Int { self.integer(forKey: key) }
    func getDouble(key: String) -> Double { self.double(forKey: key) }
    func getString(key: String) -> String? { self.string(forKey: key) }
    func getBool(key: String) -> Bool { self.bool(forKey: key) }
    func get<T: Codable>(_ type: T.Type, key: String) -> T? {
        guard let item = self.getString(key: key), let data = item.data(using: .utf8) else {
            return nil
        }
        return try? JSONDecoder().decode(T.self, from: data)
    }
}
