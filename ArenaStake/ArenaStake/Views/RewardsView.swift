//
//  RewardsView.swift
//  FAULT
//
//  Rewards and daily bonuses view
//

import SwiftUI

struct RewardsView: View {
    @EnvironmentObject var userManager: UserManager
    @State private var selectedTab: RewardTab = .daily
    
    enum RewardTab: String, CaseIterable {
        case daily = "Daily"
        case achievements = "Achievements"
        case vip = "VIP"
    }
    
    var body: some View {
        ZStack(alignment: .top) {
            ScrollView {
                VStack(spacing: 20) {
                    // Spacer for header
                    Color.clear.frame(height: 60)
                    
                    // Rewards Header
                    RewardsHeader()
                    
                    // Tab Selector
                    RewardsTabSelector(selectedTab: $selectedTab)
                    
                    // Content based on selected tab
                    switch selectedTab {
                    case .daily:
                        DailyRewardsContent()
                    case .achievements:
                        AchievementsContent()
                    case .vip:
                        VIPContent()
                    }
                    
                    // Bottom padding
                    Color.clear.frame(height: 100)
                }
                .padding(.horizontal, 16)
            }
            
            // Currency Header
            CurrencyHeader()
        }
    }
}

// MARK: - Rewards Header

struct RewardsHeader: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "gift.fill")
                .font(.system(size: 50))
                .foregroundColor(AppTheme.primaryBlue)
            
            Text("Rewards Center")
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(AppTheme.textPrimary)
            
            Text("Claim your daily rewards and complete achievements")
                .font(.subheadline)
                .foregroundColor(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                colors: [AppTheme.primaryBlue.opacity(0.3), AppTheme.cardBackground],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .cornerRadius(20)
    }
}

// MARK: - Tab Selector

struct RewardsTabSelector: View {
    @Binding var selectedTab: RewardsView.RewardTab
    
    var body: some View {
        HStack(spacing: 0) {
            ForEach(RewardsView.RewardTab.allCases, id: \.self) { tab in
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        selectedTab = tab
                    }
                }) {
                    Text(tab.rawValue)
                        .font(.subheadline)
                        .fontWeight(selectedTab == tab ? .semibold : .regular)
                        .foregroundColor(selectedTab == tab ? AppTheme.textPrimary : AppTheme.textMuted)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            selectedTab == tab ?
                            AppTheme.primaryBlue.opacity(0.3) : Color.clear
                        )
                        .cornerRadius(8)
                }
            }
        }
        .padding(4)
        .background(AppTheme.cardBackground)
        .cornerRadius(12)
    }
}

// MARK: - Daily Rewards Content

struct DailyRewardsContent: View {
    @State private var claimedDays: Set<Int> = []
    
    var body: some View {
        VStack(spacing: 16) {
            // Daily Login Streak
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Daily Login Streak")
                        .font(.headline)
                        .foregroundColor(AppTheme.textPrimary)
                    
                    Spacer()
                    
                    Text("Day 3 / 7")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.primaryBlue)
                }
                
                // Day indicators
                HStack(spacing: 8) {
                    ForEach(1...7, id: \.self) { day in
                        DailyRewardDay(
                            day: day,
                            isClaimed: claimedDays.contains(day),
                            isToday: day == 3,
                            reward: dailyReward(for: day)
                        ) {
                            if day == 3 {
                                claimedDays.insert(day)
                            }
                        }
                    }
                }
            }
            .padding(16)
            .background(AppTheme.cardBackground)
            .cornerRadius(16)
            
            // Free Hourly Reward
            FreeRewardCard(
                title: "Hourly Bonus",
                subtitle: "Available now!",
                rewardAmount: 5,
                rewardType: .coins,
                iconName: "clock.fill"
            )
            
            // Spin the Wheel
            SpinWheelCard()
        }
    }
    
    func dailyReward(for day: Int) -> Int {
        switch day {
        case 1: return 5
        case 2: return 10
        case 3: return 15
        case 4: return 20
        case 5: return 30
        case 6: return 40
        case 7: return 100
        default: return 5
        }
    }
}

