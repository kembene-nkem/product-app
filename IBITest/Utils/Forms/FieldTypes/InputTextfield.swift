//
//  InputTextfield.swift
//  IBITest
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
        .onChange(of: ctx.isFocused) { newValue in
            isFocused = newValue
        }
    }
    
    public struct Config {
      var isSecured = false
      public init(isSecured: Bool = false) {
        self.isSecured = isSecured
      }
    }
    
}

struct MultiLineTextField: View {
    @Environment(\.formFieldContext) private var ctx
    
    @FocusState private var isFocused: Bool
    var config: Config = .init()
    
    var body: some View {
        Group {
            TextEditor(text: ctx.value)
                .frame(height: config.height)
        }
        .focused($isFocused)
        .onChange(of: isFocused) { newValue in
            ctx.setFocused(newValue)
        }
        .onChange(of: ctx.isFocused) { newValue in
            isFocused = newValue
        }
    }
    
    public struct Config {
        var height: CGFloat = 100
    }
}
