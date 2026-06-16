//
//  InputTextfield.swift
//  IBITest
//
//  Created by Kembene Nkem on 16/06/2026.
//
import SwiftUI

struct InputTextfield: View {
    
    @Environment(\.formFieldContext) private var ctx
    @Environment(\.ibiFormFieldName) public var fieldName: String
    
    @FocusState private var isFocused: Bool
    
    var config: Config = .init()
    
    var body: some View {
        Group {
            if config.isSecured {
                SecureField("", text: ctx.value)
            } else {
                TextField("", text: ctx.value)
            }
        }
        .focused($isFocused)
        .onChange(of: isFocused) { newValue in
            ctx.setFocused(newValue)
        }
    }
    
    public struct Config {
      var isSecured = false
      public init(isSecured: Bool = false) {
        self.isSecured = isSecured
      }
    }
    
}

//public protocol SwiftlyField: View {
//    associatedtype Field : View
//    associatedtype Value: Equatable
//
//    var fieldInternalValue: Value { get }
//
//    @ViewBuilder
//    func makeInteractiveBody() -> Self.Field
//}
//
//extension SwiftlyField {
//    public func buildField<Content: View>(builder: @escaping () -> Content) -> some View {
//      validateFieldType {
//        builder()
//      }
//      .preference(key: SwiftlyFormFieldUsesFocusableField.self, value: usesFocusableField())
//    }
//}
//
//public extension SwiftlyField {
//    @MainActor
//    var body: some View {
//        wrapWithDefaultHandler {
//            buildField {
//                makeInteractiveBody(configuration: SwiftlyFieldConfiguration(fieldState: getFieldState()!))
//            }
//        }
//    }
//
//    func validateFieldType<Content: View>(builder: @escaping () -> Content) -> some View {
//        builder()
//    }
//
//    @MainActor
//    func wrapWithDefaultHandler<T: View>(view: () -> T) -> some View {
//        view()
//          .onChange(of: fieldInternalValue) { new in
//            onInternalFieldValueChanged(value: new)
//          }
//    }
//}
