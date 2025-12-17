//
//  BulletTournament.swift
//  ArenaStake
//
//  4-player bracket tournament system for Bullet mode
//

import Foundation
import SwiftUI
import FirebaseFirestore
import FirebaseAuth

// MARK: - Tournament Models

enum TournamentStatus: String, Codable {
    case waiting = "waiting"       // Waiting for players to join
    case semifinal = "semifinal"   // Semifinal matches in progress
    case final_ = "final"          // Final match in progress
    case completed = "completed"   // Tournament finished
}

enum MatchResult: String, Codable {
    case pending = "pending"
    case player1Won = "player1Won"
    case player2Won = "player2Won"
    case tie = "tie"
}

struct TournamentPlayer: Codable, Identifiable, Equatable {
    var id: String
    var username: String
    var score: Int
    var isReady: Bool
    var hasPlayed: Bool
    
    init(id: String, username: String) {
        self.id = id
        self.username = username
        self.score = 0
        self.isReady = false
        self.hasPlayed = false
    }
}

struct BracketMatch: Codable, Identifiable, Equatable {
    var id: String
    var player1Id: String?
    var player2Id: String?
    var player1Score: Int
    var player2Score: Int
    var result: MatchResult
    var winnerId: String?
    
    init(id: String = UUID().uuidString) {
        self.id = id
        self.player1Id = nil
        self.player2Id = nil
        self.player1Score = 0
        self.player2Score = 0
        self.result = .pending
        self.winnerId = nil
    }
}

struct BulletTournament: Codable, Identifiable, Equatable {
    var id: String
    var gameType: String
    var status: TournamentStatus
    var players: [TournamentPlayer]
    var semifinal1: BracketMatch
    var semifinal2: BracketMatch
    var finalMatch: BracketMatch
    
    // Entry & Prizes
    var entryType: String           // "coins" or "cash"
    var entryAmount: Double
    var prizePool: Double           // Total prize pool
    var firstPlacePrize: Double     // Winner gets 60%
    var secondPlacePrize: Double    // Runner-up gets 25%
    var thirdPlacePrize: Double     // 3rd/4th get 7.5% each
    
    var createdAt: Date
    var startedAt: Date?
    var completedAt: Date?
    
    var winnerId: String?
    var winnerUsername: String?
    
    init(
        id: String = UUID().uuidString,
        gameType: String,
        entryType: String,
        entryAmount: Double
    ) {
        self.id = id
        self.gameType = gameType
        self.status = .waiting
        self.players = []
        self.semifinal1 = BracketMatch(id: "\(id)_sf1")
        self.semifinal2 = BracketMatch(id: "\(id)_sf2")
        self.finalMatch = BracketMatch(id: "\(id)_final")
        self.entryType = entryType
        self.entryAmount = entryAmount
        
        // Prize distribution: 60% winner, 25% 2nd, 15% split for 3rd/4th
        let totalPool = entryAmount * 4 * 0.9 // 10% rake
        self.prizePool = totalPool
        self.firstPlacePrize = totalPool * 0.60
        self.secondPlacePrize = totalPool * 0.25
        self.thirdPlacePrize = totalPool * 0.075
        
        self.createdAt = Date()
        self.startedAt = nil
        self.completedAt = nil
        self.winnerId = nil
        self.winnerUsername = nil
    }
    
    var isFull: Bool {
        players.count >= 4
    }
    
    var playerCount: Int {
        players.count
    }
}

// MARK: - Tournament Manager

@MainActor
class BulletTournamentManager: ObservableObject {
    @Published var currentTournament: BulletTournament?
    @Published var availableTournaments: [BulletTournament] = []
    @Published var isSearching: Bool = false
    @Published var errorMessage: String?
    @Published var currentMatch: BracketMatch?
    @Published var opponentUsername: String?
    
    private let db = Firestore.firestore()
    private var tournamentListener: ListenerRegistration?
    
    var currentUserId: String? {
        Auth.auth().currentUser?.uid
    }
    
    // MARK: - Find or Create Tournament
    
