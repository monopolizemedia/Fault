//
//  PlayView.swift
//  FAULT
//
//  Main play screen with game selection
//

import SwiftUI

struct PlayView: View {
    @EnvironmentObject var userManager: UserManager
    @EnvironmentObject var gameManager: GameManager
    @State private var selectedGame: Game?
    
    var body: some View {
        ZStack(alignment: .top) {
            ScrollView {
                    VStack(spacing: 20) {
                        // Spacer for header
                        Color.clear.frame(height: 60)
                        
                        // Real Time Multiplayer Banner
                        RealTimeMultiplayerBanner()
                        
                        // Featured Game Section
                        if let featured = gameManager.featuredGame {
                            FeaturedGameCard(game: featured) {
                                selectedGame = featured
                            }
                        }
                        
                        // All Games Section
                        AllGamesSection(games: gameManager.availableGames) { game in
                            selectedGame = game
                        }
                        
                        // Bottom padding for tab bar
                        Color.clear.frame(height: 100)
                    }
                    .padding(.horizontal, 16)
                }
                .background(Color.clear)
                
                // Currency Header
                CurrencyHeader()
            }
            .fullScreenCover(item: $selectedGame) { game in
                GameDetailView(game: game)
                    .environmentObject(userManager)
                    .environmentObject(gameManager)
            }
    }
}

// MARK: - Real Time Multiplayer Banner

struct RealTimeMultiplayerBanner: View {
    var body: some View {
        HStack {
            Image(systemName: "sparkles")
                .foregroundColor(AppTheme.primaryBlue)
                .shadow(color: AppTheme.primaryBlue.opacity(0.5), radius: 4)
            
            Text("REAL TIME MULTIPLAYER")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(AppTheme.textPrimary)
            
            Spacer()
            
            Image(systemName: "target")
                .font(.title2)
                .foregroundColor(AppTheme.primaryBlue)
                .shadow(color: AppTheme.primaryBlue.opacity(0.5), radius: 4)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            Capsule()
                .fill(Color.black.opacity(0.4))
                .overlay(
                    Capsule()
                        .stroke(
                            LinearGradient(
                                colors: [AppTheme.primaryBlue.opacity(0.5), Color.white.opacity(0.1)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
        )
    }
}

// MARK: - Featured Game Card

struct FeaturedGameCard: View {
    let game: Game
    let action: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            // Game Banner
            ZStack {
                // Use banner image if available
                if let imageName = game.bannerImageName {
                    GeometryReader { geo in
                        Image(imageName)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: geo.size.width, height: 280)
                            .clipped()
                    }
                } else {
                    // Fallback gradient
                    LinearGradient(
                        colors: [game.bannerColor.opacity(0.8), game.bannerColor.opacity(0.4), AppTheme.backgroundSecondary],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    
                    // Hexagon pattern overlay
                    GeometryReader { geometry in
                        HexagonPattern()
                            .stroke(game.bannerColor.opacity(0.3), lineWidth: 1)
                            .frame(width: geometry.size.width, height: geometry.size.height)
                    }
                }
                
                // Play button overlay
                VStack {
                    Spacer()
                    
                    Button(action: action) {
                        Text("Play Now")
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding(.horizontal, 48)
                            .padding(.vertical, 16)
                            .background(
                                RoundedRectangle(cornerRadius: 30)
                                    .fill(AppTheme.primaryGradient)
                            )
                            .shadow(color: .black.opacity(0.3), radius: 8, y: 4)
                    }
                    .padding(.bottom, 30)
                }
            }
            .frame(height: 280)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            )
        }
    }
}

struct HexagonPattern: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let hexSize: CGFloat = 40
        let rows = Int(rect.height / (hexSize * 1.5)) + 2
        let cols = Int(rect.width / (hexSize * 1.73)) + 2
        
