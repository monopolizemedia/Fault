//
//  GamePlaceholderView.swift
//  FAULT
//
//  Placeholder view for individual games to be developed later
//

import SwiftUI

struct GamePlaceholderView: View {
    let gameName: String
    let gameMode: GameMode?
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var userManager: UserManager
    @State private var countdown = 3
    @State private var isSearching = true
    @State private var opponentFound = false
    @State private var gameStarted = false
    @State private var playerScore = 0
    @State private var opponentScore = 0
    @State private var gameTimer = 15
    @State private var showResult = false
    @State private var didWin = false
    
    var body: some View {
        ZStack {
            // Animated background
            NebulaBackground()
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title)
                            .foregroundStyle(.white.opacity(0.8))
                    }
                    
                    Spacer()
                    
                    Text(gameName.uppercased())
                        .font(.headline.bold())
                        .tracking(2)
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    // Mode badge
                    if let mode = gameMode {
                        Text(mode.name)
                            .font(.caption.bold())
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(AppTheme.primaryBlue))
                    }
                }
                .padding()
                .background(Color.black.opacity(0.5))
                
                Spacer()
                
                if isSearching {
                    SearchingView(gameName: gameName)
                } else if opponentFound && !gameStarted {
                    MatchFoundView(countdown: countdown)
                } else if gameStarted && !showResult {
                    ActiveGameView(
                        gameName: gameName,
                        playerScore: $playerScore,
                        opponentScore: $opponentScore,
                        gameTimer: $gameTimer,
                        onTap: { playerScore += Int.random(in: 1...3) }
                    )
                }
                
                Spacer()
            }
            
            // Result overlay
            if showResult {
                Color.black.opacity(0.7)
                    .ignoresSafeArea()
                
                GameResultModal(
                    won: didWin,
                    prizeAmount: gameMode?.prizePool.amount ?? 0,
                    prizeType: gameMode?.prizePool.type ?? .coins,
                    onDismiss: {
                        if didWin, let mode = gameMode {
                            switch mode.prizePool.type {
                            case .coins:
                                userManager.updateBalance(coins: Int(mode.prizePool.amount))
                            case .cash:
                                userManager.updateBalance(cash: mode.prizePool.amount)
                            default:
                                break
                            }
                        }
                        dismiss()
                    }
                )
            }
        }
        .onAppear {
            startMatchmaking()
        }
    }
    
    func startMatchmaking() {
        // Simulate matchmaking
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation {
                isSearching = false
                opponentFound = true
            }
            startCountdown()
        }
    }
    
    func startCountdown() {
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { timer in
            if countdown > 1 {
                countdown -= 1
            } else {
                timer.invalidate()
                withAnimation(.spring()) {
                    gameStarted = true
                }
                startGameTimer()
            }
        }
    }
    
    func startGameTimer() {
        // Simulate opponent scoring
        Timer.scheduledTimer(withTimeInterval: 0.8, repeats: true) { timer in
            if gameTimer > 0 && !showResult {
                opponentScore += Int.random(in: 0...2)
            } else {
                timer.invalidate()
            }
        }
        
        // Game countdown
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { timer in
            if gameTimer > 0 {
                gameTimer -= 1
            } else {
                timer.invalidate()
                endGame()
            }
        }
    }
    
    func endGame() {
        didWin = playerScore > opponentScore
        withAnimation(.spring()) {
            showResult = true
        }
    }
}

// MARK: - Searching View

struct SearchingView: View {
    let gameName: String
    @State private var rotation: Double = 0
    
    var body: some View {
        VStack(spacing: 24) {
            // Animated searching indicator
            ZStack {
                Circle()
                    .stroke(AppTheme.primaryBlue.opacity(0.3), lineWidth: 4)
                    .frame(width: 120, height: 120)
                
                Circle()
                    .trim(from: 0, to: 0.3)
                    .stroke(AppTheme.primaryBlue, lineWidth: 4)
                    .frame(width: 120, height: 120)
                    .rotationEffect(.degrees(rotation))
                
                Image(systemName: "person.2.fill")
                    .font(.system(size: 40))
                    .foregroundColor(AppTheme.primaryBlue)
            }
            .onAppear {
                withAnimation(.linear(duration: 1).repeatForever(autoreverses: false)) {
                    rotation = 360
                }
            }
            
            Text("Finding Opponent...")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(AppTheme.textPrimary)
            
            Text("Searching for a worthy challenger")
                .font(.subheadline)
                .foregroundColor(AppTheme.textSecondary)
        }
    }
}

// MARK: - Match Found View

struct MatchFoundView: View {
    let countdown: Int
    
    var body: some View {
        VStack(spacing: 24) {
            HStack(spacing: 40) {
                // Player 1
                VStack(spacing: 8) {
                    Circle()
                        .fill(AppTheme.primaryBlue)
                        .frame(width: 80, height: 80)
                        .overlay(
                            Image(systemName: "person.fill")
                                .font(.title)
                                .foregroundColor(.white)
                        )
                    
                    Text("You")
                        .font(.headline)
                        .foregroundColor(AppTheme.textPrimary)
                }
                
                // VS
                Text("VS")
                    .font(.title)
                    .fontWeight(.black)
                    .foregroundColor(AppTheme.primaryBlue)
                
                // Player 2
                VStack(spacing: 8) {
                    Circle()
                        .fill(AppTheme.errorRed)
                        .frame(width: 80, height: 80)
                        .overlay(
                            Image(systemName: "person.fill")
                                .font(.title)
                                .foregroundColor(.white)
                        )
                    
                    Text("Opponent")
                        .font(.headline)
                        .foregroundColor(AppTheme.textPrimary)
                }
            }
            
            Text("Match Found!")
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(AppTheme.successGreen)
            
            // Countdown
            ZStack {
                Circle()
                    .fill(AppTheme.primaryBlue.opacity(0.2))
                    .frame(width: 100, height: 100)
                
                Text("\(countdown)")
                    .font(.system(size: 50, weight: .black))
                    .foregroundColor(AppTheme.primaryBlue)
            }
            
            Text("Game starting...")
                .font(.subheadline)
                .foregroundColor(AppTheme.textSecondary)
        }
    }
}

