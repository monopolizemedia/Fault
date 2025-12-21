//
//  CryptoWalletManager.swift
//  FAULT
//
//  Manages crypto wallet generation, storage, and transactions
//  Integrates with Firebase for secure wallet storage
//

import Foundation
import SwiftUI
import FirebaseAuth
import FirebaseFirestore
import CryptoKit

// MARK: - Crypto Wallet Manager

@MainActor
class CryptoWalletManager: ObservableObject {
    @Published var wallets: [CryptoWalletData] = []
    @Published var transactions: [CryptoTransaction] = []
    @Published var prices: [CryptoType: CryptoPrice] = CryptoPrice.defaultPrices
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var successMessage: String?
    
    private let db = Firestore.firestore()
    private var walletsListener: ListenerRegistration?
    private var transactionsListener: ListenerRegistration?
    
    private let encryptionKey = "fault-wallet-encryption-key-2024"
    
    var currentUserId: String? {
        Auth.auth().currentUser?.uid
    }
    
    var totalUsdValue: Double {
        wallets.reduce(0) { total, wallet in
            guard let type = wallet.cryptoTypeEnum,
                  let price = prices[type] else { return total }
            return total + (wallet.balance * price.usdPrice)
        }
    }
    
    // MARK: - Initialization
    
    init() {
        // Prices will be fetched when needed
    }
    
    deinit {
        walletsListener?.remove()
        transactionsListener?.remove()
    }
    
    // MARK: - Start/Stop Listening
    
    func startListening() {
        guard let userId = currentUserId else { return }
        
        stopListening()
        isLoading = true
        
        // Listen to wallets
        walletsListener = db.collection("crypto_wallets")
            .whereField("userId", isEqualTo: userId)
            .addSnapshotListener { [weak self] snapshot, error in
                Task { @MainActor in
                    self?.isLoading = false
                    
                    if let error = error {
                        self?.errorMessage = "Failed to load wallets: \(error.localizedDescription)"
                        return
                    }
                    
                    guard let documents = snapshot?.documents else { return }
                    
                    self?.wallets = documents.compactMap { doc in
                        try? doc.data(as: CryptoWalletData.self)
                    }
                }
            }
        
        // Listen to transactions
        transactionsListener = db.collection("crypto_transactions")
            .whereField("userId", isEqualTo: userId)
            .order(by: "createdAt", descending: true)
            .limit(to: 50)
            .addSnapshotListener { [weak self] snapshot, error in
                Task { @MainActor in
                    guard let documents = snapshot?.documents else { return }
                    
                    self?.transactions = documents.compactMap { doc in
                        try? doc.data(as: CryptoTransaction.self)
                    }
                }
            }
    }
    
    func stopListening() {
        walletsListener?.remove()
        walletsListener = nil
        transactionsListener?.remove()
        transactionsListener = nil
    }
    
    // MARK: - Wallet Generation
    
    func generateWallet(for cryptoType: CryptoType) async throws -> CryptoWalletData {
        guard let userId = currentUserId else {
            throw WalletError.notAuthenticated
        }
        
        // Check if wallet already exists in local cache
        if let existing = wallets.first(where: { $0.cryptoType == cryptoType.rawValue }) {
            return existing
        }
        
        // Query Firebase directly to check if wallet exists (in case local cache isn't loaded yet)
        let existingSnapshot = try await db.collection("crypto_wallets")
            .whereField("userId", isEqualTo: userId)
            .whereField("cryptoType", isEqualTo: cryptoType.rawValue)
            .limit(to: 1)
            .getDocuments()
        
        if let existingDoc = existingSnapshot.documents.first,
           let existingWallet = try? existingDoc.data(as: CryptoWalletData.self) {
            return existingWallet
        }
        
        isLoading = true
        errorMessage = nil
        
        defer { isLoading = false }
        
        // Generate wallet address and private key based on crypto type
        let (address, privateKey) = generateKeyPair(for: cryptoType)
        
        // Encrypt private key before storing
        let encryptedKey = encryptPrivateKey(privateKey)
        
        let walletId = UUID().uuidString
        let now = Date()
        
        let wallet = CryptoWalletData(
            id: walletId,
            userId: userId,
            cryptoType: cryptoType.rawValue,
            address: address,
            encryptedPrivateKey: encryptedKey,
            balance: 0,
            createdAt: now,
            updatedAt: now
        )
        
        // Save to Firebase
        let docRef = db.collection("crypto_wallets").document(walletId)
        try docRef.setData(from: wallet)
        
        successMessage = "\(cryptoType.name) wallet created successfully!"
        
        return wallet
    }
    
