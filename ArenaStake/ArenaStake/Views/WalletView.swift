//
//  WalletView.swift
//  FAULT
//
//  Crypto wallet management view for deposits and withdrawals
//

import SwiftUI
import CoreImage.CIFilterBuiltins

struct WalletView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var userManager: UserManager
    @StateObject private var walletManager = CryptoWalletManager()
    
    @State private var selectedCrypto: CryptoType = .bitcoin
    @State private var showDepositSheet = false
    @State private var showWithdrawSheet = false
    @State private var showTransactionHistory = false
    
    var body: some View {
        NavigationView {
            ZStack {
                AppTheme.backgroundPrimary.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 20) {
                        // Total Balance Card
                        TotalBalanceCard(
                            totalUsd: walletManager.totalUsdValue,
                            cashBalance: userManager.currentUser.cashBalance
                        )
                        
                        // Quick Actions
                        QuickActionsRow(
                            onDeposit: { showDepositSheet = true },
                            onWithdraw: { showWithdrawSheet = true },
                            onHistory: { showTransactionHistory = true }
                        )
                        
                        // Crypto Wallets
                        CryptoWalletsSection(
                            wallets: walletManager.wallets,
                            prices: walletManager.prices,
                            onSelect: { crypto in
                                selectedCrypto = crypto
                                showDepositSheet = true
                            }
                        )
                        
                        // Recent Transactions
                        RecentTransactionsSection(transactions: walletManager.transactions)
                        
                        Color.clear.frame(height: 40)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
                }
                
                if walletManager.isLoading {
                    LoadingOverlay()
                }
            }
            .navigationTitle("Wallet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(AppTheme.primaryBlue)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        Task {
                            await walletManager.fetchPrices()
                        }
                    }) {
                        Image(systemName: "arrow.clockwise")
                            .foregroundColor(AppTheme.primaryBlue)
                    }
                }
            }
            .onAppear {
                walletManager.startListening()
                Task {
                    await walletManager.generateAllWallets()
                    await walletManager.fetchPrices()
                }
            }
            .onDisappear {
                walletManager.stopListening()
            }
            .sheet(isPresented: $showDepositSheet) {
                DepositView(cryptoType: selectedCrypto, walletManager: walletManager)
            }
            .sheet(isPresented: $showWithdrawSheet) {
                WithdrawView(walletManager: walletManager)
                    .environmentObject(userManager)
            }
            .sheet(isPresented: $showTransactionHistory) {
                TransactionHistoryView(transactions: walletManager.transactions)
            }
            .alert("Success", isPresented: .init(
                get: { walletManager.successMessage != nil },
                set: { if !$0 { walletManager.clearMessages() } }
            )) {
                Button("OK") { walletManager.clearMessages() }
            } message: {
                Text(walletManager.successMessage ?? "")
            }
            .alert("Error", isPresented: .init(
                get: { walletManager.errorMessage != nil },
                set: { if !$0 { walletManager.clearMessages() } }
            )) {
                Button("OK") { walletManager.clearMessages() }
            } message: {
                Text(walletManager.errorMessage ?? "")
            }
        }
    }
}

// MARK: - Total Balance Card

struct TotalBalanceCard: View {
    let totalUsd: Double
    let cashBalance: Double
    
    var body: some View {
        VStack(spacing: 16) {
            Text("Total Balance")
                .font(.subheadline)
                .foregroundColor(AppTheme.textSecondary)
            
            Text(String(format: "$%.2f", cashBalance))
                .font(.system(size: 42, weight: .bold))
                .foregroundColor(AppTheme.textPrimary)
            
            HStack(spacing: 4) {
                Image(systemName: "bitcoinsign.circle.fill")
                    .foregroundColor(.orange)
                Text("Crypto Value: \(String(format: "$%.2f", totalUsd))")
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(
            LinearGradient(
                colors: [AppTheme.primaryBlue.opacity(0.2), AppTheme.cardBackground],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .cornerRadius(20)
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(AppTheme.primaryBlue.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Quick Actions Row

struct QuickActionsRow: View {
    let onDeposit: () -> Void
    let onWithdraw: () -> Void
    let onHistory: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            QuickActionButton(
                iconName: "arrow.down.circle.fill",
                title: "Deposit",
                color: AppTheme.successGreen,
                action: onDeposit
            )
            
            QuickActionButton(
                iconName: "arrow.up.circle.fill",
                title: "Withdraw",
                color: AppTheme.warningOrange,
                action: onWithdraw
            )
            
            QuickActionButton(
                iconName: "clock.fill",
                title: "History",
                color: AppTheme.primaryBlue,
                action: onHistory
            )
        }
    }
}

struct QuickActionButton: View {
    let iconName: String
    let title: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: iconName)
                    .font(.title2)
                    .foregroundColor(color)
                
                Text(title)
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(AppTheme.cardBackground)
            .cornerRadius(16)
        }
    }
}

// MARK: - Crypto Wallets Section

struct CryptoWalletsSection: View {
    let wallets: [CryptoWalletData]
    let prices: [CryptoType: CryptoPrice]
    let onSelect: (CryptoType) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Your Wallets")
                .font(.headline)
                .foregroundColor(AppTheme.textPrimary)
            
            ForEach(CryptoType.allCases) { cryptoType in
                let wallet = wallets.first { $0.cryptoType == cryptoType.rawValue }
                let price = prices[cryptoType]
                
                CryptoWalletRow(
                    cryptoType: cryptoType,
                    balance: wallet?.balance ?? 0,
                    price: price?.usdPrice ?? 0,
                    change24h: price?.change24h ?? 0,
                    onTap: { onSelect(cryptoType) }
                )
            }
        }
    }
}

