//
//  IBITestApp.swift
//  IBITest
//
//  Created by Kembene Nkem on 16/06/2026.
//

import SwiftUI
import CoreData

@main
struct IBITestApp: App {
    let persistenceController = PersistenceController.shared
    @StateObject private var auth = AuthManager(
        biometrics: LABiometricAuthService(purpose: .login),
        preferenceStorage: UserDefaults.standard,
        securedStorage: KeychainService()
    )

    var body: some Scene {
        WindowGroup {
            if auth.isAuthenticated {
                ContentView()
                    .environment(
                        \.managedObjectContext,
                         persistenceController.container.viewContext
                    )
                    .environmentObject(auth)
            } else {
                LoginView()
                    .environmentObject(auth)
            }
        }
    }
}
