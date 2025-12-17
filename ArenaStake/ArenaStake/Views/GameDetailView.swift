//
//  GameDetailView.swift
//  FAULT
//
//  Detailed game lobby with Free and 1v1 tabs
//

import SwiftUI

struct GameDetailView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var userManager: UserManager
    let game: Game
    
    private enum ModeTab: String, CaseIterable { case free = "Free", duel = "1v1", bullet = "Bullet" }
    
    // For Snakes, only show 1v1 tab
    private var availableTabs: [ModeTab] {
        if game.name == "Snakes" {
            return [.duel]
        }
        return ModeTab.allCases
    }
    
    @State private var selectedTab: ModeTab = .duel
    @State private var selectedMode: GameMode?
    
    @State private var stakeIndex = 0
    @State private var useCashStake = false
    
    private let coinStakes: [(win: Int, entry: Int)] = [
        (win: 10, entry: 6),
        (win: 20, entry: 12),
        (win: 50, entry: 30),
        (win: 100, entry: 60),
        (win: 200, entry: 120),
        (win: 500, entry: 300)
    ]
    
    private let cashStakes: [(win: Double, entry: Double)] = [
        (win: 1, entry: 0.6),
        (win: 2, entry: 1.2),
        (win: 5, entry: 3),
        (win: 10, entry: 6),
        (win: 25, entry: 15),
        (win: 50, entry: 30)
    ]
    
    var body: some View {
        ZStack {
            NebulaBackground()
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                header
                
                ScrollView {
                    VStack(spacing: 20) {
                        GameBanner(game: game)
                        tabSelector
                        
                        switch selectedTab {
                        case .free:
                            freeTab
                        case .duel:
                            duelTab
                        case .bullet:
                            bulletTab
                        }
                        Spacer(minLength: 40)
                    }
                    .padding(.bottom, 32)
                }
            }
        }
        .fullScreenCover(item: $selectedMode) { mode in
            // All games now use online matchmaking wrapper
            if game.isPlayable && game.name == "Flappy Frenzy" {
                FlappyFrenzyOnlineView(gameMode: mode)
                    .environmentObject(userManager)
            } else if game.isPlayable && game.name == "Hooping" {
                HoopingOnlineView(gameMode: mode)
                    .environmentObject(userManager)
            } else if game.isPlayable && game.name == "Blocks" {
                BlockBlastOnlineView(gameMode: mode)
                    .environmentObject(userManager)
            } else if game.isPlayable && game.name == "Trivia Duel" {
                TriviaDuelOnlineView(gameMode: mode)
                    .environmentObject(userManager)
            } else if game.isPlayable && game.name == "Dino Dash" {
                DinoDashOnlineView(gameMode: mode)
                    .environmentObject(userManager)
            } else if game.isPlayable && game.name == "Hill Climb" {
                HillClimbOnlineView(gameMode: mode)
                    .environmentObject(userManager)
                    .onAppear {
                        // Force landscape immediately when sheet appears
                        OrientationHelper.forceLandscape()
                    }
            } else if game.isPlayable && game.name == "Balls" {
                BallsOnlineView(gameMode: mode)
                    .environmentObject(userManager)
            } else if game.isPlayable && game.name == "Snakes" {
                // Snakes uses real-time multiplayer - not async score matching
                SnakesMultiplayerView(
                    entryType: mode.entryType.rawValue.lowercased(),
                    entryAmount: Double(mode.entryAmount)
                )
                .environmentObject(userManager)
            } else {
                GamePlaceholderView(gameName: game.name, gameMode: mode)
                    .environmentObject(userManager)
            }
        }
    }
    
    private var header: some View {
        HStack(spacing: 12) {
            Button(action: { dismiss() }) {
                Image(systemName: "chevron.left")
                    .font(.title2)
                    .foregroundColor(.white)
                    .padding(10)
                    .background(Circle().fill(Color.white.opacity(0.15)))
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(game.name)
                    .font(.title2.bold())
                    .foregroundColor(.white)
                Text(game.description)
                    .font(.footnote)
                    .foregroundColor(AppTheme.textSecondary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                HStack(spacing: 6) {
                    Image(systemName: "circle.fill")
                        .foregroundColor(AppTheme.coinColor)
                        .font(.caption)
                    Text("\(userManager.currentUser.coinBalance)")
                        .font(.subheadline.bold())
                        .foregroundColor(.white)
                }
                HStack(spacing: 6) {
                    Image(systemName: "dollarsign.circle.fill")
                        .foregroundColor(AppTheme.cashColor)
                        .font(.caption)
                    Text(userManager.currentUser.formattedCashBalance)
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .background(Color.black.opacity(0.7))
    }

    private var tabSelector: some View {
        HStack(spacing: 4) {
            ForEach(availableTabs, id: \.self) { tab in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { selectedTab = tab }
                } label: {
                    Text(tab.rawValue)
                        .font(.subheadline.bold())
                        .foregroundColor(selectedTab == tab ? .white : AppTheme.textMuted)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(selectedTab == tab ? Color.white.opacity(0.12) : Color.black.opacity(0.4))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(selectedTab == tab ? Color.white.opacity(0.4) : Color.clear, lineWidth: 1)
                        )
                }
            }
        }
        .padding(.horizontal, 16)
    }

    private var freeTab: some View {
        VStack(spacing: 16) {
            rewardBanner
            ForEach(game.modes.filter { $0.entryType == .free || $0.entryType == .coins }) { mode in
                FreeModeCard(game: game, mode: mode) {
                    playGame(mode: mode)
                }
            }
        }
        .padding(.horizontal, 16)
    }
    
    private var rewardBanner: some View {
        HStack {
            HStack(spacing: 8) {
                Image(systemName: "circle.fill")
                    .foregroundColor(AppTheme.coinColor)
                Text("10")
                    .font(.title2.bold())
                    .foregroundColor(.white)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text("Free coin reward")
                    .font(.subheadline)
                    .foregroundColor(.white)
                Button(action: { userManager.updateBalance(coins: 10) }) {
                    Text("Claim")
                        .font(.headline)
                        .foregroundColor(.black)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(AppTheme.coinColor))
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(LinearGradient(colors: [AppTheme.coinColor.opacity(0.4), AppTheme.coinColor.opacity(0.15)], startPoint: .leading, endPoint: .trailing))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(AppTheme.coinColor.opacity(0.6), lineWidth: 1)
        )
    }
    
    private var duelTab: some View {
        VStack(spacing: 24) {
            duelToggle
            
            if game.name == "Snakes" {
                snakesStakeDisplay
            } else {
                stakeDisplay
                stakeIndicators
            }
            
            Button(action: playDuel) {
                HStack {
                    Image(systemName: "play.fill")
                    Text(game.name == "Snakes" ? "Enter Arena" : "Play Match")
                        .font(.title3.bold())
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(RoundedRectangle(cornerRadius: 28).fill(game.name == "Snakes" ? Color.green : Color.orange))
            }
        }
        .padding(.horizontal, 20)
    }
    
    private var snakesStakeDisplay: some View {
        VStack(spacing: 20) {
            Text("ENTRY AMOUNT")
                .font(.headline)
                .foregroundColor(AppTheme.textSecondary)
            
            Text("Your entry = Your starting size!")
                .font(.caption)
                .foregroundColor(AppTheme.textMuted)
            
            HStack(spacing: 24) {
                RoundButton(systemName: "minus") {
                    if stakeIndex > 0 { stakeIndex -= 1 }
                }
                
                VStack(spacing: 8) {
                    if useCashStake {
                        Text(String(format: "$%.2f", cashStakes[stakeIndex].entry))
                            .font(.system(size: 48, weight: .bold))
                            .foregroundColor(AppTheme.cashColor)
                    } else {
                        HStack(spacing: 8) {
                            Image(systemName: "circle.fill")
                                .foregroundColor(AppTheme.coinColor)
                            Text("\(coinStakes[stakeIndex].entry)")
                                .font(.system(size: 48, weight: .bold))
                                .foregroundColor(AppTheme.coinColor)
                        }
                    }
                    
                    // Snake size indicator
                    let sizeMultiplier = useCashStake ? cashStakes[stakeIndex].entry : Double(coinStakes[stakeIndex].entry)
                    let snakeSize = 10 + Int(sizeMultiplier * 2)
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.up.right")
                            .font(.caption)
                        Text("Starting size: \(snakeSize) segments")
                            .font(.subheadline)
                    }
                    .foregroundColor(.green)
                }
                
                RoundButton(systemName: "plus") {
                    let maxIndex = useCashStake ? cashStakes.count - 1 : coinStakes.count - 1
                    if stakeIndex < maxIndex { stakeIndex += 1 }
                }
            }
            
            // Size preview bar
            let maxEntry = useCashStake ? cashStakes.last!.entry : Double(coinStakes.last!.entry)
            let currentEntry = useCashStake ? cashStakes[stakeIndex].entry : Double(coinStakes[stakeIndex].entry)
            let fillPercent = currentEntry / maxEntry
            
            VStack(spacing: 6) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.white.opacity(0.1))
                        RoundedRectangle(cornerRadius: 8)
                            .fill(LinearGradient(colors: [.green, .cyan], startPoint: .leading, endPoint: .trailing))
                            .frame(width: geo.size.width * fillPercent)
                    }
                }
                .frame(height: 12)
                
                HStack {
                    Text("🐍 Small")
                        .font(.caption2)
                        .foregroundColor(AppTheme.textMuted)
                    Spacer()
                    Text("🐍🐍🐍 Giant")
                        .font(.caption2)
                        .foregroundColor(AppTheme.textMuted)
                }
            }
            .padding(.top, 8)
        }
    }
    
    private var duelToggle: some View {
        HStack(spacing: 16) {
            ToggleChip(title: "Coins", isSelected: !useCashStake, color: AppTheme.coinColor) {
                useCashStake = false
                stakeIndex = min(stakeIndex, coinStakes.count - 1)
            }
            ToggleChip(title: "Cash", isSelected: useCashStake, color: AppTheme.cashColor) {
                useCashStake = true
                stakeIndex = min(stakeIndex, cashStakes.count - 1)
            }
        }
    }
    
    private var stakeDisplay: some View {
        VStack(spacing: 16) {
            Text("WIN")
                .font(.headline)
                .foregroundColor(AppTheme.textSecondary)
            HStack(spacing: 24) {
                RoundButton(systemName: "minus") {
                    if stakeIndex > 0 { stakeIndex -= 1 }
                }
                VStack(spacing: 8) {
                    if useCashStake {
                        Text(String(format: "$%.0f", cashStakes[stakeIndex].win))
                            .font(.system(size: 54, weight: .bold))
                            .foregroundColor(.white)
                    } else {
                        HStack(spacing: 8) {
                            Image(systemName: "circle.fill")
                                .foregroundColor(AppTheme.coinColor)
                            Text("\(coinStakes[stakeIndex].win)")
                                .font(.system(size: 54, weight: .bold))
                                .foregroundColor(.white)
                        }
                    }
                    Text(entryLabel)
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary)
                }
                RoundButton(systemName: "plus") {
                    let maxIndex = useCashStake ? cashStakes.count - 1 : coinStakes.count - 1
                    if stakeIndex < maxIndex { stakeIndex += 1 }
                }
            }
        }
    }
    
    private var stakeIndicators: some View {
        let count = useCashStake ? cashStakes.count : coinStakes.count
        return HStack(spacing: 8) {
            ForEach(0..<count, id: \.self) { idx in
                RoundedRectangle(cornerRadius: 6)
                    .fill(idx == stakeIndex ? (useCashStake ? AppTheme.cashColor : AppTheme.coinColor) : Color.white.opacity(0.15))
                    .frame(width: 42, height: 42)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color.white.opacity(0.2), lineWidth: 1)
                    )
                    .onTapGesture { stakeIndex = idx }
            }
        }
    }
    
    private var bulletTab: some View {
        BulletLobbyView(game: game)
            .environmentObject(userManager)
    }
    
    private var entryLabel: String {
        if useCashStake {
            let stake = cashStakes[stakeIndex]
            return String(format: "$%.2f entry", stake.entry)
        } else {
            let stake = coinStakes[stakeIndex]
            return "\(stake.entry) coin entry"
        }
    }
    
    private func playGame(mode: GameMode) {
        // Force landscape BEFORE presenting for Hill Climb
        if game.name == "Hill Climb" {
            OrientationHelper.forceLandscape()
            // Small delay to let orientation change take effect before presenting
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                self.presentGame(mode: mode)
            }
        } else {
            presentGame(mode: mode)
        }
    }
    
    private func presentGame(mode: GameMode) {
        switch mode.entryType {
        case .free:
            selectedMode = mode
        case .coins:
            guard userManager.currentUser.coinBalance >= mode.entryAmount else { return }
            userManager.updateBalance(coins: -mode.entryAmount)
            selectedMode = mode
        case .cash:
            let entryDouble = Double(mode.entryAmount)
            guard userManager.currentUser.cashBalance >= entryDouble else { return }
            userManager.updateBalance(cash: -entryDouble)
            selectedMode = mode
        case .gold:
            guard userManager.currentUser.goldBalance >= mode.entryAmount else { return }
            userManager.updateBalance(gold: -mode.entryAmount)
            selectedMode = mode
        }
    }
    
    private func playDuel() {
        // Force landscape BEFORE presenting for Hill Climb
        if game.name == "Hill Climb" {
            OrientationHelper.forceLandscape()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                self.presentDuel()
            }
        } else {
            presentDuel()
        }
    }
    
    private func presentDuel() {
        if useCashStake {
            let stake = cashStakes[stakeIndex]
            guard userManager.currentUser.cashBalance >= stake.entry else { return }
            userManager.updateBalance(cash: -stake.entry)
            selectedMode = GameMode(name: "1v1 Cash", entryType: .cash, entryAmount: Int(stake.entry), prizePool: PrizePool(type: .cash, amount: stake.win))
        } else {
            let stake = coinStakes[stakeIndex]
            guard userManager.currentUser.coinBalance >= stake.entry else { return }
            userManager.updateBalance(coins: -stake.entry)
            selectedMode = GameMode(name: "1v1 Coins", entryType: .coins, entryAmount: stake.entry, prizePool: PrizePool(type: .coins, amount: Double(stake.win)))
        }
    }
}

