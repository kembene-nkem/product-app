//
//  LoginView.swift
//  IBITest
//
//  Created by Kembene Nkem on 16/06/2026.
//

import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var auth: AuthManager
    @StateObject var formManager = FormManager()
    
    static let fieldEmail = "email"
    static let fieldPassword = "password"
    
    var disableLoginButton: Bool {
        if auth.isLoading { return true }
        return !formManager.valid
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()

                // ── Logo / branding
                logo

                // ── Fields
                fields

                // ── Error banner
                error

                // ── Primary action
                formAction

                Spacer()
            }
            .environmentObject(formManager)
            .padding(.horizontal, 32)
            .animation(.easeInOut(duration: 0.2), value: auth.errorMessage)
        }.onAppear {
            formManager.usingDefaultValues(values: [
                Self.fieldEmail: auth.lastLoggedInUser ?? ""
            ])
        }
    }
    
    var logo: some View {
        VStack(spacing: 8) {
            Image(systemName: "rectangle.stack.fill")
                .font(.system(size: 48))
                .foregroundStyle(.tint)

            Text("ProductFeed")
                .font(.title.bold())

            Text("Sign in to continue")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
    
    var fields: some View {
        VStack(spacing: 12) {
            FormFieldView(fieldName: "email", label: "Email Address") {
                InputTextfield(config: .init())
                    .validate(
                     .required(),
                     .email(message: "Please enter valid email")
                    )
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .autocorrectionDisabled()
            }
            
            FormFieldView(fieldName: "password", label: "Password") {
                InputTextfield(config: .init(isSecured: true))
                    .validate(
                     .required()
                    )
                    .textContentType(.password)
            }
            
        }
    }
    
    @ViewBuilder
    var error: some View {
        if let error = auth.errorMessage {
            Text(LocalizedStringKey(error))
                .font(.footnote)
                .foregroundStyle(.red)
                .multilineTextAlignment(.center)
                .transition(.opacity)
        }
    }
    
    @ViewBuilder
    var biometricButton: some View {
        if auth.hasEnabledBiometrics, let type = auth.biometricType {
            Button {
                auth.loginWithBiometrics()
            } label: {
                Image(systemName: getImageForBiometric(type: type))
                    .resizable()
                    .scaledToFit()
                    .frame(width: 40)
            }
        }
    }
    
    var passwordButton: some View {
        Button {
            doLogin()
        } label: {
            if auth.isLoading {
                ProgressView()
                    .tint(.white)
                    .frame(maxWidth: .infinity)
            } else {
                Text("Sign In")
                    .frame(maxWidth: .infinity)
            }
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .disabled(disableLoginButton)
    }
    
    var formAction: some View {
        HStack {
            biometricButton
            passwordButton
        }
    }
    
    func doLogin() {
        if !formManager.isValid() {
            return
        }
        guard let email = formManager.getValue(fieldName: Self.fieldEmail),
              let password = formManager.getValue(fieldName: Self.fieldPassword)
        else {
            return
        }
        Task {
            await auth.login(email: email, password: password)
        }
    }
    
    func getImageForBiometric(type: BiometricType) -> String {
        switch type {
        case .facial:
            return "faceid"
        case .optical:
            return "opticid"
        case .fingerprint:
            return "touchid"
        default:
            return ""
        }
    }
}

#Preview {
    LoginView()
        .environmentObject(
            AuthManager(
                biometrics: LABiometricAuthService(purpose: .login),
                preferenceStorage: UserDefaults.standard,
                securedStorage: KeychainService()
            )
        )
}
