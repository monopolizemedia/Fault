//
//  CryptoWallet.swift
//  FAULT
//
//  Crypto wallet models for Bitcoin, Ethereum (BNB), and Solana
//

import Foundation
import FirebaseFirestore

// MARK: - Crypto Types

enum CryptoType: String, Codable, CaseIterable, Identifiable {
    case bitcoin = "BTC"
    case ethereum = "ETH"
    case bnb = "BNB"
    case solana = "SOL"
    
    var id: String { rawValue }
    
    var name: String {
        switch self {
        case .bitcoin: return "Bitcoin"
        case .ethereum: return "Ethereum"
        case .bnb: return "BNB"
        case .solana: return "Solana"
        }
    }
    
    var iconName: String {
        switch self {
        case .bitcoin: return "bitcoinsign.circle.fill"
        case .ethereum: return "diamond.fill"
        case .bnb: return "b.circle.fill"
        case .solana: return "s.circle.fill"
        }
    }
    
    var color: String {
        switch self {
        case .bitcoin: return "#F7931A"
        case .ethereum: return "#627EEA"
        case .bnb: return "#F3BA2F"
        case .solana: return "#9945FF"
        }
    }
    
    var networkName: String {
        switch self {
        case .bitcoin: return "Bitcoin Network"
        case .ethereum: return "Ethereum Mainnet"
        case .bnb: return "BNB Smart Chain"
        case .solana: return "Solana Mainnet"
        }
    }
}

// MARK: - Wallet Data Model (Stored in Firebase)

struct CryptoWalletData: Codable, Identifiable {
    var id: String
    var userId: String
    var cryptoType: String
    var address: String
    var encryptedPrivateKey: String
    var balance: Double
    var createdAt: Date
    var updatedAt: Date
    
    var cryptoTypeEnum: CryptoType? {
        CryptoType(rawValue: cryptoType)
    }
}

// MARK: - Transaction Data Model

enum TransactionType: String, Codable {
    case deposit = "deposit"
    case withdrawal = "withdrawal"
    case transfer = "transfer"
}

enum TransactionStatus: String, Codable {
    case pending = "pending"
    case confirmed = "confirmed"
    case failed = "failed"
}

struct CryptoTransaction: Codable, Identifiable {
    var id: String
    var userId: String
    var walletId: String
    var cryptoType: String
    var transactionType: String
    var amount: Double
    var usdValue: Double
    var fromAddress: String?
    var toAddress: String?
    var txHash: String?
    var status: String
    var createdAt: Date
    var confirmedAt: Date?
    
    var cryptoTypeEnum: CryptoType? {
        CryptoType(rawValue: cryptoType)
    }
    
    var transactionTypeEnum: TransactionType? {
        TransactionType(rawValue: transactionType)
    }
    
    var statusEnum: TransactionStatus? {
        TransactionStatus(rawValue: status)
    }
}

// MARK: - Deposit Address (For receiving crypto)

struct DepositAddress: Identifiable {
    let id = UUID()
    let cryptoType: CryptoType
    let address: String
    let qrCodeData: String
    
    init(cryptoType: CryptoType, address: String) {
        self.cryptoType = cryptoType
        self.address = address
        self.qrCodeData = "\(cryptoType.rawValue.lowercased()):\(address)"
    }
}

// MARK: - Withdrawal Request

struct WithdrawalRequest {
    let cryptoType: CryptoType
    let amount: Double
    let toAddress: String
    let usdValue: Double
}

// MARK: - Crypto Price Data

struct CryptoPrice: Codable {
    let symbol: String
    let usdPrice: Double
    let change24h: Double
    
    static let defaultPrices: [CryptoType: CryptoPrice] = [
        .bitcoin: CryptoPrice(symbol: "BTC", usdPrice: 43000.0, change24h: 2.5),
        .ethereum: CryptoPrice(symbol: "ETH", usdPrice: 2300.0, change24h: 1.8),
        .bnb: CryptoPrice(symbol: "BNB", usdPrice: 310.0, change24h: -0.5),
        .solana: CryptoPrice(symbol: "SOL", usdPrice: 98.0, change24h: 5.2)
    ]
}

// MARK: - User Wallet Summary

struct WalletSummary {
    let wallets: [CryptoWalletData]
    let totalUsdValue: Double
    let prices: [CryptoType: CryptoPrice]
    
    func balance(for type: CryptoType) -> Double {
        wallets.first { $0.cryptoType == type.rawValue }?.balance ?? 0
    }
    
    func usdValue(for type: CryptoType) -> Double {
        let balance = balance(for: type)
        let price = prices[type]?.usdPrice ?? 0
        return balance * price
    }
}
