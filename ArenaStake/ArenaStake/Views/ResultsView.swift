//
//  ResultsView.swift
//  ArenaStake
//
//  View displaying game results and match history (Async matchmaking)
//

import SwiftUI

struct ResultsView: View {
    @EnvironmentObject var userManager: UserManager
    @StateObject private var gameEntryManager = GameEntryManager()
    @State private var selectedTab: ResultTab = .pending
    
    enum ResultTab: String, CaseIterable {
        case pending = "Pending"
        case completed = "Completed"
    }
    
    var body: some View {
        ZStack(alignment: .top) {
            ScrollView {
                VStack(spacing: 20) {
                    // Spacer for header
                    Color.clear.frame(height: 60)
                    
                    // Tab Selector
                    HStack(spacing: 0) {
                        ForEach(ResultTab.allCases, id: \.self) { tab in
                            Button(action: { selectedTab = tab }) {
                                VStack(spacing: 4) {
                                    HStack(spacing: 4) {
                                        Text(tab.rawValue)
                                            .font(.headline)
                                        
                                        if tab == .pending && !gameEntryManager.pendingResults.isEmpty {
                                            Text("\(gameEntryManager.pendingResults.count)")
                                                .font(.caption.weight(.bold))
                                                .foregroundColor(.white)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Color.orange)
                                                .clipShape(Capsule())
                                        }
                                        
                                        if tab == .completed && gameEntryManager.unviewedCount > 0 {
                                            Text("\(gameEntryManager.unviewedCount)")
                                                .font(.caption.weight(.bold))
                                                .foregroundColor(.white)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Color.green)
                                                .clipShape(Capsule())
                                        }
                                    }
                                    
                                    Rectangle()
                                        .fill(selectedTab == tab ? AppTheme.primaryBlue : Color.clear)
                                        .frame(height: 3)
                                }
                                .foregroundColor(selectedTab == tab ? .white : .gray)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.horizontal)
                    
                    // Results
                    if selectedTab == .pending {
                        PendingResultsList(entries: gameEntryManager.pendingResults)
                    } else {
                        CompletedResultsList(
                            entries: gameEntryManager.completedResults,
                            onMarkViewed: { id in
                                Task { await gameEntryManager.markResultViewed(id) }
                            }
                        )
                    }
                    
                    // Bottom padding
                    Color.clear.frame(height: 100)
                }
                .padding(.horizontal, 16)
            }
            .refreshable {
                await gameEntryManager.fetchResults()
            }
            
            // Currency Header
            CurrencyHeader()
        }
        .onAppear {
            print("DEBUG ResultsView: onAppear - fetching results...")
            Task { 
                await gameEntryManager.fetchResults()
                print("DEBUG ResultsView: fetch complete - pending=\(gameEntryManager.pendingResults.count), completed=\(gameEntryManager.completedResults.count)")
            }
        }
    }
}

// MARK: - Stats Summary

struct ResultsStatsSummary: View {
    @EnvironmentObject var userManager: UserManager
    
    var body: some View {
        VStack(spacing: 16) {
            Text("Your Stats")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(AppTheme.textPrimary)
            
            HStack(spacing: 12) {
                StatCard(
                    title: "Games Played",
                    value: "\(userManager.currentUser.gamesPlayed)",
                    iconName: "gamecontroller.fill",
                    color: AppTheme.primaryBlue
                )
                
                StatCard(
                    title: "Total Wins",
                    value: "\(userManager.currentUser.totalWins)",
                    iconName: "trophy.fill",
                    color: AppTheme.goldColor
                )
            }
            
            HStack(spacing: 12) {
                StatCard(
                    title: "Win Rate",
                    value: winRateString,
                    iconName: "percent",
                    color: AppTheme.successGreen
                )
                
                StatCard(
                    title: "Biggest Prize",
                    value: biggestPrizeString,
                    iconName: "dollarsign.circle.fill",
                    color: AppTheme.cashColor
                )
            }
        }
        .padding(20)
        .background(AppTheme.cardBackground)
        .cornerRadius(20)
    }
    
    var winRateString: String {
        guard userManager.currentUser.gamesPlayed > 0 else { return "0%" }
        let rate = Double(userManager.currentUser.totalWins) / Double(userManager.currentUser.gamesPlayed) * 100
        return String(format: "%.1f%%", rate)
    }
    