struct DailyRewardDay: View {
    let day: Int
    let isClaimed: Bool
    let isToday: Bool
    let reward: Int
    let onClaim: () -> Void
    
    var body: some View {
        Button(action: {
            if isToday && !isClaimed {
                onClaim()
            }
        }) {
            VStack(spacing: 4) {
                Text("Day \(day)")
                    .font(.caption2)
                    .foregroundColor(AppTheme.textSecondary)
                
                ZStack {
                    Circle()
                        .fill(backgroundColor)
                        .frame(width: 36, height: 36)
                    
                    if isClaimed {
                        Image(systemName: "checkmark")
                            .font(.caption)
                            .foregroundColor(.white)
                    } else {
                        Image(systemName: "circle.fill")
                            .font(.caption)
                            .foregroundColor(isToday ? .white : AppTheme.coinColor)
                    }
                }
                
                Text("+\(reward)")
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .foregroundColor(AppTheme.coinColor)
            }
        }
        .disabled(!isToday || isClaimed)
    }
    
    var backgroundColor: Color {
        if isClaimed {
            return AppTheme.successGreen
        } else if isToday {
            return AppTheme.primaryBlue
        } else {
            return AppTheme.backgroundSecondary
        }
    }
}

struct FreeRewardCard: View {
    let title: String
    let subtitle: String
    let rewardAmount: Int
    let rewardType: EntryType
    let iconName: String
    
    var body: some View {
        HStack {
            Image(systemName: iconName)
                .font(.title)
                .foregroundColor(AppTheme.primaryBlue)
                .frame(width: 50)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }
            
            Spacer()
            
            Button(action: {}) {
                HStack(spacing: 4) {
                    Image(systemName: rewardType.iconName)
                        .font(.caption)
                    Text("+\(rewardAmount)")
                        .fontWeight(.semibold)
                }
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(AppTheme.primaryBlue)
                )
            }
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .cornerRadius(16)
    }
}

struct SpinWheelCard: View {
    @EnvironmentObject var userManager: UserManager
    @State private var showSpinWheel = false
    @State private var freeSpinsAvailable = 1
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 8) {
                Text("🎰 Lucky Spin")
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                
                Text("Spin the wheel for a chance to win big!")
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
                
                if freeSpinsAvailable > 0 {
                    Text("\(freeSpinsAvailable) free spin available")
                        .font(.caption)
                        .foregroundColor(AppTheme.successGreen)
                } else {
                    Text("No spins available")
                        .font(.caption)
                        .foregroundColor(AppTheme.textMuted)
                }
            }
            
            Spacer()
            
            Button(action: {
                if freeSpinsAvailable > 0 {
                    showSpinWheel = true
                }
            }) {
                Text("Spin!")
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(
                        LinearGradient(
                            colors: freeSpinsAvailable > 0 ? [AppTheme.primaryBlue, AppTheme.accentBlue] : [Color.gray, Color.gray.opacity(0.8)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(25)
            }
            .disabled(freeSpinsAvailable <= 0)
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [AppTheme.primaryBlue.opacity(0.2), AppTheme.cardBackground],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(AppTheme.primaryBlue.opacity(0.5), lineWidth: 1)
        )
        .fullScreenCover(isPresented: $showSpinWheel) {
            LuckySpinView(onSpinComplete: { _ in
                freeSpinsAvailable -= 1
            })
            .environmentObject(userManager)
        }
    }
}

// MARK: - Lucky Spin View

