//
//  BulletBracketView.swift
//  ArenaStake
//
//  4-player bracket view for Bullet tournaments
//

import SwiftUI

struct BulletBracketView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var userManager: UserManager
    @ObservedObject var tournamentManager: BulletTournamentManager
    let game: Game
    
    var body: some View {
        ZStack {
            // Background
            AppTheme.backgroundPrimary.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                header
                
                if let tournament = tournamentManager.currentTournament {
                    ScrollView {
                        VStack(spacing: 24) {
                            // Status banner
                            statusBanner(tournament)
                            
                            // Bracket visualization
                            bracketView(tournament)
                            
                            // Prize pool info
                            prizePoolCard(tournament)
                            
                            // Action button
                            actionButton(tournament)
                        }
                        .padding()
                    }
                } else if tournamentManager.isSearching {
                    searchingView
                } else {
                    Text("No tournament found")
                        .foregroundColor(.gray)
                }
            }
        }
    }
    
    // MARK: - Header
    
    private var header: some View {
        HStack {
            Button(action: {
                Task {
                    await tournamentManager.leaveTournament()
                }
                dismiss()
            }) {
                Image(systemName: "xmark")
                    .font(.title2)
                    .foregroundColor(.white)
            }
            
            Spacer()
            
            Text("Bullet Tournament")
                .font(.headline)
                .foregroundColor(.white)
            
            Spacer()
            
            // Placeholder for symmetry
            Image(systemName: "xmark")
                .font(.title2)
                .foregroundColor(.clear)
        }
        .padding()
        .background(AppTheme.cardBackground)
    }
    
    // MARK: - Status Banner
    
    private func statusBanner(_ tournament: BulletTournament) -> some View {
        HStack {
            Image(systemName: statusIcon(tournament.status))
                .font(.title2)
                .foregroundColor(statusColor(tournament.status))
            
            VStack(alignment: .leading, spacing: 2) {
                Text(statusTitle(tournament.status))
                    .font(.headline)
                    .foregroundColor(.white)
                
                Text(statusSubtitle(tournament))
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            if tournament.status == .waiting {
                Text("\(tournament.playerCount)/4")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(AppTheme.primaryBlue)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(statusColor(tournament.status).opacity(0.15))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(statusColor(tournament.status).opacity(0.3), lineWidth: 1)
                )
        )
    }
    
    private func statusIcon(_ status: TournamentStatus) -> String {
        switch status {
        case .waiting: return "hourglass"
        case .semifinal: return "sportscourt"
        case .final_: return "trophy"
        case .completed: return "checkmark.circle.fill"
        }
    }
    
    private func statusColor(_ status: TournamentStatus) -> Color {
        switch status {
        case .waiting: return .orange
        case .semifinal: return .blue
        case .final_: return .purple
        case .completed: return .green
        }
    }
    
    private func statusTitle(_ status: TournamentStatus) -> String {
        switch status {
        case .waiting: return "Waiting for Players"
        case .semifinal: return "Semifinals"
        case .final_: return "Finals"
        case .completed: return "Tournament Complete"
        }
    }
    
    private func statusSubtitle(_ tournament: BulletTournament) -> String {
        switch tournament.status {
        case .waiting: return "Tournament starts when 4 players join"
        case .semifinal: return "Winners advance to the final"
        case .final_: return "Battle for first place!"
        case .completed:
            if let winner = tournament.winnerUsername {
                return "\(winner) wins!"
            }
            return "Thanks for playing!"
        }
    }
    
    // MARK: - Bracket View
    
    private func bracketView(_ tournament: BulletTournament) -> some View {
        HStack(alignment: .center, spacing: 20) {
            // Semifinals column
            VStack(spacing: 40) {
                matchCard(
                    title: "Semifinal 1",
                    match: tournament.semifinal1,
                    players: tournament.players,
                    isActive: tournament.status == .semifinal
                )
                
                matchCard(
                    title: "Semifinal 2",
                    match: tournament.semifinal2,
                    players: tournament.players,
                    isActive: tournament.status == .semifinal
                )
            }
            
            // Connector lines
            VStack(spacing: 0) {
                Rectangle()
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 30, height: 2)
                
                Rectangle()
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 2, height: 80)
                
                Rectangle()
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 30, height: 2)
            }
            
            // Final column
            VStack {
                matchCard(
                    title: "🏆 Final",
                    match: tournament.finalMatch,
                    players: tournament.players,
                    isActive: tournament.status == .final_,
                    isFinal: true
                )
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.03))
        )
    }
    
    private func matchCard(title: String, match: BracketMatch, players: [TournamentPlayer], isActive: Bool, isFinal: Bool = false) -> some View {
        VStack(spacing: 8) {
            Text(title)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(isActive ? .white : .gray)
            
            VStack(spacing: 4) {
                playerRow(
                    playerId: match.player1Id,
                    score: match.player1Score,
                    players: players,
                    isWinner: match.winnerId == match.player1Id && match.result != .pending
                )
                
                Rectangle()
                    .fill(Color.gray.opacity(0.3))
                    .frame(height: 1)
                
                playerRow(
                    playerId: match.player2Id,
                    score: match.player2Score,
                    players: players,
                    isWinner: match.winnerId == match.player2Id && match.result != .pending
                )
            }
            .padding(10)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isActive ? AppTheme.primaryBlue.opacity(0.2) : Color.white.opacity(0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(isActive ? AppTheme.primaryBlue : Color.white.opacity(0.1), lineWidth: isActive ? 2 : 1)
                    )
            )
        }
        .frame(width: isFinal ? 140 : 120)
    }
    
    private func playerRow(playerId: String?, score: Int, players: [TournamentPlayer], isWinner: Bool) -> some View {
        HStack {
            if let id = playerId, let player = players.first(where: { $0.id == id }) {
                if isWinner {
                    Image(systemName: "crown.fill")
                        .font(.caption2)
                        .foregroundColor(.yellow)
                }
                
                Text(player.username)
                    .font(.caption)
                    .fontWeight(isWinner ? .bold : .regular)
                    .foregroundColor(isWinner ? .yellow : .white)
                    .lineLimit(1)
                
                Spacer()
                
                if score > 0 {
                    Text("\(score)")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(isWinner ? .yellow : .white)
                }
            } else {
                Text("TBD")
                    .font(.caption)
                    .foregroundColor(.gray)
                    .italic()
                
                Spacer()
            }
        }
    }
    
    // MARK: - Prize Pool Card
    
    private func prizePoolCard(_ tournament: BulletTournament) -> some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "dollarsign.circle.fill")
                    .foregroundColor(.yellow)
                Text("Prize Pool")
                    .font(.headline)
                    .foregroundColor(.white)
                Spacer()
                Text(formatPrize(tournament.prizePool, type: tournament.entryType))
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(.yellow)
            }
            
            Divider().background(Color.gray.opacity(0.3))
            
            HStack(spacing: 20) {
                prizeItem(place: "1st", amount: tournament.firstPlacePrize, type: tournament.entryType, color: .yellow)
                prizeItem(place: "2nd", amount: tournament.secondPlacePrize, type: tournament.entryType, color: .gray)
                prizeItem(place: "3rd", amount: tournament.thirdPlacePrize, type: tournament.entryType, color: .orange)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white.opacity(0.05))
        )
    }
    
    private func prizeItem(place: String, amount: Double, type: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(place)
                .font(.caption)
                .foregroundColor(color)
            Text(formatPrize(amount, type: type))
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity)
    }
    
    private func formatPrize(_ amount: Double, type: String) -> String {
        if type == "cash" {
            return String(format: "$%.2f", amount)
        } else {
            return "\(Int(amount)) coins"
        }
    }
    
    // MARK: - Action Button
    
    private func actionButton(_ tournament: BulletTournament) -> some View {
        Group {
            if shouldShowPlayButton(tournament) {
                Button(action: {
                    // TODO: Launch game with tournament context
                }) {
                    HStack {
                        Image(systemName: "play.fill")
                        Text("Play Match")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(AppTheme.primaryBlue)
                    )
                }
            } else if tournament.status == .completed {
                Button(action: {
                    tournamentManager.reset()
                    dismiss()
                }) {
                    Text("Back to Lobby")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.gray)
                        )
                }
            }
        }
    }
    
    private func shouldShowPlayButton(_ tournament: BulletTournament) -> Bool {
        guard let userId = tournamentManager.currentUserId else { return false }
        
        // Check if user has a match to play
        if tournament.status == .semifinal {
            let inSF1 = tournament.semifinal1.player1Id == userId || tournament.semifinal1.player2Id == userId
            let inSF2 = tournament.semifinal2.player1Id == userId || tournament.semifinal2.player2Id == userId
            let hasPlayed = tournament.players.first(where: { $0.id == userId })?.hasPlayed ?? true
            return (inSF1 || inSF2) && !hasPlayed
        } else if tournament.status == .final_ {
            let inFinal = tournament.finalMatch.player1Id == userId || tournament.finalMatch.player2Id == userId
            let hasPlayed = tournament.players.first(where: { $0.id == userId })?.hasPlayed ?? true
            return inFinal && !hasPlayed
        }
        
        return false
    }
    
    // MARK: - Searching View
    
    private var searchingView: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.5)
                .tint(AppTheme.primaryBlue)
            
            Text("Finding tournament...")
                .font(.headline)
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Bullet Lobby View (Entry point)