private struct ToggleChip: View {
    let title: String
    let isSelected: Bool
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .foregroundColor(isSelected ? .white : color)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 18)
                        .fill(isSelected ? color.opacity(0.4) : Color.white.opacity(0.08))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(color.opacity(isSelected ? 0.8 : 0.3), lineWidth: 1)
                )
        }
    }
}

private struct RoundButton: View {
    let systemName: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Circle()
                .fill(Color.white.opacity(0.1))
                .frame(width: 50, height: 50)
                .overlay(Image(systemName: systemName).foregroundColor(.white))
        }
    }
}

private struct GameBanner: View {
    let game: Game
    
    var body: some View {
        ZStack(alignment: game.bannerImageName != nil ? .topLeading : .center) {
            // Use custom image if available, otherwise gradient
            if let imageName = game.bannerImageName {
                Image(imageName)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(height: 220)
                    .clipped()
            } else {
                LinearGradient(
                    colors: [game.bannerColor.opacity(0.9), game.bannerColor.opacity(0.3)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                
                // Centered content for gradient banners
                VStack(spacing: 12) {
                    Image(systemName: game.iconName)
                        .font(.system(size: 58))
                        .foregroundColor(.white)
                        .shadow(color: .black.opacity(0.4), radius: 8, x: 0, y: 6)
                    Text(game.name.uppercased())
                        .font(.system(size: 28, weight: .black))
                        .foregroundColor(.white)
                        .tracking(4)
                    Text(game.description)
                        .font(.footnote)
                        .foregroundColor(Color.white.opacity(0.8))
                }
                .padding(32)
            }
        }
        .frame(height: 220)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(Color.white.opacity(0.15), lineWidth: 1)
        )
        .padding(.horizontal, 16)
    }
}

private struct FreeModeCard: View {
    let game: Game
    let mode: GameMode
    let onPlay: () -> Void
    
    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(mode.name)
                    .font(.headline)
                    .foregroundColor(.white)
                Text("Prize \(mode.prizePool.formattedAmount) • \(mode.entryType == .free ? "Free" : "\(mode.entryAmount) entry")")
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }
            Spacer()
            Button(action: onPlay) {
                Text("Play")
                    .font(.subheadline.bold())
                    .foregroundColor(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 20).fill(AppTheme.primaryBlue))
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.white.opacity(0.06))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }
}

#Preview {
    GameDetailView(
        game: Game(
            name: "Dino Dash",
            description: "Jump over obstacles",
            iconName: "figure.run",
            bannerColor: .blue,
            isFeatured: true,
            isPlayable: true,
            modes: [
                GameMode(name: "Free", entryType: .free, entryAmount: 0, prizePool: PrizePool(type: .coins, amount: 10)),
                GameMode(name: "Practice", entryType: .coins, entryAmount: 3, prizePool: PrizePool(type: .coins, amount: 5)),
                GameMode(name: "Amateur", entryType: .coins, entryAmount: 6, prizePool: PrizePool(type: .coins, amount: 10))
            ]
        )
    )
    .environmentObject(UserManager())
}
