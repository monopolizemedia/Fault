//
//  OnlineGameWrapper.swift
//  ArenaStake
//
//  Async game wrapper - play immediately, match with opponent after finishing
//

import SwiftUI

// MARK: - Async Game Wrapper (Play First, Match Later)

struct AsyncGameWrapper<GameContent: View>: View {
    let gameType: String
    let gameMode: GameMode
    @ViewBuilder let gameContent: (@escaping (Int) -> Void) -> GameContent
    
    @EnvironmentObject var userManager: UserManager
    @StateObject private var gameEntryManager = GameEntryManager()
    @Environment(\.dismiss) var dismiss
    
    @State private var gamePhase: AsyncGamePhase = .playing
    @State private var finalScore: Int = 0
    
    enum AsyncGamePhase {
        case playing
        case submitting
        case submitted
    }
    
    var body: some View {
        ZStack {
            switch gamePhase {
            case .playing:
                // Show the game immediately - no waiting!
                gameContent(onGameFinished)
                    .environmentObject(gameEntryManager)
                
            case .submitting:
                SubmittingScoreView()
                
            case .submitted:
                ScoreSubmittedView(
                    score: finalScore,
                    gameEntryManager: gameEntryManager,
                    gameMode: gameMode,
                    onDone: { dismiss() }
                )
            }
        }
    }
    
    // Called by game when player finishes
    private func onGameFinished(score: Int) {
        print("DEBUG AsyncGameWrapper: onGameFinished called with score \(score)")
        finalScore = score
        
        // Restore portrait orientation for the score submission screens
        // (Hill Climb plays in landscape but results should be portrait)
        if gameType == "hill_climb" {
            OrientationHelper.restorePortrait()
        }
        
        gamePhase = .submitting
        
        Task {
            print("DEBUG AsyncGameWrapper: Calling submitGameEntry...")
            await gameEntryManager.submitGameEntry(
                gameType: gameType,
                gameMode: gameMode.name,
                username: userManager.currentUser.username,
                score: score,
                entryType: gameMode.entryType.rawValue,
                entryAmount: Double(gameMode.entryAmount),
                prizeType: gameMode.prizePool.type.rawValue,
                prizeAmount: gameMode.prizePool.amount
            )
            
            gamePhase = .submitted
        }
    }
}

// MARK: - Submitting Score View

struct SubmittingScoreView: View {
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 24) {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .scaleEffect(1.5)
                
                Text("Submitting Score...")
                    .font(.title3.weight(.semibold))
                    .foregroundColor(.white)
            }
        }
    }
}

// MARK: - Score Submitted View

struct ScoreSubmittedView: View {
    let score: Int
    @ObservedObject var gameEntryManager: GameEntryManager
    let gameMode: GameMode
    let onDone: () -> Void
    
    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.1, blue: 0.15),
                    Color(red: 0.02, green: 0.05, blue: 0.1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            VStack(spacing: 30) {
                Spacer()
                
                // Success icon
                ZStack {
                    Circle()
                        .fill(Color.green.opacity(0.2))
                        .frame(width: 120, height: 120)
                    
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 70))
                        .foregroundColor(.green)
                }
                
                VStack(spacing: 8) {
                    Text("SCORE SUBMITTED!")
                        .font(.title.weight(.black))
                        .foregroundColor(.white)
                    
                    Text("Your score has been recorded")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                }
                
                // Score display
                VStack(spacing: 4) {
                    Text("YOUR SCORE")
                        .font(.caption.weight(.bold))
                        .foregroundColor(.gray)
                    Text("\(score)")
                        .font(.system(size: 56, weight: .black, design: .monospaced))
                        .foregroundColor(.white)
                }
                .padding(.vertical, 20)
                .padding(.horizontal, 40)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.white.opacity(0.05))
                )
                
                // Match status
                if let entry = gameEntryManager.lastSubmittedEntry {
                    if entry.status == .matched, let opponent = entry.opponentUsername {
                        // Matched immediately!
                        VStack(spacing: 12) {
                            Text("MATCHED!")
                                .font(.headline)
                                .foregroundColor(.orange)
                            
                            HStack(spacing: 20) {
                                VStack {
                                    Text("YOU")
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                    Text("\(entry.score)")
                                        .font(.title2.weight(.bold))
                                        .foregroundColor(.white)
                                }
                                
                                Text("vs")
                                    .foregroundColor(.gray)
                                
                                VStack {
                                    Text(opponent.uppercased())
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                    Text("\(entry.opponentScore ?? 0)")
                                        .font(.title2.weight(.bold))
                                        .foregroundColor(.white)
                                }
                            }
                            
                            if let won = entry.didWin {
                                Text(won ? "YOU WIN! 🎉" : "YOU LOSE")
                                    .font(.title3.weight(.black))
                                    .foregroundColor(won ? .green : .red)
                                
                                if won, let prize = entry.prizeWon, prize > 0 {
                                    Text("+\(Int(prize)) \(entry.prizeType)")
                                        .font(.headline)
                                        .foregroundColor(.green)
                                }
                            }
                        }
                        .padding()
                        .background(Color.white.opacity(0.05))
                        .cornerRadius(16)
                    } else {
                        // Pending match
                        VStack(spacing: 8) {
                            Image(systemName: "clock.fill")
                                .font(.title2)
                                .foregroundColor(.orange)
                            
                            Text("Waiting for Opponent")
                                .font(.headline)
                                .foregroundColor(.white)
                            
                            Text("Check the Results tab later to see who won!")
                                .font(.caption)
                                .foregroundColor(.gray)
                                .multilineTextAlignment(.center)
                        }
                        .padding()
                        .background(Color.white.opacity(0.05))
                        .cornerRadius(16)
                    }
                }
                
                Spacer()
                
                // Buttons
                VStack(spacing: 12) {
                    Button(action: onDone) {
                        Text("DONE")
                            .font(.headline.weight(.bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                LinearGradient(
                                    colors: [Color.purple, Color.purple.opacity(0.7)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .cornerRadius(25)
                    }
                }
                .padding(.horizontal, 40)
                .padding(.bottom, 40)
            }
        }
    }
}

// MARK: - Legacy Online Game Wrapper (kept for compatibility)

struct OnlineGameWrapper<GameContent: View>: View {
    let gameType: String
    let gameMode: GameMode
    @ViewBuilder let gameContent: (MatchmakingManager) -> GameContent
    
    @EnvironmentObject var userManager: UserManager
    @StateObject private var matchmaking = MatchmakingManager()
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        // Just show the game directly now
        gameContent(matchmaking)
            .environmentObject(matchmaking)
    }
}

// MARK: - Legacy MatchmakingManager compatibility
// (Keeping minimal version for existing game references)