    func joinTournament(gameType: String, entryType: String, entryAmount: Double, username: String) async {
        guard let userId = currentUserId else {
            errorMessage = "Not logged in"
            return
        }
        
        isSearching = true
        errorMessage = nil
        
        do {
            // Try to find an existing tournament with open slots
            let snapshot = try await db.collection("bullet_tournaments")
                .whereField("gameType", isEqualTo: gameType)
                .whereField("status", isEqualTo: TournamentStatus.waiting.rawValue)
                .whereField("entryAmount", isEqualTo: entryAmount)
                .whereField("entryType", isEqualTo: entryType)
                .limit(to: 10)
                .getDocuments()
            
            var joinedTournament: BulletTournament? = nil
            
            for doc in snapshot.documents {
                if var tournament = try? doc.data(as: BulletTournament.self) {
                    // Check if not full and user not already in it
                    if !tournament.isFull && !tournament.players.contains(where: { $0.id == userId }) {
                        // Join this tournament
                        let player = TournamentPlayer(id: userId, username: username)
                        tournament.players.append(player)
                        
                        // Update in Firestore
                        try await db.collection("bullet_tournaments").document(tournament.id).updateData([
                            "players": tournament.players.map { try! Firestore.Encoder().encode($0) }
                        ])
                        
                        joinedTournament = tournament
                        break
                    }
                }
            }
            
            // If no tournament found, create a new one
            if joinedTournament == nil {
                var newTournament = BulletTournament(
                    gameType: gameType,
                    entryType: entryType,
                    entryAmount: entryAmount
                )
                let player = TournamentPlayer(id: userId, username: username)
                newTournament.players.append(player)
                
                let docRef = db.collection("bullet_tournaments").document(newTournament.id)
                try docRef.setData(from: newTournament)
                
                joinedTournament = newTournament
            }
            
            currentTournament = joinedTournament
            
            // Start listening to tournament updates
            if let tournament = joinedTournament {
                startListening(tournamentId: tournament.id)
                
                // Check if tournament is now full and should start
                if tournament.isFull {
                    await startTournament(tournament)
                }
            }
            
            isSearching = false
            
        } catch {
            errorMessage = error.localizedDescription
            isSearching = false
        }
    }
    
    // MARK: - Start Tournament
    
    private func startTournament(_ tournament: BulletTournament) async {
        guard tournament.isFull else { return }
        
        var updatedTournament = tournament
        
        // Randomize player order for bracket seeding
        let shuffledPlayers = tournament.players.shuffled()
        
        // Assign players to semifinals
        // SF1: Player 0 vs Player 1
        // SF2: Player 2 vs Player 3
        updatedTournament.semifinal1.player1Id = shuffledPlayers[0].id
        updatedTournament.semifinal1.player2Id = shuffledPlayers[1].id
        updatedTournament.semifinal2.player1Id = shuffledPlayers[2].id
        updatedTournament.semifinal2.player2Id = shuffledPlayers[3].id
        
        updatedTournament.status = .semifinal
        updatedTournament.startedAt = Date()
        
        do {
            try await db.collection("bullet_tournaments").document(tournament.id).setData(from: updatedTournament)
        } catch {
            print("Error starting tournament: \(error)")
        }
    }
    
    // MARK: - Submit Score
    
