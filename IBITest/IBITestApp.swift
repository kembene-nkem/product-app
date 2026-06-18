//
//  IBITestApp.swift
//  IBITest
//

import SwiftUI
import CoreData

@main
struct IBITestApp: App {
    let persistenceController = PersistenceController.shared
    @StateObject private var appSettings: AppSettings
    @StateObject private var auth: AuthManager

    init() {
        DIContainer.registerID(container: DIContainer.shared)
        _auth = StateObject(wrappedValue: DI.resolve(AuthManager.self))
        _appSettings = StateObject(wrappedValue: DI.resolve(AppSettings.self))
    }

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
