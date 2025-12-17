//
//  User.swift
//  FAULT
//
//  User model and related data structures
//  Now integrated with Firebase Firestore
//

import Foundation
import SwiftUI
import FirebaseAuth
import FirebaseFirestore

// MARK: - Firestore Data Models

struct UserData: Codable, Identifiable, Equatable {
    var id: String
    var email: String
    var username: String
    var avatarName: String
    var joinDate: Date
    var gamesPlayed: Int
    var totalWins: Int
    var biggestPrize: Double
    var goldBalance: Int
    var coinBalance: Int
    var cashBalance: Double
    var vipProgress: Double
    var vipTarget: Double
    var highScores: [HighScoreData]
    
    var formattedJoinDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM yyyy"
        return "Joined \(formatter.string(from: joinDate))"
    }
    
    var formattedCashBalance: String {
        String(format: "$%.2f", cashBalance)
    }
    
    var vipProgressPercentage: Double {
        min(vipProgress / vipTarget, 1.0)
    }
}

struct HighScoreData: Codable, Identifiable, Equatable {
    var id: String
    var gameName: String
    var score: Int
    var percentile: Double
    var gameIconName: String
    
    init(id: String = UUID().uuidString, gameName: String, score: Int, percentile: Double, gameIconName: String = "gamecontroller.fill") {
        self.id = id
        self.gameName = gameName
        self.score = score
        self.percentile = percentile
        self.gameIconName = gameIconName
    }
    
    var formattedPercentile: String {
        String(format: "TOP %.1f%%", percentile)
    }
}

// MARK: - Legacy User Model (for compatibility)

struct User: Identifiable, Codable {
    let id: UUID
    var username: String
    var avatarName: String
    var joinDate: Date
    var gamesPlayed: Int
    var totalWins: Int
    var biggestPrize: Double
    var goldBalance: Int
    var coinBalance: Int
    var cashBalance: Double
    var vipProgress: Double
    var vipTarget: Double
    var highScores: [HighScore]
    var profileImageData: Data?
    
    init(
        id: UUID = UUID(),
        username: String = "Player",
        avatarName: String = "person.circle.fill",
        joinDate: Date = Date(),
        gamesPlayed: Int = 0,
        totalWins: Int = 0,
        biggestPrize: Double = 0,
        goldBalance: Int = 50,
        coinBalance: Int = 100,
        cashBalance: Double = 10.00,
        vipProgress: Double = 0,
        vipTarget: Double = 1000,
        highScores: [HighScore] = [],
        profileImageData: Data? = nil
    ) {
        self.id = id
        self.username = username
        self.avatarName = avatarName
        self.joinDate = joinDate
        self.gamesPlayed = gamesPlayed
        self.totalWins = totalWins
        self.biggestPrize = biggestPrize
        self.goldBalance = goldBalance
        self.coinBalance = coinBalance
        self.cashBalance = cashBalance
        self.vipProgress = vipProgress
        self.vipTarget = vipTarget
        self.highScores = highScores
        self.profileImageData = profileImageData
    }
    
    // Create from Firebase UserData
    init(from userData: UserData) {
        self.id = UUID()
        self.username = userData.username
        self.avatarName = userData.avatarName
        self.joinDate = userData.joinDate
        self.gamesPlayed = userData.gamesPlayed
        self.totalWins = userData.totalWins
        self.biggestPrize = userData.biggestPrize
        self.goldBalance = userData.goldBalance
        self.coinBalance = userData.coinBalance
        self.cashBalance = userData.cashBalance
        self.vipProgress = userData.vipProgress
        self.vipTarget = userData.vipTarget
        self.highScores = userData.highScores.map { HighScore(from: $0) }
        self.profileImageData = nil // Profile images stored locally
    }
    
    var formattedJoinDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM yyyy"
        return "Joined \(formatter.string(from: joinDate))"
    }
    
    var formattedCashBalance: String {
        String(format: "$%.2f", cashBalance)
    }
    
    var vipProgressPercentage: Double {
        min(vipProgress / vipTarget, 1.0)
    }
}

struct HighScore: Identifiable, Codable {
    let id: UUID
    let gameName: String
    let score: Int
    let percentile: Double
    let gameIconName: String
    
    init(
        id: UUID = UUID(),
        gameName: String,
        score: Int,
        percentile: Double,
        gameIconName: String = "gamecontroller.fill"
    ) {
        self.id = id
        self.gameName = gameName
        self.score = score
        self.percentile = percentile
        self.gameIconName = gameIconName
    }
    
