//
//  ContentView.swift
//  IBITest
//
//  Created by Kembene Nkem on 16/06/2026.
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
