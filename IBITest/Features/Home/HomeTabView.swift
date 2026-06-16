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
    var tabBarHeight: CGFloat = 52
    var body: some View {
        ZStack {
            selectedContent
                .safeAreaInset(edge: .bottom) {
                    CustomTabBar(selectedTab: $selectedTab).padding(.bottom, 10)
                }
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
        Group {
            Group {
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
                .padding(.vertical, 10)
                .padding(.horizontal, 10)
            }
            .frame(alignment: .center)
            .background(
                RoundedRectangle(cornerRadius: 52).foregroundStyle(Color.accentColor)
            )
        }
        .frame(maxWidth: .infinity)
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
            .foregroundStyle(isSelected ? Color.white : .white.opacity(0.5))
            .frame(width: 80, height: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.15), value: isSelected)
    }
}

#Preview {
    HomeTabView()
}