    init(from data: HighScoreData) {
        self.id = UUID(uuidString: data.id) ?? UUID()
        self.gameName = data.gameName
        self.score = data.score
        self.percentile = data.percentile
        self.gameIconName = data.gameIconName
    }
    
    var formattedPercentile: String {
        String(format: "TOP %.1f%%", percentile)
    }
}

// MARK: - User Manager (Firebase-integrated)

class UserManager: ObservableObject {
    @Published var currentUser: User
    @Published var isLoading: Bool = false
    
    private let db = Firestore.firestore()
    private var userId: String? {
        Auth.auth().currentUser?.uid
    }
    
    init() {
        // Start with default user, will be updated from Firestore
        self.currentUser = User(
            username: "Player",
            gamesPlayed: 0,
            totalWins: 0,
            biggestPrize: 0,
            goldBalance: 50,
            coinBalance: 100,
            cashBalance: 0,
            vipProgress: 0,
            vipTarget: 1000,
            highScores: []
        )
    }
    
    // Update from Firestore UserData
    func updateFromFirestore(_ userData: UserData) {
        self.currentUser = User(from: userData)
    }
    
    func updateBalance(gold: Int? = nil, coins: Int? = nil, cash: Double? = nil) {
        // Update local state immediately
        if let gold = gold {
            currentUser.goldBalance += gold
        }
        if let coins = coins {
            currentUser.coinBalance += coins
        }
        if let cash = cash {
            currentUser.cashBalance += cash
        }
        
        // Sync to Firestore
        guard let userId = userId else { return }
        
        Task {
            var updates: [String: Any] = [:]
            
            if let gold = gold {
                updates["goldBalance"] = FieldValue.increment(Int64(gold))
            }
            if let coins = coins {
                updates["coinBalance"] = FieldValue.increment(Int64(coins))
            }
            if let cash = cash {
                updates["cashBalance"] = FieldValue.increment(cash)
            }
            
            guard !updates.isEmpty else { return }
            
            try? await db.collection("users").document(userId).updateData(updates)
        }
    }
    
    func recordGamePlayed(won: Bool, prize: Double = 0) {
        // Update local state
        currentUser.gamesPlayed += 1
        if won {
            currentUser.totalWins += 1
            if prize > currentUser.biggestPrize {
                currentUser.biggestPrize = prize
            }
        }
        currentUser.vipProgress += 1
        
        // Sync to Firestore
        guard let userId = userId else { return }
        
        Task {
            var updates: [String: Any] = [
                "gamesPlayed": FieldValue.increment(Int64(1)),
                "vipProgress": FieldValue.increment(1.0)
            ]
            
            if won {
                updates["totalWins"] = FieldValue.increment(Int64(1))
                if prize > 0 {
                    // Need to check and update biggest prize
                    let doc = try? await db.collection("users").document(userId).getDocument()
                    if let currentBiggest = doc?.data()?["biggestPrize"] as? Double,
                       prize > currentBiggest {
                        updates["biggestPrize"] = prize
                    }
                }
            }
            
            try? await db.collection("users").document(userId).updateData(updates)
        }
    }
}

// MARK: - Auth State

enum AuthState {
    case loading
    case unauthenticated
    case authenticated
}

// MARK: - Auth Manager

@MainActor
class AuthManager: ObservableObject {
    @Published var authState: AuthState = .loading
    @Published var currentUser: FirebaseAuth.User?
    @Published var errorMessage: String?
    @Published var isLoading: Bool = false
    
    private var authStateListener: AuthStateDidChangeListenerHandle?
    
    init() {
        setupAuthListener()
    }
    
    deinit {
        if let listener = authStateListener {
            Auth.auth().removeStateDidChangeListener(listener)
        }
    }
    
