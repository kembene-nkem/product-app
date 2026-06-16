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
    @StateObject private var appSettings = AppSettings()

    var body: some Scene {
        WindowGroup {
            Group {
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
            .environmentObject(appSettings)
            .preferredColorScheme(appSettings.colorScheme)
            .environment(\.locale, appSettings.language.locale)
//            .environment(\.layoutDirection, appSettings.language.layoutDirection)
        }
    }
}
