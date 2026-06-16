//
//  FormFieldContext.swift
//  IBITest
//

import SwiftUI

struct FormFieldContext {
    /// Two-way binding to the field's value in FormManager.
    var value: Binding<String>
    /// Whether this field currently has keyboard focus.
    var isFocused: Bool
    /// Called by the field view when it wants to claim / release focus.
    var setFocused: (Bool) -> Void
    /// Validators the field view wants to register.
    var registerValidators: ([Validator]) -> Void
}