    private func setupAuthListener() {
        authStateListener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in
                self?.currentUser = user
                self?.authState = user != nil ? .authenticated : .unauthenticated
            }
        }
    }
    
    func signUp(email: String, password: String, username: String) async throws {
        isLoading = true
        errorMessage = nil
        
        do {
            let result = try await Auth.auth().createUser(withEmail: email, password: password)
            
            let userData = UserData(
                id: result.user.uid,
                email: email,
                username: username,
                avatarName: "person.circle.fill",
                joinDate: Date(),
                gamesPlayed: 0,
                totalWins: 0,
                biggestPrize: 0,
                goldBalance: 50,
                coinBalance: 100,
                cashBalance: 0.00,
                vipProgress: 0,
                vipTarget: 1000,
                highScores: []
            )
            
            let db = Firestore.firestore()
            try db.collection("users").document(userData.id).setData(from: userData)
            
            isLoading = false
        } catch {
            isLoading = false
            errorMessage = parseAuthError(error)
            throw error
        }
    }
    
    func signIn(email: String, password: String) async throws {
        isLoading = true
        errorMessage = nil
        
        do {
            try await Auth.auth().signIn(withEmail: email, password: password)
            isLoading = false
        } catch {
            isLoading = false
            errorMessage = parseAuthError(error)
            throw error
        }
    }
    
    func signOut() {
        do {
            try Auth.auth().signOut()
        } catch {
            errorMessage = "Failed to sign out: \(error.localizedDescription)"
        }
    }
    
    func resetPassword(email: String) async throws {
        isLoading = true
        errorMessage = nil
        
        do {
            try await Auth.auth().sendPasswordReset(withEmail: email)
            isLoading = false
        } catch {
            isLoading = false
            errorMessage = parseAuthError(error)
            throw error
        }
    }
    
    private func parseAuthError(_ error: Error) -> String {
        let nsError = error as NSError
        
        switch nsError.code {
        case AuthErrorCode.emailAlreadyInUse.rawValue:
            return "This email is already registered."
        case AuthErrorCode.invalidEmail.rawValue:
            return "Please enter a valid email address."
        case AuthErrorCode.weakPassword.rawValue:
            return "Password must be at least 6 characters."
        case AuthErrorCode.wrongPassword.rawValue:
            return "Incorrect password."
        case AuthErrorCode.userNotFound.rawValue:
            return "No account found with this email."
        case AuthErrorCode.networkError.rawValue:
            return "Network error. Check your connection."
        default:
            return error.localizedDescription
        }
    }
}

// MARK: - Firestore Manager

@MainActor
class FirestoreManager: ObservableObject {
    @Published var userData: UserData?
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    
    private let db = Firestore.firestore()
    private var listener: ListenerRegistration?
    
    func startListening(userId: String) {
        stopListening()
        isLoading = true
        
        listener = db.collection("users").document(userId)
            .addSnapshotListener { [weak self] snapshot, error in
                Task { @MainActor in
                    self?.isLoading = false
                    
                    if let error = error {
                        self?.errorMessage = "Failed to load data: \(error.localizedDescription)"
                        return
                    }
                    
                    guard let snapshot = snapshot, snapshot.exists else {
                        self?.errorMessage = "User data not found"
                        return
                    }
                    
                    do {
                        self?.userData = try snapshot.data(as: UserData.self)
                    } catch {
                        self?.errorMessage = "Failed to decode user data"
                    }
                }
            }
    }
    
    func stopListening() {
        listener?.remove()
        listener = nil
    }
    
    func updateBalance(userId: String, gold: Int? = nil, coins: Int? = nil, cash: Double? = nil) async throws {
        var updates: [String: Any] = [:]
        
        if let gold = gold {
            updates["goldBalance"] = FieldValue.increment(Int64(gold))
        }
        if let coins = coins {
            updates["coinBalance"] = FieldValue.increment(Int64(coins))
        }
        if let cash = cash {
            updates["cashBalance"] = FieldValue.increment(cash)
        }
        
        guard !updates.isEmpty else { return }
        
        try await db.collection("users").document(userId).updateData(updates)
    }
}

// MARK: - Async Game Entry Model (Play First, Match Later)

enum GameEntryStatus: String, Codable {
    case pending = "pending"        // Waiting to be matched
    case matched = "matched"        // Matched with opponent, result determined
    case expired = "expired"        // No match found within time limit
}

/// A single player's game submission - gets matched with another player's entry later
struct GameEntry: Codable, Identifiable {
    var id: String
    var gameType: String                    // e.g., "flappy_frenzy", "hooping_3d"
    var gameMode: String                    // e.g., "Free", "Casual", "Ranked"
    var status: GameEntryStatus
    
    // Player info
    var playerId: String
    var playerUsername: String
    var score: Int
    
    // Entry & Prize
    var entryType: String                   // "free", "coins", "cash"
    var entryAmount: Double
    var prizeType: String                   // "coins", "cash"
    var prizeAmount: Double
    
