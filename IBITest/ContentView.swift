//
//  ContentView.swift
//  IBITest
//

import SwiftUI
import CoreData

struct ContentView: View {
    var body: some View {
        HomeTabView()
    }
}

#Preview {
    ContentView()
        .environmentObject(AppSettings())
        .environmentObject(
            AuthManager(
                biometrics: LABiometricAuthService(purpose: .login),
                preferenceStorage: UserDefaults.standard,
                securedStorage: KeychainService()
            )
        )
}