struct LuckySpinView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var userManager: UserManager
    
    let onSpinComplete: (WheelPrize) -> Void
    
    @State private var rotation: Double = 0
    @State private var isSpinning = false
    @State private var wonPrize: WheelPrize?
    @State private var showResult = false
    
    let prizes: [WheelPrize] = [
        WheelPrize(value: 10, type: .coins, color: Color.blue),
        WheelPrize(value: 0.50, type: .cash, color: Color.yellow),
        WheelPrize(value: 50, type: .coins, color: Color.purple),
        WheelPrize(value: 20, type: .coins, color: Color.green),
        WheelPrize(value: 0.50, type: .cash, color: Color.mint),
        WheelPrize(value: 75, type: .coins, color: Color.orange),
        WheelPrize(value: 30, type: .coins, color: Color.pink),
        WheelPrize(value: 0.50, type: .cash, color: Color.teal),
        WheelPrize(value: 100, type: .coins, color: Color(red: 1, green: 0.8, blue: 0)),
        WheelPrize(value: 15, type: .coins, color: Color.indigo),
        WheelPrize(value: 0.50, type: .cash, color: Color.cyan),
        WheelPrize(value: 40, type: .coins, color: Color.red),
    ]
    
    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.05, blue: 0.15),
                    Color(red: 0.1, green: 0.05, blue: 0.2),
                    Color(red: 0.05, green: 0.05, blue: 0.15)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            VStack(spacing: 16) {
                // Header
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark")
                            .font(.title2)
                            .foregroundColor(.white)
                            .padding()
                    }
                    Spacer()
                }
                
                Text("🎰 Lucky Spin")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text("Spin to win coins or cash!")
                    .font(.subheadline)
                    .foregroundColor(.gray)
                
                // Premium Wheel
                ZStack {
                    // Outer glow
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color.yellow.opacity(0.3), Color.orange.opacity(0.1), Color.clear],
                                center: .center,
                                startRadius: 140,
                                endRadius: 200
                            )
                        )
                        .frame(width: 400, height: 400)
                    
                    // Light bulbs ring (outer decoration)
                    ForEach(0..<24, id: \.self) { i in
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        i % 2 == 0 ? Color.yellow : Color.orange,
                                        i % 2 == 0 ? Color.yellow.opacity(0.6) : Color.orange.opacity(0.6)
                                    ],
                                    center: .center,
                                    startRadius: 0,
                                    endRadius: 6
                                )
                            )
                            .frame(width: 12, height: 12)
                            .shadow(color: i % 2 == 0 ? .yellow : .orange, radius: 4)
                            .offset(y: -168)
                            .rotationEffect(.degrees(Double(i) * 15))
                    }
                    
                    // Metallic outer frame
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.85, green: 0.75, blue: 0.55),
                                    Color(red: 0.65, green: 0.55, blue: 0.35),
                                    Color(red: 0.85, green: 0.75, blue: 0.55),
                                    Color(red: 0.55, green: 0.45, blue: 0.25)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 320, height: 320)
                        .shadow(color: .black.opacity(0.5), radius: 15, y: 8)
                    
                    // Inner gold ring
                    Circle()
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color(red: 1, green: 0.9, blue: 0.6),
                                    Color(red: 0.8, green: 0.65, blue: 0.3),
                                    Color(red: 1, green: 0.9, blue: 0.6)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 6
                        )
                        .frame(width: 300, height: 300)
                    
                    // Wheel segments
                    SpinningWheel(prizes: prizes, rotation: rotation)
                        .frame(width: 290, height: 290)
                    
                    // Center hub - outer ring
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.9, green: 0.8, blue: 0.5),
                                    Color(red: 0.7, green: 0.55, blue: 0.25),
                                    Color(red: 0.9, green: 0.8, blue: 0.5)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 80, height: 80)
                        .shadow(color: .black.opacity(0.4), radius: 8, y: 4)
                    
                    // Center hub - inner circle
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color(red: 1, green: 0.95, blue: 0.8),
                                    Color(red: 0.85, green: 0.7, blue: 0.4),
                                    Color(red: 0.6, green: 0.45, blue: 0.2)
                                ],
                                center: .init(x: 0.3, y: 0.3),
                                startRadius: 0,
                                endRadius: 35
                            )
                        )
                        .frame(width: 65, height: 65)
                    
                    // Center gem/button
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color.red.opacity(0.9), Color.red, Color(red: 0.5, green: 0, blue: 0)],
                                center: .init(x: 0.35, y: 0.35),
                                startRadius: 0,
                                endRadius: 20
                            )
                        )
                        .frame(width: 40, height: 40)
                        .overlay(
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [Color.white.opacity(0.6), Color.clear],
                                        startPoint: .topLeading,
                                        endPoint: .center
                                    )
                                )
                                .frame(width: 35, height: 35)
                                .offset(x: -3, y: -3)
                        )
                        .shadow(color: .red.opacity(0.5), radius: 5)
                    
                    // Pointer
                    VStack(spacing: 0) {
                        // Pointer triangle with metallic look
                        ZStack {
                            Triangle()
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            Color(red: 1, green: 0.85, blue: 0.4),
                                            Color(red: 0.85, green: 0.65, blue: 0.2),
                                            Color(red: 1, green: 0.85, blue: 0.4)
                                        ],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: 35, height: 45)
                            
                            Triangle()
                                .fill(
                                    LinearGradient(
                                        colors: [Color.white.opacity(0.5), Color.clear],
                                        startPoint: .top,
                                        endPoint: .center
                                    )
                                )
                                .frame(width: 30, height: 40)
                                .offset(y: -2)
                        }
                        .shadow(color: .black.opacity(0.5), radius: 4, y: 2)
                        
                        Spacer()
                    }
                    .frame(height: 320)
                }
                
                // Spin Button
                Button(action: spinWheel) {
                    Text(isSpinning ? "Spinning..." : "SPIN!")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .frame(width: 200, height: 60)
                        .background(
                            LinearGradient(
                                colors: isSpinning ? [Color.gray, Color.gray.opacity(0.8)] : [AppTheme.primaryBlue, AppTheme.accentBlue],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .cornerRadius(30)
                        .shadow(color: AppTheme.primaryBlue.opacity(0.5), radius: 10)
                }
                .disabled(isSpinning)
                .padding(.top, 10)
                
                Spacer()
            }
            .padding(.horizontal)
            
            // Result overlay
            if showResult, let prize = wonPrize {
                Color.black.opacity(0.7)
                    .ignoresSafeArea()
                    .onTapGesture {
                        dismiss()
                    }
                
                VStack(spacing: 20) {
                    Text("🎉 Congratulations!")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Text("You won")
                        .font(.title2)
                        .foregroundColor(.gray)
                    
                    HStack(spacing: 8) {
                        if prize.type == .cash {
                            Text("$\(String(format: "%.2f", prize.value))")
                                .font(.system(size: 60, weight: .bold))
                                .foregroundColor(AppTheme.cashColor)
                        } else {
                            Image(systemName: "circle.fill")
                                .font(.system(size: 40))
                                .foregroundColor(AppTheme.coinColor)
                            Text("\(Int(prize.value))")
                                .font(.system(size: 60, weight: .bold))
                                .foregroundColor(AppTheme.coinColor)
                        }
                    }
                    
                    Text(prize.type == .cash ? "CASH" : "COINS")
                        .font(.title3)
                        .foregroundColor(.gray)
                    
                    Button(action: { dismiss() }) {
                        Text("Collect")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(width: 200, height: 50)
                            .background(AppTheme.successGreen)
                            .cornerRadius(25)
                    }
                    .padding(.top, 20)
                }
                .padding(40)
                .background(
                    RoundedRectangle(cornerRadius: 30)
                        .fill(Color(red: 0.1, green: 0.1, blue: 0.2))
                )
                .transition(.scale.combined(with: .opacity))
            }
        }
    }
    
    func spinWheel() {
        guard !isSpinning else { return }
        
        isSpinning = true
        HapticManager.shared.mediumImpact()
        
        // Determine winning segment
        let winningIndex = Int.random(in: 0..<prizes.count)
        let segmentAngle = 360.0 / Double(prizes.count)
        
        // Calculate final rotation (multiple full rotations + landing on segment)
        let fullRotations = Double.random(in: 5...8) * 360
        let segmentOffset = Double(winningIndex) * segmentAngle + segmentAngle / 2
        let finalRotation = fullRotations + (360 - segmentOffset) + Double.random(in: -10...10)
        
        // Animate the spin
        withAnimation(.easeOut(duration: 4.0)) {
            rotation += finalRotation
        }
        
        // Show result after spin
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.2) {
            isSpinning = false
            wonPrize = prizes[winningIndex]
            
            // Award the prize
            if let prize = wonPrize {
                if prize.type == .cash {
                    userManager.updateBalance(cash: prize.value)
                } else {
                    userManager.updateBalance(coins: Int(prize.value))
                }
                HapticManager.shared.success()
            }
            
            withAnimation(.spring()) {
                showResult = true
            }
            
            onSpinComplete(prizes[winningIndex])
        }
    }
}