    // Match result (filled when matched)
    var matchedEntryId: String?
    var opponentId: String?
    var opponentUsername: String?
    var opponentScore: Int?
    var didWin: Bool?
    var prizeWon: Double?
    
    // Timestamps
    var playedAt: Date
    var matchedAt: Date?
    
    // Has user seen the result?
    var resultViewed: Bool
    
    init(
        id: String = UUID().uuidString,
        gameType: String,
        gameMode: String,
        playerId: String,
        playerUsername: String,
        score: Int,
        entryType: String,
        entryAmount: Double,
        prizeType: String,
        prizeAmount: Double
    ) {
        self.id = id
        self.gameType = gameType
        self.gameMode = gameMode
        self.status = .pending
        self.playerId = playerId
        self.playerUsername = playerUsername
        self.score = score
        self.entryType = entryType
        self.entryAmount = entryAmount
        self.prizeType = prizeType
        self.prizeAmount = prizeAmount
        self.matchedEntryId = nil
        self.opponentId = nil
        self.opponentUsername = nil
        self.opponentScore = nil
        self.didWin = nil
        self.prizeWon = nil
        self.playedAt = Date()
        self.matchedAt = nil
        self.resultViewed = false
    }
}

// MARK: - Legacy Game Match Model (for compatibility)

enum GameMatchStatus: String, Codable {
    case matching = "matching"
    case playing = "playing"
    case completed = "completed"
    case cancelled = "cancelled"
}

struct GameMatch: Codable, Identifiable {
    var id: String
    var gameType: String                    // e.g., "trivia_duel", "block_blast"
    var gameMode: String                    // e.g., "Free", "Casual", "Ranked"
    var status: GameMatchStatus
    
    // Players
    var player1Id: String
    var player1Username: String
    var player2Id: String?
    var player2Username: String?
    
    // Ready state
    var player1Ready: Bool
    var player2Ready: Bool
    
    // Scores
    var player1Score: Int
    var player2Score: Int
    var player1Finished: Bool
    var player2Finished: Bool
    
    // Entry & Prize
    var entryType: String                   // "free", "coins", "cash"
    var entryAmount: Double
    var prizeType: String                   // "coins", "cash"
    var prizeAmount: Double
    
    // Winner
    var winnerId: String?
    var winnerUsername: String?
    
    // Timestamps
    var createdAt: Date
    var startedAt: Date?
    var completedAt: Date?
    
    // Game-specific data (for trivia, stores question indices)
    var gameData: [String: String]?
    
    init(
        id: String = UUID().uuidString,
        gameType: String,
        gameMode: String,
        player1Id: String,
        player1Username: String,
        entryType: String,
        entryAmount: Double,
        prizeType: String,
        prizeAmount: Double
    ) {
        self.id = id
        self.gameType = gameType
        self.gameMode = gameMode
        self.status = .matching
        self.player1Id = player1Id
        self.player1Username = player1Username
        self.player2Id = nil
        self.player2Username = nil
        self.player1Ready = false
        self.player2Ready = false
        self.player1Score = 0
        self.player2Score = 0
        self.player1Finished = false
        self.player2Finished = false
        self.entryType = entryType
        self.entryAmount = entryAmount
        self.prizeType = prizeType
        self.prizeAmount = prizeAmount
        self.winnerId = nil
        self.winnerUsername = nil
        self.createdAt = Date()
        self.startedAt = nil
        self.completedAt = nil
        self.gameData = nil
    }
}

// MARK: - Async Game Entry Manager (Play First, Match Later)

@MainActor
class GameEntryManager: ObservableObject {
    @Published var isSubmitting: Bool = false
    @Published var submissionComplete: Bool = false
    @Published var errorMessage: String?
    @Published var lastSubmittedEntry: GameEntry?
    
    // Results
    @Published var pendingResults: [GameEntry] = []
    @Published var completedResults: [GameEntry] = []
    @Published var unviewedCount: Int = 0
    
    private let db = Firestore.firestore()
    
    var currentUserId: String? {
        Auth.auth().currentUser?.uid
    }
    
    // MARK: - Submit Game Entry (Called after game finishes)
    
