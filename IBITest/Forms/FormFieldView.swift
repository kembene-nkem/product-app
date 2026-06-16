//
//  FormFieldView.swift
//  IBITest
//
//  Created by Kembene Nkem on 16/06/2026.
//

import SwiftUI

struct FormFieldView<Content: View>: View {
    
    let fieldName: String
    let label: LocalizedStringResource?
    let fieldView: ValueProvider<Content>
    
    @EnvironmentObject private var formManager: FormManager
    
    // FormFieldView owns the focus state on behalf of any field in its subtree.
    @State private var focused: Bool = false
    @State private var hadFocus = false

    // Local mirror of the field value so the binding stays stable.
    @State private var localValue: String = ""

    private var errors: [String] { formManager.fieldErrors[fieldName] ?? [] }
    
    
    var body: some View {
        VStack(alignment: .leading) {
            if let label {
                Text(label)
                    .padding(.bottom, 10)
            }
            Group {
                fieldView()
                    .padding(.horizontal, 5)
                    .padding(.vertical, 10)
            }
            .background(borderView)
            if let error = errors.first {
                Label(LocalizedStringKey(error), systemImage: "exclamationmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.red)
                    .padding(.top, 2)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                
//                VStack(alignment: .leading, spacing: 2) {
//                    ForEach(errors, id: \.self) { error in
//                        
//                    }
//                }
                
            }
        }
        .animation(.easeInOut(duration: 0.2), value: errors)
        // Seed local value once from FormManager.
        .onAppear {
            localValue = formManager.fieldValues[fieldName] ?? ""
        }
        // Push local edits into FormManager.
        .onChange(of: localValue) { new in
            formManager.setValue(new, for: fieldName)
        }
        // Pull resets from FormManager (e.g. clear form).
        .onChange(of: formManager.fieldValues[fieldName]) { new in
            let newValue = new ?? ""
            if newValue != localValue { localValue = newValue }
        }
        // Validate on blur; clear stale errors on focus.
        .onChange(of: focused) { isFocused in
            if isFocused {
                hadFocus = true
                formManager.clearErrors(for: fieldName)
            } else if hadFocus {
                formManager.validateField(fieldName)
            }
        }
        // Inject context so any field view in the subtree can bind to it.
        .environment(
            \.formFieldContext,
            FormFieldContext(
                value: $localValue,
                isFocused: focused,
                setFocused: {
                    focused = $0
                },
                registerValidators: { formManager.register($0, for: fieldName) }
            )
        )
        .environment(\.ibiFormFieldName, fieldName)
    }
    
    var borderView: some View {
        RoundedRectangle(cornerRadius: 6)
            .stroke(Color.gray, lineWidth: 1)
    }
}

#Preview {
    let manager = FormManager()
    manager.fieldErrors["sample"] = ["Thre was an issue"]
    manager.fieldValues["sample"] = "er"
    return FormFieldView(fieldName: "sample", label: "Welcome") {
        InputTextfield()
    }
    .environmentObject(manager)
    .padding()
}
