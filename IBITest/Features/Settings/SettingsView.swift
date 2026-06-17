//
//  SettingsView.swift
//  IBITest
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var auth: AuthManager
    @EnvironmentObject private var appSettings: AppSettings

    var body: some View {
        NavigationStack {
            List {
                Section("Language") {
                    Picker("Language", selection: $appSettings.language) {
                        ForEach(AppLanguage.allCases, id: \.self) { lang in
                            Text(lang.displayName).tag(lang)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowInsets(.init(top: 10, leading: 16, bottom: 10, trailing: 16))
                }

                Section("Appearance") {
                    Toggle(isOn: $appSettings.isDarkMode) {
                        Label(
                            appSettings.isDarkMode ? "Dark Mode" : "Light Mode",
                            systemImage: appSettings.isDarkMode ? "moon.fill" : "sun.max.fill"
                        )
                    }
                }
                
                if let type = auth.biometricType, type != .none {
                    Section("Biometrics Login") {
                        Toggle(isOn: Binding(get: {
                            auth.hasEnabledBiometrics
                        }, set: { val in
                            auth.toggleBiometrics(state: val)
                        })) {
                            Label(
                                "Login with Biometrics",
                                systemImage: type.imageName
                            )
                        }
                    }
                }

                Section {
                    Button(role: .destructive) {
                        auth.logoutUser()
                    } label: {
                        Label("Logout", systemImage: "rectangle.portrait.and.arrow.right")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }
}