struct CryptoWalletRow: View {
    let cryptoType: CryptoType
    let balance: Double
    let price: Double
    let change24h: Double
    let onTap: () -> Void
    
    var usdValue: Double {
        balance * price
    }
    
    var cryptoColor: Color {
        Color(hex: cryptoType.color) ?? AppTheme.primaryBlue
    }
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                // Crypto Icon
                ZStack {
                    Circle()
                        .fill(cryptoColor.opacity(0.2))
                        .frame(width: 48, height: 48)
                    
                    Image(systemName: cryptoType.iconName)
                        .font(.title2)
                        .foregroundColor(cryptoColor)
                }
                
                // Name and Network
                VStack(alignment: .leading, spacing: 4) {
                    Text(cryptoType.name)
                        .font(.headline)
                        .foregroundColor(AppTheme.textPrimary)
                    
                    Text(cryptoType.networkName)
                        .font(.caption)
                        .foregroundColor(AppTheme.textMuted)
                }
                
                Spacer()
                
                // Balance and Value
                VStack(alignment: .trailing, spacing: 4) {
                    Text(String(format: "%.6f", balance))
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(AppTheme.textPrimary)
                    
                    HStack(spacing: 4) {
                        Text(String(format: "$%.2f", usdValue))
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                        
                        Text(String(format: "%+.1f%%", change24h))
                            .font(.caption2)
                            .foregroundColor(change24h >= 0 ? AppTheme.successGreen : AppTheme.errorRed)
                    }
                }
                
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(AppTheme.textMuted)
            }
            .padding(16)
            .background(AppTheme.cardBackground)
            .cornerRadius(16)
        }
    }
}

// MARK: - Recent Transactions Section

struct RecentTransactionsSection: View {
    let transactions: [CryptoTransaction]
    
    var recentTransactions: [CryptoTransaction] {
        Array(transactions.prefix(5))
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Transactions")
                .font(.headline)
                .foregroundColor(AppTheme.textPrimary)
            
            if recentTransactions.isEmpty {
                EmptyTransactionsView()
            } else {
                ForEach(recentTransactions) { transaction in
                    TransactionRow(transaction: transaction)
                }
            }
        }
    }
}

struct EmptyTransactionsView: View {
    var body: some View {
        HStack {
            Image(systemName: "arrow.left.arrow.right")
                .font(.title2)
                .foregroundColor(AppTheme.textMuted)
            
            VStack(alignment: .leading, spacing: 4) {
                Text("No transactions yet")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
                
                Text("Deposit crypto to get started")
                    .font(.caption)
                    .foregroundColor(AppTheme.textMuted)
            }
            
            Spacer()
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .cornerRadius(16)
    }
}

struct TransactionRow: View {
    let transaction: CryptoTransaction
    
    var isDeposit: Bool {
        transaction.transactionType == TransactionType.deposit.rawValue
    }
    