struct WheelPrize {
    let value: Double
    let type: PrizeType
    let color: Color
    
    enum PrizeType {
        case coins
        case cash
    }
    
    var displayText: String {
        if type == .cash {
            return "$\(String(format: "%.2f", value))"
        } else {
            return "\(Int(value))"
        }
    }
}

struct SpinningWheel: View {
    let prizes: [WheelPrize]
    let rotation: Double
    
    var body: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, geometry.size.height)
            let radius = size / 2
            let segmentAngle = 360.0 / Double(prizes.count)
            
            ZStack {
                // Base shadow
                Circle()
                    .fill(Color.black.opacity(0.3))
                    .frame(width: size + 4, height: size + 4)
                    .offset(y: 4)
                
                // Wheel segments
                ZStack {
                    ForEach(0..<prizes.count, id: \.self) { index in
                        WheelSegment(
                            center: CGPoint(x: radius, y: radius),
                            radius: radius,
                            startAngle: Double(index) * segmentAngle,
                            endAngle: Double(index + 1) * segmentAngle,
                            color: prizes[index].color,
                            prize: prizes[index],
                            index: index
                        )
                    }
                }
                .frame(width: size, height: size)
                .clipShape(Circle())
                .rotationEffect(.degrees(rotation))
                
                // Glossy overlay (top shine)
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.25),
                                Color.white.opacity(0.1),
                                Color.clear,
                                Color.clear
                            ],
                            startPoint: .top,
                            endPoint: .center
                        )
                    )
                    .frame(width: size - 4, height: size - 4)
                
                // Inner shadow ring
                Circle()
                    .stroke(
                        LinearGradient(
                            colors: [Color.black.opacity(0.3), Color.clear, Color.black.opacity(0.2)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 4
                    )
                    .frame(width: size - 2, height: size - 2)
            }
        }
    }
}