        for row in 0..<rows {
            for col in 0..<cols {
                let xOffset = col % 2 == 0 ? 0 : hexSize * 0.866
                let x = CGFloat(col) * hexSize * 1.73 + xOffset
                let y = CGFloat(row) * hexSize * 1.5
                
                path.addPath(hexagon(at: CGPoint(x: x, y: y), size: hexSize))
            }
        }
        return path
    }
    
    func hexagon(at center: CGPoint, size: CGFloat) -> Path {
        var path = Path()
        for i in 0..<6 {
            let angle = CGFloat(i) * .pi / 3 - .pi / 6
            let point = CGPoint(
                x: center.x + size * cos(angle),
                y: center.y + size * sin(angle)
            )
            if i == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()
        return path
    }
}

// MARK: - Challenges Section

struct ChallengesSection: View {
    let challenges: [Challenge]
    let games: [Game]
    let onGameSelected: (Game) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("🏆 CHALLENGES")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(AppTheme.goldColor)
                .padding(.leading, 4)
            
            ForEach(challenges) { challenge in
                let game = games.first(where: { $0.name == challenge.gameName })
                ChallengeCard(challenge: challenge, onPlay: {
                    if let game = game {
                        onGameSelected(game)
                    }
                })
            }
        }
    }
}

struct ChallengeCard: View {
    let challenge: Challenge
    let onPlay: () -> Void
    
    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(challenge.gameName)
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                
                HStack(spacing: 12) {
                    HStack(spacing: 4) {
                        Text("Prize Pool:")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                        Text(challenge.formattedPrizePool)
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(AppTheme.cashColor)
                            .shadow(color: AppTheme.cashColor.opacity(0.5), radius: 2)
                    }
                    
                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                            .font(.caption)
                        Text(challenge.formattedTimeRemaining)
                            .font(.caption)
                    }
                    .foregroundColor(AppTheme.textSecondary)
                }
            }
            
            Spacer()
            
            // Game icon
            Circle()
                .fill(challenge.backgroundColor.opacity(0.2))
                .frame(width: 60, height: 60)
                .overlay(
                    Image(systemName: challenge.iconName)
                        .font(.title2)
                        .foregroundColor(challenge.backgroundColor)
                        .shadow(color: challenge.backgroundColor.opacity(0.5), radius: 4)
                )
            
            Button(action: onPlay) {
                Text("Play →")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 20)
                            .fill(AppTheme.primaryBlue)
                            .shadow(color: AppTheme.primaryBlue.opacity(0.5), radius: 8)
                    )
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.black.opacity(0.3))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(
                            LinearGradient(
                                colors: [challenge.backgroundColor.opacity(0.4), Color.white.opacity(0.1)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
        )
        .cornerRadius(16)
    }
}

// MARK: - All Games Section

struct AllGamesSection: View {
    let games: [Game]
    let onGameTap: (Game) -> Void
    
    let columns = [
        GridItem(.flexible()),
        GridItem(.flexible())
    ]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("ALL GAMES")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(AppTheme.textSecondary)
                .padding(.leading, 4)
            
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(games) { game in
                    GameCard(game: game) {
                        onGameTap(game)
                    }
                }
            }
        }
    }
}

struct GameCard: View {
    let game: Game
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 12) {
                // Game image or icon
                ZStack {
                    if let imageName = game.bannerImageName {
                        Image(imageName)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(height: 100)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
                            )
                    } else {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(
                                LinearGradient(
                                    colors: [game.bannerColor.opacity(0.6), game.bannerColor.opacity(0.2)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(height: 100)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(game.bannerColor.opacity(0.5), lineWidth: 1)
                            )
                        
                        Image(systemName: game.iconName)
                            .font(.system(size: 40))
                            .foregroundColor(.white)
                            .shadow(color: .black.opacity(0.3), radius: 4)
                    }
                }
                .frame(height: 100)
                
                Text(game.name)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(AppTheme.textPrimary)
                
                if game.isMultiplayer {
                    Text("PVP")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(AppTheme.primaryBlue)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(AppTheme.primaryBlue.opacity(0.2))
                        .cornerRadius(4)
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.black.opacity(0.4))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.white.opacity(0.1), lineWidth: 0.5)
                    )
            )
            .cornerRadius(16)
        }
    }
}

#Preview {
    PlayView()
        .environmentObject(UserManager())
        .environmentObject(GameManager())
}