    var biggestPrizeString: String {
        String(format: "$%.2f", userManager.currentUser.biggestPrize)
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let iconName: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: iconName)
                .font(.title2)
                .foregroundColor(color)
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(AppTheme.textPrimary)
            
            Text(title)
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(AppTheme.backgroundSecondary)
        .cornerRadius(12)
    }
}

// MARK: - Pending Results List

struct PendingResultsList: View {
    let entries: [GameEntry]
    
    var body: some View {
        VStack(spacing: 12) {
            if entries.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "clock")
                        .font(.system(size: 50))
                        .foregroundColor(AppTheme.textMuted)
                    
                    Text("No pending games")
                        .font(.headline)
                        .foregroundColor(AppTheme.textSecondary)
                    
                    Text("Play some games and your scores will appear here while waiting for opponents!")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textMuted)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(40)
                .background(AppTheme.cardBackground)
                .cornerRadius(16)
            } else {
                ForEach(entries) { entry in
                    PendingEntryCard(entry: entry)
                }
            }
        }
    }
}

struct PendingEntryCard: View {
    let entry: GameEntry
    
    var body: some View {
        HStack(spacing: 12) {
            // Game Icon
            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.2))
                    .frame(width: 50, height: 50)
                
                Image(systemName: "clock.fill")
                    .font(.title3)
                    .foregroundColor(.orange)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(entry.gameType.replacingOccurrences(of: "_", with: " ").capitalized)
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                
                Text("Your Score: \(entry.score)")
                    .font(.subheadline)
                    .foregroundColor(.green)
                
                Text(formatDate(entry.playedAt))
                    .font(.caption)
                    .foregroundColor(AppTheme.textMuted)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text("PENDING")
                    .font(.caption.weight(.bold))
                    .foregroundColor(.orange)
                
                Text("+\(Int(entry.prizeAmount)) \(entry.prizeType)")
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .cornerRadius(12)
    }
    
    func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - Completed Results List

struct CompletedResultsList: View {
    let entries: [GameEntry]
    let onMarkViewed: (String) -> Void
    
    var body: some View {
        VStack(spacing: 12) {
            if entries.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "gamecontroller")
                        .font(.system(size: 50))
                        .foregroundColor(AppTheme.textMuted)
                    
                    Text("No completed games yet")
                        .font(.headline)
                        .foregroundColor(AppTheme.textSecondary)
                    
                    Text("Your match results will appear here once you've been paired with an opponent!")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textMuted)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(40)
                .background(AppTheme.cardBackground)
                .cornerRadius(16)
            } else {
                ForEach(entries) { entry in
                    CompletedEntryCard(entry: entry)
                        .onAppear {
                            if !entry.resultViewed {
                                onMarkViewed(entry.id)
                            }
                        }
                }
            }
        }
    }
}

struct CompletedEntryCard: View {
    let entry: GameEntry
    
    var won: Bool { entry.didWin ?? false }
    
    var body: some View {
        HStack(spacing: 12) {
            // Game Icon
            ZStack {
                Circle()
                    .fill(won ? AppTheme.successGreen.opacity(0.2) : AppTheme.errorRed.opacity(0.2))
                    .frame(width: 50, height: 50)
                
                Image(systemName: won ? "trophy.fill" : "xmark.circle.fill")
                    .font(.title3)
                    .foregroundColor(won ? AppTheme.successGreen : AppTheme.errorRed)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(entry.gameType.replacingOccurrences(of: "_", with: " ").capitalized)
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                
                if let opponent = entry.opponentUsername {
                    Text("vs \(opponent)")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }
                
                HStack(spacing: 8) {
                    Text("\(entry.score)")
                        .foregroundColor(.green)
                    Text("-")
                        .foregroundColor(.gray)
                    Text("\(entry.opponentScore ?? 0)")
                        .foregroundColor(.orange)
                }
                .font(.subheadline.weight(.semibold))
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text(won ? "WIN" : "LOSS")
                    .font(.caption.weight(.bold))
                    .foregroundColor(won ? AppTheme.successGreen : AppTheme.errorRed)
                
                if won, let prize = entry.prizeWon, prize > 0 {
                    Text("+\(Int(prize)) \(entry.prizeType)")
                        .font(.caption)
                        .foregroundColor(.green)
                }
                
                if !entry.resultViewed {
                    Text("NEW")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.blue)
                        .clipShape(Capsule())
                }
            }
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .cornerRadius(12)
    }
}

#Preview {
    ResultsView()
        .environmentObject(UserManager())
}