// MARK: - Active Game View

struct ActiveGameView: View {
    let gameName: String
    @Binding var playerScore: Int
    @Binding var opponentScore: Int
    @Binding var gameTimer: Int
    let onTap: () -> Void
    
    @State private var pulseAnimation = false
    @State private var scorePopup = false
    
    var body: some View {
        VStack(spacing: 20) {
            // Timer
            HStack {
                Image(systemName: "clock.fill")
                    .foregroundColor(gameTimer <= 10 ? .red : .white)
                Text(String(format: "%02d", gameTimer))
                    .font(.system(size: 28, weight: .bold, design: .monospaced))
                    .foregroundColor(gameTimer <= 10 ? .red : .white)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(Capsule().fill(Color.black.opacity(0.5)))
            
            // Scores
            HStack(spacing: 40) {
                VStack(spacing: 4) {
                    Text("YOU")
                        .font(.caption.bold())
                        .foregroundColor(AppTheme.primaryBlue)
                    Text("\(playerScore)")
                        .font(.system(size: 48, weight: .black))
                        .foregroundColor(.white)
                }
                
                Text("VS")
                    .font(.title2.bold())
                    .foregroundColor(.white.opacity(0.5))
                
                VStack(spacing: 4) {
                    Text("OPP")
                        .font(.caption.bold())
                        .foregroundColor(AppTheme.errorRed)
                    Text("\(opponentScore)")
                        .font(.system(size: 48, weight: .black))
                        .foregroundColor(.white)
                }
            }
            
            // Tap area
            Button(action: {
                onTap()
                withAnimation(.spring(response: 0.2, dampingFraction: 0.5)) {
                    pulseAnimation = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                    pulseAnimation = false
                }
            }) {
                ZStack {
                    // Outer glow
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [AppTheme.primaryBlue.opacity(0.3), .clear],
                                center: .center,
                                startRadius: 80,
                                endRadius: 150
                            )
                        )
                        .frame(width: 300, height: 300)
                        .scaleEffect(pulseAnimation ? 1.2 : 1.0)
                    
                    // Main button
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [AppTheme.primaryBlue, AppTheme.secondaryBlue],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 180, height: 180)
                        .overlay(
                            Circle()
                                .stroke(Color.white.opacity(0.3), lineWidth: 3)
                        )
                        .scaleEffect(pulseAnimation ? 0.95 : 1.0)
                        .shadow(color: AppTheme.primaryBlue.opacity(0.5), radius: 20)
                    
                    VStack(spacing: 8) {
                        Image(systemName: "hand.tap.fill")
                            .font(.system(size: 50))
                            .foregroundColor(.white)
                        Text("TAP!")
                            .font(.title.bold())
                            .foregroundColor(.white)
                    }
                }
            }
            .buttonStyle(PlainButtonStyle())
            
            Text("Tap as fast as you can!")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.7))
        }
        .padding()
    }
}

struct ScoreDisplay: View {
    let label: String
    let score: Int
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Text("\(score)")
                .font(.system(size: 36, weight: .bold))
                .foregroundColor(color)
            
            Text(label)
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
        }
    }
}

// MARK: - Game Result Modal

struct GameResultModal: View {
    let won: Bool
    let prizeAmount: Double
    let prizeType: EntryType
    let onDismiss: () -> Void
    
    var body: some View {
        VStack(spacing: 24) {
            // Result icon
            ZStack {
                Circle()
                    .fill(won ? AppTheme.goldColor.opacity(0.2) : AppTheme.errorRed.opacity(0.2))
                    .frame(width: 120, height: 120)
                
                Image(systemName: won ? "trophy.fill" : "xmark.circle.fill")
                    .font(.system(size: 60))
                    .foregroundColor(won ? AppTheme.goldColor : AppTheme.errorRed)
            }
            
            // Result text
            Text(won ? "Victory!" : "Defeat")
                .font(.largeTitle)
                .fontWeight(.black)
                .foregroundColor(won ? AppTheme.goldColor : AppTheme.errorRed)
            
            // Prize
            if won {
                HStack(spacing: 8) {
                    Image(systemName: prizeType.iconName)
                        .font(.title2)
                        .foregroundColor(prizeType.color)
                    
                    Text("+\(String(format: prizeType == .cash ? "$%.2f" : "%.0f", prizeAmount))")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(prizeType.color)
                }
                .padding()
                .background(prizeType.color.opacity(0.15))
                .cornerRadius(16)
            }
            
            // Action buttons
            VStack(spacing: 12) {
                Button(action: {
                    // Play again
                }) {
                    Text("Play Again")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(AppTheme.primaryBlue)
                        )
                }
                
                Button(action: onDismiss) {
                    Text("Back to Lobby")
                        .font(.headline)
                        .foregroundColor(AppTheme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(AppTheme.textMuted, lineWidth: 1)
                        )
                }
            }
        }
        .padding(32)
        .background(AppTheme.cardBackground)
        .cornerRadius(24)
        .padding(24)
    }
}

#Preview {
    GamePlaceholderView(
        gameName: "Speed Rush",
        gameMode: GameMode(
            name: "Practice",
            entryType: .coins,
            entryAmount: 5,
            prizePool: PrizePool(type: .coins, amount: 8)
        )
    )
    .environmentObject(UserManager())
}