struct BulletLobbyView: View {
    @EnvironmentObject var userManager: UserManager
    @StateObject private var tournamentManager = BulletTournamentManager()
    @State private var showBracket = false
    @State private var selectedStakeIndex = 0
    
    let game: Game
    
    let coinStakes: [(entry: Int, prize: Int)] = [
        (50, 180),
        (100, 360),
        (250, 900),
        (500, 1800)
    ]
    
    let cashStakes: [(entry: Double, prize: Double)] = [
        (0.50, 1.80),
        (1.00, 3.60),
        (2.50, 9.00),
        (5.00, 18.00)
    ]
    
    @State private var useCash = false
    
    var body: some View {
        VStack(spacing: 20) {
            // Header
            HStack {
                Image(systemName: "timer")
                    .font(.title2)
                    .foregroundColor(AppTheme.primaryBlue)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Bullet Tournament")
                        .font(.headline)
                        .foregroundColor(.white)
                    Text("4-player bracket • Fast matches")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                
                Spacer()
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.white.opacity(0.05))
            )
            
            // Currency toggle
            Picker("Currency", selection: $useCash) {
                Text("Coins").tag(false)
                Text("Cash").tag(true)
            }
            .pickerStyle(.segmented)
            
            // Stake selection
            VStack(alignment: .leading, spacing: 12) {
                Text("Select Entry")
                    .font(.subheadline)
                    .foregroundColor(.gray)
                
                if useCash {
                    stakeGrid(cashStakes: cashStakes)
                } else {
                    stakeGrid(coinStakes: coinStakes)
                }
            }
            
            // Prize info
            prizeInfo
            
            // Join button
            Button(action: joinTournament) {
                HStack {
                    if tournamentManager.isSearching {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "person.3.fill")
                        Text("Find Tournament")
                    }
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(AppTheme.primaryBlue)
                )
            }
            .disabled(tournamentManager.isSearching)
        }
        .padding()
        .fullScreenCover(isPresented: $showBracket) {
            BulletBracketView(tournamentManager: tournamentManager, game: game)
                .environmentObject(userManager)
        }
        .    onChange(of: tournamentManager.currentTournament) { tournament in
            if tournament != nil {
                showBracket = true
            }
        }
    }
    
    private func stakeGrid(coinStakes: [(entry: Int, prize: Int)]) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            ForEach(Array(coinStakes.enumerated()), id: \.offset) { index, stake in
                stakeButton(
                    entry: "\(stake.entry)",
                    prize: "\(stake.prize)",
                    icon: "circle.fill",
                    isSelected: selectedStakeIndex == index && !useCash
                ) {
                    selectedStakeIndex = index
                }
            }
        }
    }
    
    private func stakeGrid(cashStakes: [(entry: Double, prize: Double)]) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            ForEach(Array(cashStakes.enumerated()), id: \.offset) { index, stake in
                stakeButton(
                    entry: String(format: "$%.2f", stake.entry),
                    prize: String(format: "$%.2f", stake.prize),
                    icon: "dollarsign.circle.fill",
                    isSelected: selectedStakeIndex == index && useCash
                ) {
                    selectedStakeIndex = index
                }
            }
        }
    }
    
    private func stakeButton(entry: String, prize: String, icon: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                HStack(spacing: 4) {
                    Image(systemName: icon)
                        .font(.caption)
                        .foregroundColor(useCash ? .green : .yellow)
                    Text(entry)
                        .font(.headline)
                        .foregroundColor(.white)
                }
                
                Text("Win \(prize)")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? AppTheme.primaryBlue.opacity(0.3) : Color.white.opacity(0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(isSelected ? AppTheme.primaryBlue : Color.white.opacity(0.1), lineWidth: isSelected ? 2 : 1)
                    )
            )
        }
    }
    
    private var prizeInfo: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Prize Distribution")
                    .font(.caption)
                    .foregroundColor(.gray)
                
                HStack(spacing: 12) {
                    Label("60%", systemImage: "trophy.fill")
                        .font(.caption2)
                        .foregroundColor(.yellow)
                    Label("25%", systemImage: "medal.fill")
                        .font(.caption2)
                        .foregroundColor(.gray)
                    Label("15%", systemImage: "star.fill")
                        .font(.caption2)
                        .foregroundColor(.orange)
                }
            }
            
            Spacer()
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.white.opacity(0.03))
        )
    }
    
    private func joinTournament() {
        let entryType = useCash ? "cash" : "coins"
        let entryAmount: Double
        
        if useCash {
            entryAmount = cashStakes[selectedStakeIndex].entry
        } else {
            entryAmount = Double(coinStakes[selectedStakeIndex].entry)
        }
        
        Task {
            await tournamentManager.joinTournament(
                gameType: game.name.lowercased().replacingOccurrences(of: " ", with: "_"),
                entryType: entryType,
                entryAmount: entryAmount,
                username: userManager.currentUser.username
            )
        }
    }
}