    func submitGameEntry(
        gameType: String,
        gameMode: String,
        username: String,
        score: Int,
        entryType: String,
        entryAmount: Double,
        prizeType: String,
        prizeAmount: Double
    ) async {
        guard let userId = currentUserId else {
            errorMessage = "Not logged in"
            return
        }
        
        isSubmitting = true
        errorMessage = nil
        
        let entry = GameEntry(
            gameType: gameType,
            gameMode: gameMode,
            playerId: userId,
            playerUsername: username,
            score: score,
            entryType: entryType,
            entryAmount: entryAmount,
            prizeType: prizeType,
            prizeAmount: prizeAmount
        )
        
        do {
            // Submit the entry - encode and write with async/await
            let docRef = db.collection("game_entries").document(entry.id)
            let encodedData = try Firestore.Encoder().encode(entry)
            try await docRef.setData(encodedData)
            print("DEBUG submitGameEntry: Successfully wrote entry \(entry.id) to Firebase")
            print("DEBUG submitGameEntry: gameType=\(gameType), score=\(score), userId=\(userId)")
            
            lastSubmittedEntry = entry
            
            // Try to find a match immediately
            let matched = await tryMatchEntry(entry)
            
            // If matched, refresh the entry to get updated status
            if matched {
                if let updatedDoc = try? await db.collection("game_entries").document(entry.id).getDocument(),
                   let updatedEntry = try? updatedDoc.data(as: GameEntry.self) {
                    lastSubmittedEntry = updatedEntry
                    print("DEBUG: Updated lastSubmittedEntry with match result")
                }
            }
            
            isSubmitting = false
            submissionComplete = true
            
        } catch {
            print("DEBUG: Failed to submit entry - \(error.localizedDescription)")
            errorMessage = error.localizedDescription
            isSubmitting = false
        }
    }
    
    // MARK: - Try to Match Entry with Another Player
    
    private func tryMatchEntry(_ entry: GameEntry) async -> Bool {
        do {
            // Find pending entries for same game type/mode from other players
            let snapshot = try await db.collection("game_entries")
                .whereField("gameType", isEqualTo: entry.gameType)
                .whereField("gameMode", isEqualTo: entry.gameMode)
                .whereField("status", isEqualTo: "pending")
                .whereField("entryAmount", isEqualTo: entry.entryAmount)
                .limit(to: 20)
                .getDocuments()
            
            print("DEBUG tryMatchEntry: Found \(snapshot.documents.count) potential opponents")
            
            // Find an entry from a different player
            var opponentEntry: GameEntry? = nil
            for doc in snapshot.documents {
                if let e = try? doc.data(as: GameEntry.self),
                   e.playerId != entry.playerId,
                   e.id != entry.id {
                    opponentEntry = e
                    break
                }
            }
            
            guard var opponent = opponentEntry else {
                print("DEBUG: No opponent found, entry stays pending")
                return false
            }
            
            print("DEBUG: Found opponent \(opponent.playerUsername) with score \(opponent.score)")
            
            // Determine winner
            let playerWon = entry.score > opponent.score
            let opponentWon = opponent.score > entry.score
            let isTie = entry.score == opponent.score
            
            // Calculate prizes (winner takes pool, tie = both get entry back)
            let totalPrize = entry.prizeAmount + opponent.prizeAmount
            let playerPrize: Double = playerWon ? totalPrize : (isTie ? entry.prizeAmount : 0)
            let opponentPrize: Double = opponentWon ? totalPrize : (isTie ? opponent.prizeAmount : 0)
            
            // Update player's entry
            try await db.collection("game_entries").document(entry.id).updateData([
                "status": GameEntryStatus.matched.rawValue,
                "matchedEntryId": opponent.id,
                "opponentId": opponent.playerId,
                "opponentUsername": opponent.playerUsername,
                "opponentScore": opponent.score,
                "didWin": playerWon,
                "prizeWon": playerPrize,
                "matchedAt": Date()
            ])
            
            // Update opponent's entry
            try await db.collection("game_entries").document(opponent.id).updateData([
                "status": GameEntryStatus.matched.rawValue,
                "matchedEntryId": entry.id,
                "opponentId": entry.playerId,
                "opponentUsername": entry.playerUsername,
                "opponentScore": entry.score,
                "didWin": opponentWon,
                "prizeWon": opponentPrize,
                "matchedAt": Date()
            ])
            
            // Award prizes
            if playerWon {
                await awardPrize(to: entry.playerId, type: entry.prizeType, amount: playerPrize)
            } else if opponentWon {
                await awardPrize(to: opponent.playerId, type: entry.prizeType, amount: opponentPrize)
            } else {
                // Tie - refund both
                await awardPrize(to: entry.playerId, type: entry.prizeType, amount: playerPrize)
                await awardPrize(to: opponent.playerId, type: entry.prizeType, amount: opponentPrize)
            }
            
            print("DEBUG: Match complete! \(entry.playerUsername):\(entry.score) vs \(opponent.playerUsername):\(opponent.score)")
            return true
            
        } catch {
            print("DEBUG: Match attempt failed - \(error.localizedDescription)")
            return false
        }
    }
    