struct WheelSegment: View {
    let center: CGPoint
    let radius: CGFloat
    let startAngle: Double
    let endAngle: Double
    let color: Color
    let prize: WheelPrize
    let index: Int
    
    // Alternating rich colors for realistic look
    var segmentColor: Color {
        let colors: [Color] = [
            Color(red: 0.8, green: 0.2, blue: 0.2),   // Rich red
            Color(red: 0.95, green: 0.85, blue: 0.4), // Gold
            Color(red: 0.2, green: 0.5, blue: 0.8),   // Royal blue
            Color(red: 0.95, green: 0.85, blue: 0.4), // Gold
            Color(red: 0.6, green: 0.2, blue: 0.6),   // Purple
            Color(red: 0.95, green: 0.85, blue: 0.4), // Gold
            Color(red: 0.2, green: 0.65, blue: 0.4),  // Emerald
            Color(red: 0.95, green: 0.85, blue: 0.4), // Gold
            Color(red: 0.85, green: 0.4, blue: 0.2),  // Orange
            Color(red: 0.95, green: 0.85, blue: 0.4), // Gold
            Color(red: 0.3, green: 0.6, blue: 0.7),   // Teal
            Color(red: 0.95, green: 0.85, blue: 0.4), // Gold
        ]
        return colors[index % colors.count]
    }
    
