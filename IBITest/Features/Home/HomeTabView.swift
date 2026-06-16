//
//  HomeTabView.swift
//  IBITest
//

import SwiftUI

enum HomeTab {
    case home, settings
}

struct HomeTabView: View {
    @State private var selectedTab: HomeTab = .home

    var body: some View {
        selectedContent
            .safeAreaInset(edge: .bottom, spacing: 0) {
                CustomTabBar(selectedTab: $selectedTab)
            }
    }

    @ViewBuilder
    private var selectedContent: some View {
        switch selectedTab {
        case .home:
            ProductListView()
        case .settings:
            SettingsView()
        }
    }
}

private struct CustomTabBar: View {
    @Binding var selectedTab: HomeTab

    var body: some View {
        HStack(spacing: 0) {
            TabBarButton(
                tab: .home,
                icon: "house.fill",
                label: "Home",
                selectedTab: $selectedTab
            )
            TabBarButton(
                tab: .settings,
                icon: "gear",
                label: "Settings",
                selectedTab: $selectedTab
            )
        }
        .frame(height: 52)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
    }
}

private struct TabBarButton: View {
    let tab: HomeTab
    let icon: String
    let label: LocalizedStringResource
    @Binding var selectedTab: HomeTab

    private var isSelected: Bool { selectedTab == tab }

    var body: some View {
        Button {
            selectedTab = tab
        } label: {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: isSelected ? .semibold : .regular))
                Text(label)
                    .font(.caption2)
            }
            .foregroundStyle(isSelected ? Color.accentColor : .secondary)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.15), value: isSelected)
    }
}