    func submitScore(score: Int) async {
        guard let tournament = currentTournament,
              let userId = currentUserId else { return }
        
        var updatedTournament = tournament
        
        // Determine which match the player is in
        if tournament.status == .semifinal {
            // Check semifinal 1
            if tournament.semifinal1.player1Id == userId {
                updatedTournament.semifinal1.player1Score = score
            } else if tournament.semifinal1.player2Id == userId {
                updatedTournament.semifinal1.player2Score = score
            }
            // Check semifinal 2
            else if tournament.semifinal2.player1Id == userId {
                updatedTournament.semifinal2.player1Score = score
            } else if tournament.semifinal2.player2Id == userId {
                updatedTournament.semifinal2.player2Score = score
            }
            
            // Mark player as having played
            if let index = updatedTournament.players.firstIndex(where: { $0.id == userId }) {
                updatedTournament.players[index].hasPlayed = true
                updatedTournament.players[index].score = score
            }
            
            // Check if both semifinals are complete
            let sf1Complete = checkMatchComplete(updatedTournament.semifinal1)
            let sf2Complete = checkMatchComplete(updatedTournament.semifinal2)
            
            if sf1Complete && sf2Complete {
                // Determine winners and set up final
                updatedTournament.semifinal1 = determineWinner(updatedTournament.semifinal1)
                updatedTournament.semifinal2 = determineWinner(updatedTournament.semifinal2)
                
                updatedTournament.finalMatch.player1Id = updatedTournament.semifinal1.winnerId
                updatedTournament.finalMatch.player2Id = updatedTournament.semifinal2.winnerId
                
                // Reset hasPlayed for finalists
                for i in 0..<updatedTournament.players.count {
                    if updatedTournament.players[i].id == updatedTournament.finalMatch.player1Id ||
                       updatedTournament.players[i].id == updatedTournament.finalMatch.player2Id {
                        updatedTournament.players[i].hasPlayed = false
                    }
                }
                
                updatedTournament.status = .final_
            }
            
        } else if tournament.status == .final_ {
            // Final match
            if tournament.finalMatch.player1Id == userId {
                updatedTournament.finalMatch.player1Score = score
            } else if tournament.finalMatch.player2Id == userId {
                updatedTournament.finalMatch.player2Score = score
            }
            
            // Mark player as having played
            if let index = updatedTournament.players.firstIndex(where: { $0.id == userId }) {
                updatedTournament.players[index].hasPlayed = true
            }
            
            // Check if final is complete
            if checkMatchComplete(updatedTournament.finalMatch) {
                updatedTournament.finalMatch = determineWinner(updatedTournament.finalMatch)
                updatedTournament.winnerId = updatedTournament.finalMatch.winnerId
                if let winnerId = updatedTournament.winnerId,
                   let winner = updatedTournament.players.first(where: { $0.id == winnerId }) {
                    updatedTournament.winnerUsername = winner.username
                }
                updatedTournament.status = .completed
                updatedTournament.completedAt = Date()
                
                // Award prizes
                await awardPrizes(updatedTournament)
            }
        }
        
        // Update Firestore
        do {
            try await db.collection("bullet_tournaments").document(tournament.id).setData(from: updatedTournament)
        } catch {
            print("Error submitting score: \(error)")
        }
    }
    
    private func checkMatchComplete(_ match: BracketMatch) -> Bool {
        // Match is complete when both players have non-zero scores
        // (In a real app, you'd track this differently)
        return match.player1Score > 0 && match.player2Score > 0
    }
    
    private func determineWinner(_ match: BracketMatch) -> BracketMatch {
        var updatedMatch = match
        if match.player1Score > match.player2Score {
            updatedMatch.result = .player1Won
            updatedMatch.winnerId = match.player1Id
        } else if match.player2Score > match.player1Score {
            updatedMatch.result = .player2Won
            updatedMatch.winnerId = match.player2Id
        } else {
            // Tie - randomly pick winner or use other criteria
            updatedMatch.result = .tie
            updatedMatch.winnerId = Bool.random() ? match.player1Id : match.player2Id
        }
        return updatedMatch
    }
    
    // MARK: - Award Prizes
    
    private func awardPrizes(_ tournament: BulletTournament) async {
        guard tournament.status == .completed else { return }
        
        // First place (winner of final)
        if let winnerId = tournament.finalMatch.winnerId {
            await awardPrize(to: winnerId, type: tournament.entryType, amount: tournament.firstPlacePrize)
        }
        
        // Second place (loser of final)
        let secondPlaceId = tournament.finalMatch.player1Id == tournament.finalMatch.winnerId
            ? tournament.finalMatch.player2Id
            : tournament.finalMatch.player1Id
        if let secondId = secondPlaceId {
            await awardPrize(to: secondId, type: tournament.entryType, amount: tournament.secondPlacePrize)
        }
        
        // Third/Fourth place (losers of semifinals)
        let sf1LoserId = tournament.semifinal1.player1Id == tournament.semifinal1.winnerId
            ? tournament.semifinal1.player2Id
            : tournament.semifinal1.player1Id
        let sf2LoserId = tournament.semifinal2.player1Id == tournament.semifinal2.winnerId
            ? tournament.semifinal2.player2Id
            : tournament.semifinal2.player1Id
        
        if let loserId = sf1LoserId {
            await awardPrize(to: loserId, type: tournament.entryType, amount: tournament.thirdPlacePrize)
        }
        if let loserId = sf2LoserId {
            await awardPrize(to: loserId, type: tournament.entryType, amount: tournament.thirdPlacePrize)
        }
    }
    
