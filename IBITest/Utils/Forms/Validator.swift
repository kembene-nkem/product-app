//
//  Validator.swift
//  IBITest
//

import Foundation
import SwiftUI

// MARK: - Validator

public struct Validator {
    public let id: String
    public let validate: (String) -> String?

    public init(id: String, validate: @escaping (String) -> String?) {
        self.id = id
        self.validate = validate
    }

    public static func required(message: String = "This field is required") -> Validator {
        Validator(id: "required") {
            $0.trimmingCharacters(in: .whitespaces).isEmpty ? message : nil
        }
    }

    public static func minLength(_ n: Int, message: String? = nil) -> Validator {
        Validator(id: "minLength_\(n)") {
            $0.count < n ? (message ?? "Must be at least \(n) characters") : nil
        }
    }

    public static func email(message: String = "Enter a valid email address") -> Validator {
        Validator(id: "email") {
            NSPredicate(format: "SELF MATCHES %@", #"^[A-Z0-9a-z._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$"#)
                .evaluate(with: $0) ? nil : message
        }
    }
}

// MARK: - .validate() modifier
// Attaches to any View inside a FormFieldView; registers validators on appearance.

private struct ValidateModifier: ViewModifier {
    @Environment(\.formFieldContext) private var ctx
    let validators: [Validator]

    func body(content: Content) -> some View {
        content.onAppear { ctx.registerValidators(validators) }
    }
}

public extension View {
    func validate(_ validators: Validator...) -> some View {
        modifier(ValidateModifier(validators: validators))
    }
}