    var body: some View {
        ZStack {
            // Main segment with 3D gradient
            Path { path in
                path.move(to: center)
                path.addArc(
                    center: center,
                    radius: radius,
                    startAngle: .degrees(startAngle - 90),
                    endAngle: .degrees(endAngle - 90),
                    clockwise: false
                )
                path.closeSubpath()
            }
            .fill(
                RadialGradient(
                    colors: [
                        segmentColor.opacity(1.0),
                        segmentColor.opacity(0.85),
                        segmentColor.opacity(0.7)
                    ],
                    center: .center,
                    startRadius: 0,
                    endRadius: radius
                )
            )
            
            // Inner highlight (3D effect)
            Path { path in
                path.move(to: center)
                path.addArc(
                    center: center,
                    radius: radius * 0.95,
                    startAngle: .degrees(startAngle - 90),
                    endAngle: .degrees(endAngle - 90),
                    clockwise: false
                )
                path.closeSubpath()
            }
            .fill(
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.3),
                        Color.white.opacity(0.05),
                        Color.clear
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            
            // Segment divider lines
            Path { path in
                path.move(to: center)
                let endX = center.x + radius * CGFloat(cos((startAngle - 90) * .pi / 180))
                let endY = center.y + radius * CGFloat(sin((startAngle - 90) * .pi / 180))
                path.addLine(to: CGPoint(x: endX, y: endY))
            }
            .stroke(
                LinearGradient(
                    colors: [Color(red: 0.3, green: 0.25, blue: 0.15), Color(red: 0.5, green: 0.4, blue: 0.25)],
                    startPoint: .init(x: 0.5, y: 0.5),
                    endPoint: .init(x: 1, y: 0)
                ),
                lineWidth: 2
            )
            
            // Prize text centered in segment with background for visibility
            let midAngle = (startAngle + endAngle) / 2 - 90
            let textRadius = radius * 0.62
            let textX = center.x + textRadius * CGFloat(cos(midAngle * .pi / 180))
            let textY = center.y + textRadius * CGFloat(sin(midAngle * .pi / 180))
            
            // Display text for the prize
            let displayText = prize.type == .cash ? "$" : "\(Int(prize.value))"
            
            // Text on dark pill background for guaranteed visibility
            Text(displayText)
                .font(.system(size: 13, weight: .black, design: .rounded))
                .foregroundColor(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(
                    Capsule()
                        .fill(Color.black.opacity(0.5))
                )
                .position(x: textX, y: textY)
                .rotationEffect(.degrees(midAngle + 90))
        }
    }
}

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}

// MARK: - Achievements Content

struct AchievementsContent: View {
    var body: some View {
        VStack(spacing: 12) {
            AchievementCard(
                title: "First Win",
                description: "Win your first game",
                progress: 1,
                total: 1,
                reward: 50,
                isCompleted: true
            )
            
            AchievementCard(
                title: "Winning Streak",
                description: "Win 5 games in a row",
                progress: 3,
                total: 5,
                reward: 100,
                isCompleted: false
            )
            
            AchievementCard(
                title: "High Roller",
                description: "Win $100 in cash prizes",
                progress: 25,
                total: 100,
                reward: 500,
                isCompleted: false
            )
            
            AchievementCard(
                title: "Game Master",
                description: "Play 100 games",
                progress: 45,
                total: 100,
                reward: 200,
                isCompleted: false
            )
            
            AchievementCard(
                title: "VIP Status",
                description: "Reach VIP Level 1",
                progress: 91,
                total: 1000,
                reward: 1000,
                isCompleted: false
            )
        }
    }
}

