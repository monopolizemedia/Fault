//
//  Game.swift
//  FAULT
//
//  Game model and related data structures
//

import Foundation
import SwiftUI

struct Game: Identifiable {
    let id: UUID
    let name: String
    let description: String
    let iconName: String
    let bannerColor: Color
    let bannerImageName: String?
    let isMultiplayer: Bool
    let isFeatured: Bool
    let isPlayable: Bool
    let modes: [GameMode]
    
    init(
        id: UUID = UUID(),
        name: String,
        description: String,
        iconName: String = "gamecontroller.fill",
        bannerColor: Color = AppTheme.primaryBlue,
        bannerImageName: String? = nil,
        isMultiplayer: Bool = true,
        isFeatured: Bool = false,
        isPlayable: Bool = false,
        modes: [GameMode] = []
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.iconName = iconName
        self.bannerColor = bannerColor
        self.bannerImageName = bannerImageName
        self.isMultiplayer = isMultiplayer
        self.isFeatured = isFeatured
        self.isPlayable = isPlayable
        self.modes = modes
    }
}

struct GameMode: Identifiable {
    let id: UUID
    let name: String
    let entryType: EntryType
    let entryAmount: Int
    let prizePool: PrizePool
    let playerCount: Int
    let isAvailable: Bool
    
    init(
        id: UUID = UUID(),
        name: String,
        entryType: EntryType,
        entryAmount: Int,
        prizePool: PrizePool,
        playerCount: Int = 2,
        isAvailable: Bool = true
    ) {
        self.id = id
        self.name = name
        self.entryType = entryType
        self.entryAmount = entryAmount
        self.prizePool = prizePool
        self.playerCount = playerCount
        self.isAvailable = isAvailable
    }
}

enum EntryType: String, Codable {
    case free = "Free"
    case coins = "Coins"
    case gold = "Gold"
    case cash = "Cash"
    
    var iconName: String {
        switch self {
        case .free: return "gift.fill"
        case .coins: return "circle.fill" // Gold coin
        case .gold: return "crown.fill"
        case .cash: return "dollarsign.circle.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .free: return AppTheme.successGreen
        case .coins: return AppTheme.coinColor
        case .gold: return AppTheme.goldColor
        case .cash: return AppTheme.cashColor
        }
    }
}

struct PrizePool {
    let type: EntryType
    let amount: Double
    
    var formattedAmount: String {
        if type == .cash {
            return String(format: "$%.0f", amount)
        } else {
            return String(format: "%.0f", amount)
        }
    }
}

struct Challenge: Identifiable {
    let id: UUID
    let gameName: String
    let prizePool: Double
    let timeRemaining: TimeInterval
    let iconName: String
    let backgroundColor: Color
    
    init(
        id: UUID = UUID(),
        gameName: String,
        prizePool: Double,
        timeRemaining: TimeInterval,
        iconName: String = "gamecontroller.fill",
        backgroundColor: Color = AppTheme.primaryBlue
    ) {
        self.id = id
        self.gameName = gameName
        self.prizePool = prizePool
        self.timeRemaining = timeRemaining
        self.iconName = iconName
        self.backgroundColor = backgroundColor
    }
    
    var formattedTimeRemaining: String {
        let hours = Int(timeRemaining) / 3600
        let minutes = (Int(timeRemaining) % 3600) / 60
        return "\(hours)h \(minutes)m"
    }
    
    var formattedPrizePool: String {
        String(format: "$%.0f", prizePool)
    }
}

struct GameResult: Identifiable {
    let id: UUID
    let gameName: String
    let gameIconName: String
    let opponentName: String
    let won: Bool
    let prizeAmount: Double
    let prizeType: EntryType
    let date: Date
    let score: Int
    let opponentScore: Int
    
    init(
        id: UUID = UUID(),
        gameName: String,
        gameIconName: String = "gamecontroller.fill",
        opponentName: String,
        won: Bool,
        prizeAmount: Double,
        prizeType: EntryType,
        date: Date = Date(),
        score: Int,
        opponentScore: Int
    ) {
        self.id = id
        self.gameName = gameName
        self.gameIconName = gameIconName
        self.opponentName = opponentName
        self.won = won
        self.prizeAmount = prizeAmount
        self.prizeType = prizeType
        self.date = date
        self.score = score
        self.opponentScore = opponentScore
    }
    
    var formattedDate: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
    
    var formattedPrize: String {
        if prizeType == .cash {
            return String(format: "%@$%.2f", won ? "+" : "-", prizeAmount)
        } else {
            return String(format: "%@%.0f", won ? "+" : "-", prizeAmount)
        }
    }
}

// MARK: - Game Manager

class GameManager: ObservableObject {
    @Published var availableGames: [Game]
    @Published var featuredGame: Game?
    @Published var challenges: [Challenge]
    @Published var recentResults: [GameResult]
    
