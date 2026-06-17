//
//  FormManager.swift
//  IBITest
//

import Combine

public class FormManager: ObservableObject {
    @Published public var fieldValues: [String: String] = [:]
    @Published public var fieldErrors: [String: [String]] = [:]
    @Published public var valid = false
    @Published public var focusField: String?

    private var validators: [String: [Validator]] = [:]

    func register(_ newValidators: [Validator], for field: String) {
        validators[field, default: []] += newValidators
    }
    
    func getValue(fieldName: String) -> String? {
        fieldValues[fieldName]
    }
    
    func getValueOrThrow(fieldName: String) throws -> String {
        guard let value = fieldValues[fieldName] else {
            fatalError()
        }
        return value
    }

    func setValue(_ value: String, for field: String) {
        fieldValues[field] = value
    }

    @discardableResult
    func validateField(_ field: String) -> [String] {
        let errors = (validators[field] ?? []).compactMap { $0.validate(fieldValues[field] ?? "") }
        fieldErrors[field] = errors
        valid = fieldErrors.values.allSatisfy { $0.isEmpty }
        return errors
    }

    func clearErrors(for field: String) {
        fieldErrors[field] = []
    }

    @discardableResult
    public func isValid() -> Bool {
        validators.keys.forEach { validateField($0) }
        return fieldErrors.values.allSatisfy { $0.isEmpty }
    }
    
    public func usingDefaultValues(values: [String: String]) {
        fieldValues.merge(values) { current, _ in current }
    }
}