struct AchievementCard: View {
    let title: String
    let description: String
    let progress: Int
    let total: Int
    let reward: Int
    let isCompleted: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            // Achievement Icon
            ZStack {
                Circle()
                    .fill(isCompleted ? AppTheme.goldColor.opacity(0.2) : AppTheme.backgroundSecondary)
                    .frame(width: 50, height: 50)
                
                Image(systemName: isCompleted ? "trophy.fill" : "trophy")
                    .font(.title3)
                    .foregroundColor(isCompleted ? AppTheme.goldColor : AppTheme.textMuted)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                
                Text(description)
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
                
                // Progress bar
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(AppTheme.backgroundSecondary)
                            .frame(height: 6)
                        
                        RoundedRectangle(cornerRadius: 4)
                            .fill(isCompleted ? AppTheme.goldColor : AppTheme.primaryBlue)
                            .frame(width: geometry.size.width * CGFloat(progress) / CGFloat(total), height: 6)
                    }
                }
                .frame(height: 6)
                
                Text("\(progress)/\(total)")
                    .font(.caption2)
                    .foregroundColor(AppTheme.textMuted)
            }
            
            Spacer()
            
            // Reward
            VStack(spacing: 4) {
                HStack(spacing: 2) {
                    Image(systemName: "circle.fill")
                        .font(.caption)
                        .foregroundColor(AppTheme.coinColor)
                    Text("\(reward)")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(AppTheme.coinColor)
                }
                
                if isCompleted {
                    Text("Claimed")
                        .font(.caption2)
                        .foregroundColor(AppTheme.successGreen)
                }
            }
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(isCompleted ? AppTheme.goldColor.opacity(0.5) : Color.clear, lineWidth: 1)
        )
    }
}

// MARK: - VIP Content

struct VIPContent: View {
    @EnvironmentObject var userManager: UserManager
    
    var body: some View {
        VStack(spacing: 16) {
            // VIP Progress Card
            VIPProgressCard()
            
            // VIP Benefits
            VStack(alignment: .leading, spacing: 12) {
                Text("VIP Benefits")
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                
                VIPBenefitRow(iconName: "percent", title: "Reduced Fees", description: "Lower entry fees on all games")
                VIPBenefitRow(iconName: "gift.fill", title: "Exclusive Rewards", description: "Access to VIP-only rewards")
                VIPBenefitRow(iconName: "star.fill", title: "Priority Support", description: "Get faster customer support")
                VIPBenefitRow(iconName: "crown.fill", title: "Special Tournaments", description: "Enter VIP-only tournaments")
            }
            .padding(16)
            .background(AppTheme.cardBackground)
            .cornerRadius(16)
        }
    }
}

struct VIPProgressCard: View {
    @EnvironmentObject var userManager: UserManager
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Become a FAULT VIP")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(AppTheme.textPrimary)
                
                Spacer()
                
                // VIP Badge
                Image(systemName: "hexagon.fill")
                    .font(.system(size: 40))
                    .foregroundColor(AppTheme.goldColor)
                    .overlay(
                        Text("1")
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundColor(.black)
                    )
            }
            
            // Progress Bar
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Wagers")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary)
                    
                    Spacer()
                    
                    Text(String(format: "$%.2f / $%.0f", userManager.currentUser.vipProgress, userManager.currentUser.vipTarget))
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textPrimary)
                }
                
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(AppTheme.backgroundSecondary)
                            .frame(height: 12)
                        
                        RoundedRectangle(cornerRadius: 6)
                            .fill(AppTheme.primaryBlue)
                            .frame(width: geometry.size.width * userManager.currentUser.vipProgressPercentage, height: 12)
                    }
                }
                .frame(height: 12)
            }
            
            Text("Wager \(String(format: "$%.0f", userManager.currentUser.vipTarget - userManager.currentUser.vipProgress)) more to reach VIP Level 1")
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
        }
        .padding(20)
        .background(
            LinearGradient(
                colors: [AppTheme.goldColor.opacity(0.2), AppTheme.cardBackground],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(AppTheme.goldColor.opacity(0.5), lineWidth: 2)
        )
    }
}

struct VIPBenefitRow: View {
    let iconName: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: iconName)
                .font(.title3)
                .foregroundColor(AppTheme.goldColor)
                .frame(width: 30)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(AppTheme.textPrimary)
                
                Text(description)
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }
            
            Spacer()
            
            Image(systemName: "lock.fill")
                .font(.caption)
                .foregroundColor(AppTheme.textMuted)
        }
    }
}

#Preview {
    RewardsView()
        .environmentObject(UserManager())
        .environmentObject(GameManager())
}