    var cryptoColor: Color {
        guard let type = transaction.cryptoTypeEnum else { return AppTheme.primaryBlue }
        return Color(hex: type.color) ?? AppTheme.primaryBlue
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Icon
            ZStack {
                Circle()
                    .fill(isDeposit ? AppTheme.successGreen.opacity(0.2) : AppTheme.warningOrange.opacity(0.2))
                    .frame(width: 40, height: 40)
                
                Image(systemName: isDeposit ? "arrow.down" : "arrow.up")
                    .font(.subheadline)
                    .foregroundColor(isDeposit ? AppTheme.successGreen : AppTheme.warningOrange)
            }
            
            // Details
            VStack(alignment: .leading, spacing: 4) {
                Text(isDeposit ? "Deposit" : "Withdrawal")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(AppTheme.textPrimary)
                
                Text(transaction.cryptoTypeEnum?.name ?? transaction.cryptoType)
                    .font(.caption)
                    .foregroundColor(AppTheme.textMuted)
            }
            
            Spacer()
            
            // Amount
            VStack(alignment: .trailing, spacing: 4) {
                Text("\(isDeposit ? "+" : "-")\(String(format: "%.6f", transaction.amount))")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(isDeposit ? AppTheme.successGreen : AppTheme.warningOrange)
                
                Text(String(format: "$%.2f", transaction.usdValue))
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }
            
            // Status
            StatusBadge(status: transaction.status)
        }
        .padding(12)
        .background(AppTheme.cardBackground)
        .cornerRadius(12)
    }
}

struct StatusBadge: View {
    let status: String
    
    var statusColor: Color {
        switch status {
        case "confirmed": return AppTheme.successGreen
        case "pending": return AppTheme.warningOrange
        case "failed": return AppTheme.errorRed
        default: return AppTheme.textMuted
        }
    }
    
    var body: some View {
        Text(status.capitalized)
            .font(.caption2)
            .fontWeight(.medium)
            .foregroundColor(statusColor)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(statusColor.opacity(0.15))
            .cornerRadius(8)
    }
}

// MARK: - Deposit View

struct DepositView: View {
    @Environment(\.dismiss) var dismiss
    let cryptoType: CryptoType
    @ObservedObject var walletManager: CryptoWalletManager
    
    @State private var depositAmount: String = ""
    @State private var showQRCode = true
    
    var depositAddress: DepositAddress? {
        walletManager.getDepositAddress(for: cryptoType)
    }
    
    var cryptoColor: Color {
        Color(hex: cryptoType.color) ?? AppTheme.primaryBlue
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                AppTheme.backgroundPrimary.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Crypto Header
                        VStack(spacing: 8) {
                            ZStack {
                                Circle()
                                    .fill(cryptoColor.opacity(0.2))
                                    .frame(width: 80, height: 80)
                                
                                Image(systemName: cryptoType.iconName)
                                    .font(.system(size: 36))
                                    .foregroundColor(cryptoColor)
                            }
                            
                            Text("Deposit \(cryptoType.name)")
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(AppTheme.textPrimary)
                            
                            Text(cryptoType.networkName)
                                .font(.caption)
                                .foregroundColor(AppTheme.textMuted)
                        }
                        .padding(.top, 20)
                        
                        // QR Code
                        if let address = depositAddress {
                            VStack(spacing: 16) {
                                if showQRCode {
                                    QRCodeView(data: address.qrCodeData)
                                        .frame(width: 200, height: 200)
                                        .padding(16)
                                        .background(Color.white)
                                        .cornerRadius(16)
                                }
                                
                                // Address
                                VStack(spacing: 8) {
                                    Text("Deposit Address")
                                        .font(.caption)
                                        .foregroundColor(AppTheme.textSecondary)
                                    
                                    Text(address.address)
                                        .font(.system(.caption, design: .monospaced))
                                        .foregroundColor(AppTheme.textPrimary)
                                        .multilineTextAlignment(.center)
                                        .padding(.horizontal)
                                    
                                    Button(action: {
                                        UIPasteboard.general.string = address.address
                                    }) {
                                        HStack {
                                            Image(systemName: "doc.on.doc")
                                            Text("Copy Address")
                                        }
                                        .font(.subheadline)
                                        .foregroundColor(AppTheme.primaryBlue)
                                    }
                                    .padding(.top, 8)
                                }
                            }
                            .padding(20)
                            .background(AppTheme.cardBackground)
                            .cornerRadius(20)
                        }
                        
                        // Simulate Deposit (For Testing)
                        VStack(spacing: 16) {
                            Text("Quick Deposit (Test Mode)")
                                .font(.headline)
                                .foregroundColor(AppTheme.textPrimary)
                            
                            TextField("USD Amount", text: $depositAmount)
                                .keyboardType(.decimalPad)
                                .textFieldStyle(.plain)
                                .padding()
                                .background(AppTheme.backgroundSecondary)
                                .cornerRadius(12)
                                .foregroundColor(AppTheme.textPrimary)
                            
                            Button(action: {
                                Task {
                                    if let amount = Double(depositAmount), amount > 0 {
                                        try? await walletManager.simulateDeposit(
                                            cryptoType: cryptoType,
                                            usdAmount: amount
                                        )
                                        dismiss()
                                    }
                                }
                            }) {
                                Text("Deposit Now")
                                    .font(.headline)
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(AppTheme.successGreen)
                                    .cornerRadius(16)
                            }
                            .disabled(Double(depositAmount) ?? 0 <= 0)
                        }
                        .padding(20)
                        .background(AppTheme.cardBackground)
                        .cornerRadius(20)
                        
                        // Warning
                        HStack(spacing: 12) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(AppTheme.warningOrange)
                            
                            Text("Only send \(cryptoType.rawValue) to this address. Sending other assets may result in permanent loss.")
                                .font(.caption)
                                .foregroundColor(AppTheme.textSecondary)
                        }
                        .padding(16)
                        .background(AppTheme.warningOrange.opacity(0.1))
                        .cornerRadius(12)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle("Deposit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(AppTheme.primaryBlue)
                }
            }
        }
    }
}