    func generateAllWallets() async {
        guard let userId = currentUserId else { return }
        
        isLoading = true
        
        // First, fetch all existing wallets from Firebase to ensure we have the latest data
        do {
            let snapshot = try await db.collection("crypto_wallets")
                .whereField("userId", isEqualTo: userId)
                .getDocuments()
            
            let existingWallets = snapshot.documents.compactMap { doc in
                try? doc.data(as: CryptoWalletData.self)
            }
            
            // Update local cache
            self.wallets = existingWallets
            
            // Only generate wallets for crypto types that don't exist yet
            for cryptoType in CryptoType.allCases {
                if !existingWallets.contains(where: { $0.cryptoType == cryptoType.rawValue }) {
                    do {
                        let newWallet = try await generateWallet(for: cryptoType)
                        self.wallets.append(newWallet)
                    } catch {
                        print("Failed to generate \(cryptoType.name) wallet: \(error)")
                    }
                }
            }
        } catch {
            print("Failed to fetch existing wallets: \(error)")
        }
        
        isLoading = false
    }
    
    // MARK: - Key Generation (Simulated - In production use proper crypto libraries)
    
    private func generateKeyPair(for cryptoType: CryptoType) -> (address: String, privateKey: String) {
        // Generate random bytes for private key
        var keyBytes = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, keyBytes.count, &keyBytes)
        let privateKeyHex = keyBytes.map { String(format: "%02x", $0) }.joined()
        
        // Generate address based on crypto type
        let address: String
        switch cryptoType {
        case .bitcoin:
            // Bitcoin addresses start with 1, 3, or bc1
            address = "bc1q" + generateRandomHex(length: 38)
        case .ethereum, .bnb:
            // Ethereum/BNB addresses start with 0x
            address = "0x" + generateRandomHex(length: 40)
        case .solana:
            // Solana addresses are base58 encoded
            address = generateBase58Address(length: 44)
        }
        
