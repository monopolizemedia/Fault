//
//  MatchmakingView.swift
//  ArenaStake
//
//  Online matchmaking UI for multiplayer games
//

import SwiftUI

struct MatchmakingView: View {
    @EnvironmentObject var matchmaking: MatchmakingManager
    @EnvironmentObject var userManager: UserManager
    @Environment(\.dismiss) var dismiss
    
    let gameType: String
    let gameMode: GameMode
    let onMatchStart: () -> Void
    
    @State private var dots = ""
    @State private var searchTime = 0
    @State private var showCancelConfirm = false
    
    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.05, blue: 0.15),
                    Color(red: 0.1, green: 0.05, blue: 0.2)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            VStack(spacing: 30) {
                Spacer()
                
                // Status based content
                switch matchmaking.matchStatus {
                case .idle:
                    idleView
                case .searching:
                    searchingView
                case .found:
                    matchFoundView
                case .playing:
                    // This shouldn't show - game should start
                    EmptyView()
                case .waitingForOpponent:
                    waitingForOpponentView
                case .completed(let won):
                    completedView(won: won)
                case .error(let message):
                    errorView(message: message)
                }
                
                Spacer()
                
                // Cancel button (only during search)
                if matchmaking.matchStatus == .searching {
                    Button(action: { showCancelConfirm = true }) {
                        Text("Cancel")
                            .font(.headline)
                            .foregroundColor(.white.opacity(0.7))
                            .padding(.horizontal, 40)
                            .padding(.vertical, 12)
                            .background(Color.white.opacity(0.1))
                            .cornerRadius(25)
                    }
                    .padding(.bottom, 40)
                }
            }
        }
        .onAppear {
            startMatchmaking()
        }
        .onDisappear {
            if matchmaking.matchStatus == .searching {
                Task { await matchmaking.cancelMatch() }
            }
        }
        .onChange(of: matchmaking.matchStatus) { status in
            if status == .playing {
                onMatchStart()
            }
        }
        .alert("Cancel Search?", isPresented: $showCancelConfirm) {
            Button("Keep Searching", role: .cancel) { }
            Button("Cancel", role: .destructive) {
                Task {
                    await matchmaking.cancelMatch()
                    dismiss()
                }
            }
        }
    }
    
    // MARK: - Idle View
    
    private var idleView: some View {
        VStack(spacing: 20) {
            Image(systemName: "gamecontroller.fill")
                .font(.system(size: 60))
                .foregroundColor(.purple)
            
            Text("Ready to Play")
                .font(.title2.weight(.bold))
                .foregroundColor(.white)
            
            Button(action: startMatchmaking) {
                Text("Find Opponent")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 40)
                    .padding(.vertical, 14)
                    .background(
                        LinearGradient(
                            colors: [.purple, .blue],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(25)
            }
        }
    }
    
    // MARK: - Searching View
    
    private var searchingView: some View {
        VStack(spacing: 30) {
            // Animated search indicator
            ZStack {
                // Outer rings
                ForEach(0..<3) { i in
                    Circle()
                        .stroke(Color.purple.opacity(0.3 - Double(i) * 0.1), lineWidth: 2)
                        .frame(width: CGFloat(100 + i * 40), height: CGFloat(100 + i * 40))
                        .scaleEffect(searchTime % 3 == i ? 1.1 : 1.0)
                        .animation(.easeInOut(duration: 1).repeatForever(), value: searchTime)
                }
                
                // Center icon
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 40))
                    .foregroundColor(.white)
                    .rotationEffect(.degrees(Double(searchTime * 10)))
                    .animation(.linear(duration: 0.5), value: searchTime)
            }
            .frame(height: 200)
            
            VStack(spacing: 8) {
                Text("Searching for opponent\(dots)")
                    .font(.title3.weight(.semibold))
                    .foregroundColor(.white)
                
                Text("\(formatTime(searchTime))")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            // Game info
            VStack(spacing: 4) {
                Text(gameType.replacingOccurrences(of: "_", with: " ").capitalized)
                    .font(.headline)
                    .foregroundColor(.purple)
                
                Text(gameMode.name)
                    .font(.subheadline)
                    .foregroundColor(.gray)
            }
            .padding()
            .background(Color.white.opacity(0.05))
            .cornerRadius(12)
        }
        .onAppear {
            startSearchTimer()
        }
    }
    
    // MARK: - Match Found View
    
    private var matchFoundView: some View {
        VStack(spacing: 30) {
            // VS Display
            HStack(spacing: 30) {
                // Player 1 (You)
                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [.blue, .purple],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 80, height: 80)
                        
                        Image(systemName: "person.fill")
                            .font(.system(size: 35))
                            .foregroundColor(.white)
                    }
                    
                    Text(userManager.currentUser.username)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white)
                    
                    Text("YOU")
                        .font(.caption2)
                        .foregroundColor(.green)
                }
                
                // VS
                Text("VS")
                    .font(.system(size: 28, weight: .black))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.orange, .red],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                
                // Player 2 (Opponent)
                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [.red, .orange],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 80, height: 80)
                        
                        Image(systemName: "person.fill")
                            .font(.system(size: 35))
                            .foregroundColor(.white)
                    }
                    
                    Text(matchmaking.currentMatch?.player2Username ?? matchmaking.currentMatch?.player1Username ?? "Opponent")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white)
                    
                    Text("OPPONENT")
                        .font(.caption2)
                        .foregroundColor(.red)
                }
            }
            
            Text("MATCH FOUND!")
                .font(.title.weight(.black))
                .foregroundColor(.green)
            
            Text("Get ready...")
                .font(.subheadline)
                .foregroundColor(.gray)
            
            // Loading bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.2))
                        .frame(height: 8)
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(
                            LinearGradient(
                                colors: [.green, .mint],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width, height: 8)
                        .animation(.easeInOut(duration: 2), value: true)
                }
            }
            .frame(height: 8)
            .padding(.horizontal, 40)
        }
    }
    
    // MARK: - Waiting for Opponent View
    
    private var waitingForOpponentView: some View {
        VStack(spacing: 20) {
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                .scaleEffect(1.5)
            
            Text("Waiting for opponent to finish...")
                .font(.headline)
                .foregroundColor(.white)
            
            if let match = matchmaking.currentMatch {
                HStack(spacing: 40) {
                    VStack {
                        Text("Your Score")
                            .font(.caption)
                            .foregroundColor(.gray)
                        Text("\(matchmaking.isPlayer1 ? match.player1Score : match.player2Score)")
                            .font(.title.weight(.bold))
                            .foregroundColor(.green)
                    }
                    
                    VStack {
                        Text("Opponent")
                            .font(.caption)
                            .foregroundColor(.gray)
                        Text(matchmaking.opponentFinished ? "\(matchmaking.opponentScore)" : "...")
                            .font(.title.weight(.bold))
                            .foregroundColor(.orange)
                    }
                }
                .padding()
                .background(Color.white.opacity(0.05))
                .cornerRadius(12)
            }
        }
    }
    
    // MARK: - Completed View
    
    private func completedView(won: Bool) -> some View {
        VStack(spacing: 20) {
            Image(systemName: won ? "trophy.fill" : "xmark.circle.fill")
                .font(.system(size: 80))
                .foregroundColor(won ? .yellow : .red)
            
            Text(won ? "YOU WIN!" : "YOU LOSE")
                .font(.system(size: 32, weight: .black))
                .foregroundColor(won ? .green : .red)
            
            if let match = matchmaking.currentMatch {
                HStack(spacing: 40) {
                    VStack {
                        Text("Your Score")
                            .font(.caption)
                            .foregroundColor(.gray)
                        Text("\(matchmaking.isPlayer1 ? match.player1Score : match.player2Score)")
                            .font(.title2.weight(.bold))
                            .foregroundColor(.white)
                    }
                    
                    VStack {
                        Text("Opponent")
                            .font(.caption)
                            .foregroundColor(.gray)
                        Text("\(matchmaking.isPlayer1 ? match.player2Score : match.player1Score)")
                            .font(.title2.weight(.bold))
                            .foregroundColor(.white)
                    }
                }
                
                if won {
                    Text("+\(Int(match.prizeAmount)) \(match.prizeType)")
                        .font(.headline)
                        .foregroundColor(.green)
                        .padding(.top, 10)
                }
            }
            
            Button(action: {
                matchmaking.reset()
                dismiss()
            }) {
                Text("Continue")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 50)
                    .padding(.vertical, 14)
                    .background(Color.purple)
                    .cornerRadius(25)
            }
            .padding(.top, 20)
        }
    }
    
    // MARK: - Error View
    
    private func errorView(message: String) -> some View {
        VStack(spacing: 20) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 60))
                .foregroundColor(.orange)
            
            Text("Connection Error")
                .font(.title2.weight(.bold))
                .foregroundColor(.white)
            
            Text(message)
                .font(.subheadline)
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            Button(action: {
                matchmaking.reset()
                startMatchmaking()
            }) {
                Text("Try Again")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 40)
                    .padding(.vertical, 14)
                    .background(Color.blue)
                    .cornerRadius(25)
            }
        }
    }
    
    // MARK: - Helper Functions
    
    private func startMatchmaking() {
        Task {
            await matchmaking.findMatch(
                gameType: gameType,
                gameMode: gameMode.name,
                username: userManager.currentUser.username,
                entryType: gameMode.entryType.rawValue,
                entryAmount: gameMode.entryAmount,
                prizeType: gameMode.prizePool.type.rawValue,
                prizeAmount: gameMode.prizePool.amount
            )
        }
    }
    
    private func startSearchTimer() {
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { timer in
            if matchmaking.matchStatus != .searching {
                timer.invalidate()
                return
            }
            searchTime += 1
            
            // Animate dots
            let dotCount = searchTime % 4
            dots = String(repeating: ".", count: dotCount)
        }
    }
    
    private func formatTime(_ seconds: Int) -> String {
        let mins = seconds / 60
        let secs = seconds % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

// MARK: - Preview

#Preview {
    MatchmakingView(
        gameType: "trivia_duel",
        gameMode: GameMode(
            name: "Casual",
            entryType: .coins,
            entryAmount: 10,
            prizePool: PrizePool(type: .coins, amount: 18)
        ),
        onMatchStart: {}
    )
    .environmentObject(MatchmakingManager())
    .environmentObject(UserManager())
}
