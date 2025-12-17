//
//  ContentView.swift
//  FAULT
//
//  Main content view with tab navigation
//

import SwiftUI

struct ContentView: View {
    @State private var selectedTab: Tab = .play
    
    enum Tab: String, CaseIterable {
        case results = "Results"
        case play = "Play"
        case rewards = "Rewards"
        case profile = "Profile"
        
        var iconName: String {
            switch self {
            case .results: return "list.bullet.clipboard"
            case .play: return "gamecontroller.fill"
            case .rewards: return "gift.fill"
            case .profile: return "person.fill"
            }
        }
    }
    
    var body: some View {
        ZStack(alignment: .bottom) {
            // Nebula Background
            NebulaBackground()
            
            // Main Content
            Group {
                switch selectedTab {
                case .results:
                    ResultsView()
                case .play:
                    PlayView()
                case .rewards:
                    RewardsView()
                case .profile:
                    ProfileView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            
            // Custom Tab Bar
            CustomTabBar(selectedTab: $selectedTab)
        }
        .edgesIgnoringSafeArea(.bottom)
    }
}

struct CustomTabBar: View {
    @Binding var selectedTab: ContentView.Tab
    
    var body: some View {
        HStack(spacing: 0) {
            ForEach(ContentView.Tab.allCases, id: \.self) { tab in
                TabBarButton(
                    tab: tab,
                    isSelected: selectedTab == tab
                ) {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        selectedTab = tab
                    }
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 12)
        .padding(.bottom, 28)
        .background(
            ZStack {
                // Glass effect
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .opacity(0.8)
                
                // Gradient overlay
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.5),
                        Color.black.opacity(0.7)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                
                // Top border glow
                VStack {
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [AppTheme.primaryBlue.opacity(0.3), Color.clear],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(height: 1)
                    Spacer()
                }
            }
        )
    }
}

struct TabBarButton: View {
    let tab: ContentView.Tab
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: tab.iconName)
                    .font(.system(size: 22, weight: isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected ? AppTheme.primaryBlue : AppTheme.textMuted)
                
                Text(tab.rawValue)
                    .font(.system(size: 10, weight: isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected ? AppTheme.primaryBlue : AppTheme.textMuted)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - Currency Header

struct CurrencyHeader: View {
    @EnvironmentObject var userManager: UserManager
    
    var body: some View {
        HStack(spacing: 12) {
            // Gold
            CurrencyBadge(
                iconName: "crown.fill",
                value: "\(userManager.currentUser.goldBalance)",
                maxValue: "/50",
                color: AppTheme.goldColor
            )
            
            // Coins
            CurrencyBadge(
                iconName: "circle.fill",
                value: "\(userManager.currentUser.coinBalance)",
                color: AppTheme.coinColor
            )
            
            // Cash
            CurrencyBadge(
                iconName: "dollarsign.circle.fill",
                value: userManager.currentUser.formattedCashBalance,
                color: AppTheme.cashColor
            )
            
            // Add funds button
            Button(action: {
                // TODO: Open add funds sheet
            }) {
                Image(systemName: "plus.circle.fill")
                    .font(.title2)
                    .foregroundColor(AppTheme.primaryBlue)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            ZStack {
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .opacity(0.6)
                
                Rectangle()
                    .fill(Color.black.opacity(0.4))
            }
        )
    }
}

struct CurrencyBadge: View {
    let iconName: String
    let value: String
    var maxValue: String? = nil
    let color: Color
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: iconName)
                .font(.system(size: 14))
                .foregroundColor(color)
                .shadow(color: color.opacity(0.5), radius: 4)
            
            HStack(spacing: 0) {
                Text(value)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(AppTheme.textPrimary)
                
                if let maxValue = maxValue {
                    Text(maxValue)
                        .font(.system(size: 12))
                        .foregroundColor(AppTheme.textMuted)
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(Color.black.opacity(0.4))
                .overlay(
                    Capsule()
                        .stroke(Color.white.opacity(0.1), lineWidth: 0.5)
                )
        )
    }
}

#Preview {
    ContentView()
        .environmentObject(UserManager())
        .environmentObject(GameManager())
}