// MARK: - Withdraw View

struct WithdrawView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var userManager: UserManager
    @ObservedObject var walletManager: CryptoWalletManager
    
    @State private var selectedCrypto: CryptoType = .bitcoin
    @State private var withdrawAmount: String = ""
    @State private var destinationAddress: String = ""
    @State private var showConfirmation = false
    
    var selectedWallet: CryptoWalletData? {
        walletManager.wallets.first { $0.cryptoType == selectedCrypto.rawValue }
    }
    
    var cryptoAmount: Double {
        guard let usdAmount = Double(withdrawAmount),
              let price = walletManager.prices[selectedCrypto]?.usdPrice,
              price > 0 else { return 0 }
        return usdAmount / price
    }
    
    var canWithdraw: Bool {
        guard let wallet = selectedWallet,
              let amount = Double(withdrawAmount),
              amount > 0,
              !destinationAddress.isEmpty else { return false }
        return cryptoAmount <= wallet.balance
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                AppTheme.backgroundPrimary.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Select Crypto
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Select Cryptocurrency")
                                .font(.headline)
                                .foregroundColor(AppTheme.textPrimary)
                            
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(CryptoType.allCases) { crypto in
                                        CryptoSelectButton(
                                            cryptoType: crypto,
                                            isSelected: selectedCrypto == crypto,
                                            balance: walletManager.wallets.first { $0.cryptoType == crypto.rawValue }?.balance ?? 0
                                        ) {
                                            selectedCrypto = crypto
                                        }
                                    }
                                }
                            }
                        }
                        
                        // Amount Input
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Amount (USD)")
                                .font(.headline)
                                .foregroundColor(AppTheme.textPrimary)
                            
                            TextField("0.00", text: $withdrawAmount)
                                .keyboardType(.decimalPad)
                                .textFieldStyle(.plain)
                                .font(.title)
                                .foregroundColor(AppTheme.textPrimary)
                                .padding()
                                .background(AppTheme.backgroundSecondary)
                                .cornerRadius(12)
                            
                            if cryptoAmount > 0 {
                                Text("≈ \(String(format: "%.6f", cryptoAmount)) \(selectedCrypto.rawValue)")
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textSecondary)
                            }
                            
                            if let wallet = selectedWallet {
                                Text("Available: \(String(format: "%.6f", wallet.balance)) \(selectedCrypto.rawValue)")
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textMuted)
                            }
                        }
                        
                        // Destination Address
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Destination Address")
                                .font(.headline)
                                .foregroundColor(AppTheme.textPrimary)
                            
                            TextField("Enter \(selectedCrypto.rawValue) address", text: $destinationAddress)
                                .textFieldStyle(.plain)
                                .font(.system(.body, design: .monospaced))
                                .foregroundColor(AppTheme.textPrimary)
                                .padding()
                                .background(AppTheme.backgroundSecondary)
                                .cornerRadius(12)
                                .autocapitalization(.none)
                                .disableAutocorrection(true)
                        }
                        
                        // Withdraw Button
                        Button(action: {
                            showConfirmation = true
                        }) {
                            Text("Withdraw")
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(canWithdraw ? AppTheme.warningOrange : AppTheme.textMuted)
                                .cornerRadius(16)
                        }
                        .disabled(!canWithdraw)
                        
                        // Warning
                        HStack(spacing: 12) {
                            Image(systemName: "info.circle.fill")
                                .foregroundColor(AppTheme.primaryBlue)
                            
                            Text("Withdrawals are processed within 1-2 hours. Double-check the address before confirming.")
                                .font(.caption)
                                .foregroundColor(AppTheme.textSecondary)
                        }
                        .padding(16)
                        .background(AppTheme.primaryBlue.opacity(0.1))
                        .cornerRadius(12)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 20)
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle("Withdraw")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(AppTheme.primaryBlue)
                }
            }
            .alert("Confirm Withdrawal", isPresented: $showConfirmation) {
                Button("Cancel", role: .cancel) { }
                Button("Confirm", role: .destructive) {
                    Task {
                        try? await walletManager.requestWithdrawal(
                            cryptoType: selectedCrypto,
                            amount: cryptoAmount,
                            toAddress: destinationAddress
                        )
                        dismiss()
                    }
                }
            } message: {
                Text("Withdraw \(String(format: "%.6f", cryptoAmount)) \(selectedCrypto.rawValue) ($\(withdrawAmount)) to \(destinationAddress.prefix(10))...?")
            }
        }
    }
}

