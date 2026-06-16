//
//  EnvironmentValues.swift
//  IBITest
//
//  Created by Kembene Nkem on 16/06/2026.
//

import SwiftUI

private struct IBIFormFieldName: EnvironmentKey {
    // 1
  static let defaultValue: String = ""
}

private struct FormFieldContextKey: EnvironmentKey {
    static let defaultValue: FormFieldContext = FormFieldContext(
        value: .constant(""),
        isFocused: false,
        setFocused: { _ in },
        registerValidators: { _ in }
    )
}

extension EnvironmentValues {
    var ibiFormFieldName: String {
        get { self[IBIFormFieldName.self] }
        set { self[IBIFormFieldName.self] = newValue }
    }
    
    var formFieldContext: FormFieldContext {
        get { self[FormFieldContextKey.self] }
        set { self[FormFieldContextKey.self] = newValue }
    }
}


public struct EnvironmentChangeListener<Value>: ViewModifier where Value: Equatable {
  @Environment(\.self) private var environmentValues
  @State private var previousValue: Value
  
  let keyPath: KeyPath<EnvironmentValues, Value>
  let onChange: (Value) -> Void
  
  init(keyPath: KeyPath<EnvironmentValues, Value>, onChange: @escaping (Value) -> Void) {
    self.keyPath = keyPath
    self.onChange = onChange
    self._previousValue = State(wrappedValue: EnvironmentValues()[keyPath: keyPath])
  }
  
  public func body(content: Content) -> some View {
      content
      .onChange(of: environmentValues[keyPath: keyPath]) { newValue in
          if newValue != previousValue {
            previousValue = newValue
            onChange(newValue)
          }
      }
  }
  
}

public extension View {
    func onEnvironmentChange<Value>(
        keyPath: KeyPath<EnvironmentValues, Value>,
        perform action: @escaping (Value) -> Void
    ) -> some View where Value: Equatable {
        self.modifier(EnvironmentChangeListener(keyPath: keyPath, onChange: action))
    }
}