    init() {
        // Initialize with placeholder games
        self.availableGames = [
            Game(
                name: "Dino Dash",
                description: "Jump over obstacles in this PVP endless runner!",
                iconName: "figure.run",
                bannerColor: .blue,
                bannerImageName: "banner_dino_dash",
                isFeatured: false,
                isPlayable: true,
                modes: [
                    GameMode(name: "Free", entryType: .free, entryAmount: 0, prizePool: PrizePool(type: .coins, amount: 10)),
                    GameMode(name: "Practice", entryType: .coins, entryAmount: 3, prizePool: PrizePool(type: .coins, amount: 5)),
                    GameMode(name: "Amateur", entryType: .coins, entryAmount: 6, prizePool: PrizePool(type: .coins, amount: 10)),
                    GameMode(name: "Pro", entryType: .cash, entryAmount: 1, prizePool: PrizePool(type: .cash, amount: 1.80)),
                    GameMode(name: "Elite", entryType: .cash, entryAmount: 5, prizePool: PrizePool(type: .cash, amount: 9.00))
                ]
            ),
            Game(
                name: "Flappy Frenzy",
                description: "Tap to fly through pipes in this PVP arcade classic!",
                iconName: "bird.fill",
                bannerColor: .cyan,
                bannerImageName: "banner_flappy_frenzy",
                isFeatured: false,
                isPlayable: true,
                modes: [
                    GameMode(name: "Free", entryType: .free, entryAmount: 0, prizePool: PrizePool(type: .coins, amount: 10)),
                    GameMode(name: "Practice", entryType: .coins, entryAmount: 3, prizePool: PrizePool(type: .coins, amount: 5)),
                    GameMode(name: "Amateur", entryType: .coins, entryAmount: 6, prizePool: PrizePool(type: .coins, amount: 10)),
                    GameMode(name: "Pro", entryType: .cash, entryAmount: 1, prizePool: PrizePool(type: .cash, amount: 1.80)),
                    GameMode(name: "Elite", entryType: .cash, entryAmount: 5, prizePool: PrizePool(type: .cash, amount: 9.00))
                ]
            ),
            Game(
                name: "Hooping",
                description: "Drag and shoot hoops in this PVP basketball game!",
                iconName: "basketball.fill",
                bannerColor: .orange,
                bannerImageName: "banner_hooping",
                isFeatured: false,
                isPlayable: true,
                modes: [
                    GameMode(name: "Free", entryType: .free, entryAmount: 0, prizePool: PrizePool(type: .coins, amount: 10)),
                    GameMode(name: "Practice", entryType: .coins, entryAmount: 3, prizePool: PrizePool(type: .coins, amount: 5)),
                    GameMode(name: "Amateur", entryType: .coins, entryAmount: 6, prizePool: PrizePool(type: .coins, amount: 10)),
                    GameMode(name: "Pro", entryType: .cash, entryAmount: 1, prizePool: PrizePool(type: .cash, amount: 1.80)),
                    GameMode(name: "Elite", entryType: .cash, entryAmount: 5, prizePool: PrizePool(type: .cash, amount: 9.00))
                ]
            ),
            Game(
                name: "Blocks",
                description: "Match and destroy blocks before your opponent",
                iconName: "square.grid.3x3.fill",
                bannerColor: .purple,
                bannerImageName: "banner_blocks",
                isFeatured: false,
                isPlayable: true,
                modes: [
                    GameMode(name: "Free", entryType: .free, entryAmount: 0, prizePool: PrizePool(type: .coins, amount: 10)),
                    GameMode(name: "Practice", entryType: .coins, entryAmount: 3, prizePool: PrizePool(type: .coins, amount: 5)),
                    GameMode(name: "Amateur", entryType: .coins, entryAmount: 6, prizePool: PrizePool(type: .coins, amount: 10)),
                    GameMode(name: "Pro", entryType: .cash, entryAmount: 1, prizePool: PrizePool(type: .cash, amount: 1.80)),
                    GameMode(name: "Elite", entryType: .cash, entryAmount: 5, prizePool: PrizePool(type: .cash, amount: 9.00))
                ]
            ),
            Game(
                name: "Trivia Duel",
                description: "Battle wits in head-to-head trivia",
                iconName: "questionmark.circle.fill",
                bannerColor: .orange,
                bannerImageName: "banner_trivia_duel",
                isFeatured: false,
                isPlayable: true,
                modes: [
                    GameMode(name: "Free", entryType: .free, entryAmount: 0, prizePool: PrizePool(type: .coins, amount: 10)),
                    GameMode(name: "Practice", entryType: .coins, entryAmount: 3, prizePool: PrizePool(type: .coins, amount: 5)),
                    GameMode(name: "Amateur", entryType: .coins, entryAmount: 6, prizePool: PrizePool(type: .coins, amount: 10)),
                    GameMode(name: "Pro", entryType: .cash, entryAmount: 1, prizePool: PrizePool(type: .cash, amount: 1.80)),
                    GameMode(name: "Elite", entryType: .cash, entryAmount: 5, prizePool: PrizePool(type: .cash, amount: 9.00))
                ]
            ),
            Game(
                name: "Hill Climb",
                description: "Physics-based racing with suspension! Drive as far as you can.",
                iconName: "car.fill",
                bannerColor: .brown,
                bannerImageName: "banner_hill_climb",
                isFeatured: false,
                isPlayable: true,
                modes: [
                    GameMode(name: "Free", entryType: .free, entryAmount: 0, prizePool: PrizePool(type: .coins, amount: 10)),
                    GameMode(name: "Practice", entryType: .coins, entryAmount: 3, prizePool: PrizePool(type: .coins, amount: 5)),
                    GameMode(name: "Amateur", entryType: .coins, entryAmount: 6, prizePool: PrizePool(type: .coins, amount: 10)),
                    GameMode(name: "Pro", entryType: .cash, entryAmount: 1, prizePool: PrizePool(type: .cash, amount: 1.80)),
                    GameMode(name: "Elite", entryType: .cash, entryAmount: 5, prizePool: PrizePool(type: .cash, amount: 9.00))
                ]
            ),
            Game(
                name: "Balls",
                description: "Tilt to navigate, tap to jump! Fall through platforms as far as you can.",
                iconName: "circle.fill",
                bannerColor: .red,
                bannerImageName: "banner_balls",
                isFeatured: false,
                isPlayable: true,
                modes: [
                    GameMode(name: "Free", entryType: .free, entryAmount: 0, prizePool: PrizePool(type: .coins, amount: 10)),
                    GameMode(name: "Practice", entryType: .coins, entryAmount: 3, prizePool: PrizePool(type: .coins, amount: 5)),
                    GameMode(name: "Amateur", entryType: .coins, entryAmount: 6, prizePool: PrizePool(type: .coins, amount: 10)),
                    GameMode(name: "Pro", entryType: .cash, entryAmount: 1, prizePool: PrizePool(type: .cash, amount: 1.80)),
                    GameMode(name: "Elite", entryType: .cash, entryAmount: 5, prizePool: PrizePool(type: .cash, amount: 9.00))
                ]
            ),
            Game(
                name: "Snakes",
                description: "LIVE PVP! Kill players to steal their entry fee. Bigger entry = bigger snake!",
                iconName: "arrow.triangle.swap",
                bannerColor: .green,
                bannerImageName: "banner_snakes",
                isFeatured: true,
                isPlayable: true,
                modes: [
                    // Snakes uses dynamic 1v1 entry - coins or cash lobbies
                    // Entry amount determines starting snake size
                    GameMode(name: "Coins Arena", entryType: .coins, entryAmount: 0, prizePool: PrizePool(type: .coins, amount: 0)),
                    GameMode(name: "Cash Arena", entryType: .cash, entryAmount: 0, prizePool: PrizePool(type: .cash, amount: 0))
                ]
            )
        ]
        
        self.challenges = [
            Challenge(gameName: "Flappy Frenzy", prizePool: 1416, timeRemaining: 54180, iconName: "bird.fill", backgroundColor: .cyan),
            Challenge(gameName: "Blocks", prizePool: 892, timeRemaining: 32400, iconName: "square.grid.3x3.fill", backgroundColor: .purple),
            Challenge(gameName: "Hill Climb", prizePool: 2105, timeRemaining: 86400, iconName: "car.fill", backgroundColor: .brown),
            Challenge(gameName: "Snakes", prizePool: 1850, timeRemaining: 72000, iconName: "arrow.triangle.swap", backgroundColor: .green)
        ]
        
        self.recentResults = [
            GameResult(gameName: "Flappy Frenzy", gameIconName: "bird.fill", opponentName: "FastPlayer99", won: true, prizeAmount: 1.80, prizeType: .cash, date: Date().addingTimeInterval(-3600), score: 245, opponentScore: 201),
            GameResult(gameName: "Blocks", gameIconName: "square.grid.3x3.fill", opponentName: "BlockKing", won: false, prizeAmount: 2.00, prizeType: .cash, date: Date().addingTimeInterval(-7200), score: 1200, opponentScore: 1450),
            GameResult(gameName: "Hill Climb", gameIconName: "car.fill", opponentName: "SpeedRacer", won: true, prizeAmount: 15, prizeType: .coins, date: Date().addingTimeInterval(-14400), score: 890, opponentScore: 720),
            GameResult(gameName: "Trivia Duel", gameIconName: "questionmark.circle.fill", opponentName: "QuizWhiz", won: true, prizeAmount: 5.40, prizeType: .cash, date: Date().addingTimeInterval(-28800), score: 8, opponentScore: 5),
            GameResult(gameName: "Dino Dash", gameIconName: "figure.run", opponentName: "RunnerX", won: false, prizeAmount: 10, prizeType: .coins, date: Date().addingTimeInterval(-43200), score: 180, opponentScore: 195)
        ]
        
        // Set featured game after all properties are initialized
        self.featuredGame = self.availableGames.first(where: { $0.isFeatured })
    }
}