        return (address, privateKeyHex)
    }
    
    private func generateRandomHex(length: Int) -> String {
        var bytes = [UInt8](repeating: 0, count: length / 2)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return bytes.map { String(format: "%02x", $0) }.joined().prefix(length).lowercased()
    }
    
    private func generateBase58Address(length: Int) -> String {
        let base58Chars = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"
        var result = ""
        for _ in 0..<length {
            let randomIndex = Int.random(in: 0..<base58Chars.count)
            let index = base58Chars.index(base58Chars.startIndex, offsetBy: randomIndex)
            result.append(base58Chars[index])
        }
        return result
    }
    
    // MARK: - Encryption
    
    private func encryptPrivateKey(_ privateKey: String) -> String {
        guard let data = privateKey.data(using: .utf8) else { return "" }
        let key = SymmetricKey(data: SHA256.hash(data: encryptionKey.data(using: .utf8)!))
        
        do {
            let sealedBox = try AES.GCM.seal(data, using: key)
            return sealedBox.combined?.base64EncodedString() ?? ""
        } catch {
            print("Encryption failed: \(error)")
            return ""
        }
    }
    
    private func decryptPrivateKey(_ encrypted: String) -> String? {
        guard let data = Data(base64Encoded: encrypted) else { return nil }
        let key = SymmetricKey(data: SHA256.hash(data: encryptionKey.data(using: .utf8)!))
        
        do {
            let sealedBox = try AES.GCM.SealedBox(combined: data)
            let decryptedData = try AES.GCM.open(sealedBox, using: key)
            return String(data: decryptedData, encoding: .utf8)
        } catch {
            print("Decryption failed: \(error)")
            return nil
        }
    }
    
    // MARK: - Deposit Handling
    
    func processDeposit(cryptoType: CryptoType, amount: Double, txHash: String) async throws {
        guard let userId = currentUserId else {
            throw WalletError.notAuthenticated
        }
        
        guard let wallet = wallets.first(where: { $0.cryptoType == cryptoType.rawValue }) else {
            throw WalletError.walletNotFound
        }
        
        let price = prices[cryptoType]?.usdPrice ?? 0
        let usdValue = amount * price
        
        isLoading = true
        errorMessage = nil
        
        defer { isLoading = false }
        
        // Create transaction record
        let transactionId = UUID().uuidString
        let transaction = CryptoTransaction(
            id: transactionId,
            userId: userId,
            walletId: wallet.id,
            cryptoType: cryptoType.rawValue,
            transactionType: TransactionType.deposit.rawValue,
            amount: amount,
            usdValue: usdValue,
            fromAddress: nil,
            toAddress: wallet.address,
            txHash: txHash,
            status: TransactionStatus.confirmed.rawValue,
            createdAt: Date(),
            confirmedAt: Date()
        )
        
        // Save transaction
        let txRef = db.collection("crypto_transactions").document(transactionId)
        try txRef.setData(from: transaction)
        
        // Update wallet balance
        try await db.collection("crypto_wallets").document(wallet.id).updateData([
            "balance": FieldValue.increment(amount),
            "updatedAt": Date()
        ])
        
        // Update user's cash balance immediately
        try await db.collection("users").document(userId).updateData([
            "cashBalance": FieldValue.increment(usdValue)
        ])
        
        successMessage = "Deposited \(String(format: "%.6f", amount)) \(cryptoType.rawValue) ($\(String(format: "%.2f", usdValue)))"
    }
    
    // Simulate deposit for testing (in production, this would be triggered by blockchain monitoring)
    func simulateDeposit(cryptoType: CryptoType, usdAmount: Double) async throws {
        guard let price = prices[cryptoType]?.usdPrice, price > 0 else {
            throw WalletError.invalidAmount
        }
        
        let cryptoAmount = usdAmount / price
        let fakeTxHash = "0x" + generateRandomHex(length: 64)
        
        try await processDeposit(cryptoType: cryptoType, amount: cryptoAmount, txHash: fakeTxHash)
    }
    
    // MARK: - Withdrawal Handling
    
    func requestWithdrawal(cryptoType: CryptoType, amount: Double, toAddress: String) async throws {
        guard let userId = currentUserId else {
            throw WalletError.notAuthenticated
        }
        
        guard let wallet = wallets.first(where: { $0.cryptoType == cryptoType.rawValue }) else {
            throw WalletError.walletNotFound
        }
        
        guard wallet.balance >= amount else {
            throw WalletError.insufficientBalance
        }
        
        guard isValidAddress(toAddress, for: cryptoType) else {
            throw WalletError.invalidAddress
        }
        
        let price = prices[cryptoType]?.usdPrice ?? 0
        let usdValue = amount * price
        
        isLoading = true
        errorMessage = nil
        
        defer { isLoading = false }
        
        // Create transaction record
        let transactionId = UUID().uuidString
        let transaction = CryptoTransaction(
            id: transactionId,
            userId: userId,
            walletId: wallet.id,
            cryptoType: cryptoType.rawValue,
            transactionType: TransactionType.withdrawal.rawValue,
            amount: amount,
            usdValue: usdValue,
            fromAddress: wallet.address,
            toAddress: toAddress,
            txHash: nil,
            status: TransactionStatus.pending.rawValue,
            createdAt: Date(),
            confirmedAt: nil
        )
        
        // Save transaction
        let txRef = db.collection("crypto_transactions").document(transactionId)
        try txRef.setData(from: transaction)
        
        // Deduct from wallet balance
        try await db.collection("crypto_wallets").document(wallet.id).updateData([
            "balance": FieldValue.increment(-amount),
            "updatedAt": Date()
        ])
        
        // Deduct from user's cash balance
        try await db.collection("users").document(userId).updateData([
            "cashBalance": FieldValue.increment(-usdValue)
        ])
        
        // Simulate confirmation (in production, this would be handled by blockchain)
        Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000) // 2 seconds
            try? await confirmWithdrawal(transactionId: transactionId)
        }
        
        successMessage = "Withdrawal of \(String(format: "%.6f", amount)) \(cryptoType.rawValue) initiated"
    }
    
    private func confirmWithdrawal(transactionId: String) async throws {
        let fakeTxHash = "0x" + generateRandomHex(length: 64)
        
        try await db.collection("crypto_transactions").document(transactionId).updateData([
            "status": TransactionStatus.confirmed.rawValue,
            "txHash": fakeTxHash,
            "confirmedAt": Date()
        ])
    }
    
    // MARK: - Address Validation
    
    private func isValidAddress(_ address: String, for cryptoType: CryptoType) -> Bool {
        switch cryptoType {
        case .bitcoin:
            return address.hasPrefix("1") || address.hasPrefix("3") || address.hasPrefix("bc1")
        case .ethereum, .bnb:
            return address.hasPrefix("0x") && address.count == 42
        case .solana:
            return address.count >= 32 && address.count <= 44
        }
    }
    
    // MARK: - Get Wallet Address
    
    func getDepositAddress(for cryptoType: CryptoType) -> DepositAddress? {
        guard let wallet = wallets.first(where: { $0.cryptoType == cryptoType.rawValue }) else {
            return nil
        }
        return DepositAddress(cryptoType: cryptoType, address: wallet.address)
    }
    
    // MARK: - Fetch Prices (Simulated)
    
    func fetchPrices() async {
        // In production, fetch from CoinGecko, Binance, etc.
        // For now, use default prices with slight random variation
        var updatedPrices: [CryptoType: CryptoPrice] = [:]
        
        for (type, basePrice) in CryptoPrice.defaultPrices {
            let variation = Double.random(in: -0.02...0.02)
            let newPrice = basePrice.usdPrice * (1 + variation)
            let change = Double.random(in: -5...5)
            updatedPrices[type] = CryptoPrice(symbol: type.rawValue, usdPrice: newPrice, change24h: change)
        }
        
        prices = updatedPrices
    }
    
    // MARK: - Clear Messages
    
    func clearMessages() {
        errorMessage = nil
        successMessage = nil
    }
}

// MARK: - Wallet Errors

enum WalletError: LocalizedError {
    case notAuthenticated
    case walletNotFound
    case insufficientBalance
    case invalidAddress
    case invalidAmount
    case encryptionFailed
    case networkError
    
    var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            return "Please sign in to access your wallet"
        case .walletNotFound:
            return "Wallet not found. Please create one first."
        case .insufficientBalance:
            return "Insufficient balance for this transaction"
        case .invalidAddress:
            return "Invalid wallet address"
        case .invalidAmount:
            return "Invalid amount"
        case .encryptionFailed:
            return "Failed to secure wallet data"
        case .networkError:
            return "Network error. Please try again."
        }
    }
}