struct CryptoSelectButton: View {
    let cryptoType: CryptoType
    let isSelected: Bool
    let balance: Double
    let action: () -> Void
    
    var cryptoColor: Color {
        Color(hex: cryptoType.color) ?? AppTheme.primaryBlue
    }
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: cryptoType.iconName)
                    .font(.title2)
                    .foregroundColor(isSelected ? cryptoColor : AppTheme.textMuted)
                
                Text(cryptoType.rawValue)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(isSelected ? AppTheme.textPrimary : AppTheme.textMuted)
                
                Text(String(format: "%.4f", balance))
                    .font(.caption2)
                    .foregroundColor(AppTheme.textSecondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(isSelected ? cryptoColor.opacity(0.2) : AppTheme.cardBackground)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? cryptoColor : Color.clear, lineWidth: 2)
            )
        }
    }
}

// MARK: - Transaction History View

struct TransactionHistoryView: View {
    @Environment(\.dismiss) var dismiss
    let transactions: [CryptoTransaction]
    
    var body: some View {
        NavigationView {
            ZStack {
                AppTheme.backgroundPrimary.ignoresSafeArea()
                
                if transactions.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "clock")
                            .font(.system(size: 48))
                            .foregroundColor(AppTheme.textMuted)
                        
                        Text("No transactions yet")
                            .font(.headline)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(transactions) { transaction in
                                TransactionRow(transaction: transaction)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 16)
                    }
                }
            }
            .navigationTitle("Transaction History")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(AppTheme.primaryBlue)
                }
            }
        }
    }
}

// MARK: - QR Code View

struct QRCodeView: View {
    let data: String
    
    var qrImage: UIImage? {
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(data.utf8)
        
        guard let outputImage = filter.outputImage else { return nil }
        
        let scale = UIScreen.main.scale
        let transform = CGAffineTransform(scaleX: 10 * scale, y: 10 * scale)
        let scaledImage = outputImage.transformed(by: transform)
        
        guard let cgImage = context.createCGImage(scaledImage, from: scaledImage.extent) else { return nil }
        
        return UIImage(cgImage: cgImage)
    }
    
    var body: some View {
        if let image = qrImage {
            Image(uiImage: image)
                .interpolation(.none)
                .resizable()
                .scaledToFit()
        } else {
            Rectangle()
                .fill(Color.gray.opacity(0.3))
        }
    }
}

// MARK: - Loading Overlay

struct LoadingOverlay: View {
    var body: some View {
        ZStack {
            Color.black.opacity(0.5)
                .ignoresSafeArea()
            
            VStack(spacing: 16) {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .scaleEffect(1.5)
                
                Text("Processing...")
                    .font(.subheadline)
                    .foregroundColor(.white)
            }
            .padding(32)
            .background(AppTheme.cardBackground)
            .cornerRadius(16)
        }
    }
}

// MARK: - Color Extension

extension Color {
    init?(hex: String) {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        hexSanitized = hexSanitized.replacingOccurrences(of: "#", with: "")
        
        var rgb: UInt64 = 0
        
        guard Scanner(string: hexSanitized).scanHexInt64(&rgb) else { return nil }
        
        let r = Double((rgb & 0xFF0000) >> 16) / 255.0
        let g = Double((rgb & 0x00FF00) >> 8) / 255.0
        let b = Double(rgb & 0x0000FF) / 255.0
        
        self.init(red: r, green: g, blue: b)
    }
}