    // MARK: - Fetch User's Game Results
    
    func fetchResults() async {
        guard let userId = currentUserId else {
            print("DEBUG fetchResults: No user ID")
            return
        }
        
        print("DEBUG fetchResults: Fetching for user \(userId)")
        
        do {
            // Simple query - just filter by playerId (no ordering to avoid needing composite index)
            let snapshot = try await db.collection("game_entries")
                .whereField("playerId", isEqualTo: userId)
                .getDocuments()
            
            print("DEBUG fetchResults: Found \(snapshot.documents.count) entries")
            
            var pending: [GameEntry] = []
            var completed: [GameEntry] = []
            var unviewed = 0
            
            for doc in snapshot.documents {
                if let entry = try? doc.data(as: GameEntry.self) {
                    print("DEBUG fetchResults: Entry \(entry.id) - status: \(entry.status.rawValue), score: \(entry.score)")
                    if entry.status == .pending {
                        pending.append(entry)
                    } else if entry.status == .matched {
                        completed.append(entry)
                        if !entry.resultViewed {
                            unviewed += 1
                        }
                    }
                } else {
                    print("DEBUG fetchResults: Failed to decode entry \(doc.documentID)")
                }
            }
            
            // Sort locally by playedAt descending
            pending.sort { $0.playedAt > $1.playedAt }
            completed.sort { $0.playedAt > $1.playedAt }
            
            self.pendingResults = pending
            self.completedResults = completed
            self.unviewedCount = unviewed
            
            print("DEBUG fetchResults: \(pending.count) pending, \(completed.count) completed")
            
        } catch {
            print("DEBUG fetchResults: Error - \(error.localizedDescription)")
            errorMessage = error.localizedDescription
        }
    }
    
    // MARK: - Mark Result as Viewed
    
    func markResultViewed(_ entryId: String) async {
        do {
            try await db.collection("game_entries").document(entryId).updateData([
                "resultViewed": true
            ])
            
            // Update local state
            if let index = completedResults.firstIndex(where: { $0.id == entryId }) {
                completedResults[index].resultViewed = true
                unviewedCount = max(0, unviewedCount - 1)
            }
        } catch {
            print("DEBUG: Failed to mark result viewed - \(error.localizedDescription)")
        }
    }
    
    // MARK: - Award Prize
    
    private func awardPrize(to userId: String, type: String, amount: Double) async {
        guard amount > 0 else { return }
        
        var updates: [String: Any] = [:]
        
        switch type {
        case "coins":
            updates["coinBalance"] = FieldValue.increment(Int64(Int(amount)))
        case "cash":
            updates["cashBalance"] = FieldValue.increment(amount)
        case "gold":
            updates["goldBalance"] = FieldValue.increment(Int64(Int(amount)))
        default:
            return
        }
        
        do {
            try await db.collection("users").document(userId).updateData(updates)
        } catch {
            print("DEBUG: Failed to award prize - \(error.localizedDescription)")
        }
    }
    
    // MARK: - Reset for new game
    
    func reset() {
        isSubmitting = false
        submissionComplete = false
        errorMessage = nil
        lastSubmittedEntry = nil
    }
}

// MARK: - Legacy MatchmakingManager (kept for compatibility during transition)

@MainActor
class MatchmakingManager: ObservableObject {
    @Published var currentMatch: GameMatch?
    @Published var matchStatus: MatchmakingStatus = .idle
    @Published var opponentScore: Int = 0
    @Published var opponentFinished: Bool = false
    @Published var errorMessage: String?
    
    private let db = Firestore.firestore()
    
    enum MatchmakingStatus: Equatable {
        case idle
        case searching
        case found
        case playing
        case waitingForOpponent
        case completed(won: Bool)
        case error(String)
    }
    
    var currentUserId: String? { Auth.auth().currentUser?.uid }
    var isPlayer1: Bool { currentMatch?.player1Id == currentUserId }
    
    func reset() {
        currentMatch = nil
        matchStatus = .idle
        opponentScore = 0
        opponentFinished = false
        errorMessage = nil
    }
}