    private func awardPrize(to userId: String, type: String, amount: Double) async {
        guard amount > 0 else { return }
        
        var updates: [String: Any] = [:]
        
        switch type {
        case "coins":
            updates["coinBalance"] = FieldValue.increment(Int64(Int(amount)))
        case "cash":
            updates["cashBalance"] = FieldValue.increment(amount)
        default:
            return
        }
        
        do {
            try await db.collection("users").document(userId).updateData(updates)
        } catch {
            print("Error awarding prize: \(error)")
        }
    }
    
    // MARK: - Listeners
    
    func startListening(tournamentId: String) {
        stopListening()
        
        tournamentListener = db.collection("bullet_tournaments").document(tournamentId)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }
                
                if let error = error {
                    print("Tournament listener error: \(error)")
                    return
                }
                
                guard let snapshot = snapshot, snapshot.exists else { return }
                
                if let tournament = try? snapshot.data(as: BulletTournament.self) {
                    Task { @MainActor in
                        self.currentTournament = tournament
                        self.updateCurrentMatch(tournament)
                    }
                }
            }
    }
    
    private func updateCurrentMatch(_ tournament: BulletTournament) {
        guard let userId = currentUserId else { return }
        
        if tournament.status == .semifinal {
            if tournament.semifinal1.player1Id == userId || tournament.semifinal1.player2Id == userId {
                currentMatch = tournament.semifinal1
                let opponentId = tournament.semifinal1.player1Id == userId
                    ? tournament.semifinal1.player2Id
                    : tournament.semifinal1.player1Id
                opponentUsername = tournament.players.first(where: { $0.id == opponentId })?.username
            } else if tournament.semifinal2.player1Id == userId || tournament.semifinal2.player2Id == userId {
                currentMatch = tournament.semifinal2
                let opponentId = tournament.semifinal2.player1Id == userId
                    ? tournament.semifinal2.player2Id
                    : tournament.semifinal2.player1Id
                opponentUsername = tournament.players.first(where: { $0.id == opponentId })?.username
            }
        } else if tournament.status == .final_ {
            if tournament.finalMatch.player1Id == userId || tournament.finalMatch.player2Id == userId {
                currentMatch = tournament.finalMatch
                let opponentId = tournament.finalMatch.player1Id == userId
                    ? tournament.finalMatch.player2Id
                    : tournament.finalMatch.player1Id
                opponentUsername = tournament.players.first(where: { $0.id == opponentId })?.username
            }
        }
    }
    
    func stopListening() {
        tournamentListener?.remove()
        tournamentListener = nil
    }
    
    func leaveTournament() async {
        guard let tournament = currentTournament,
              let userId = currentUserId,
              tournament.status == .waiting else { return }
        
        var updatedPlayers = tournament.players.filter { $0.id != userId }
        
        do {
            if updatedPlayers.isEmpty {
                // Delete tournament if no players left
                try await db.collection("bullet_tournaments").document(tournament.id).delete()
            } else {
                try await db.collection("bullet_tournaments").document(tournament.id).updateData([
                    "players": updatedPlayers.map { try! Firestore.Encoder().encode($0) }
                ])
            }
            
            stopListening()
            currentTournament = nil
        } catch {
            print("Error leaving tournament: \(error)")
        }
    }
    
    func reset() {
        stopListening()
        currentTournament = nil
        currentMatch = nil
        opponentUsername = nil
        isSearching = false
        errorMessage = nil
    }
}
