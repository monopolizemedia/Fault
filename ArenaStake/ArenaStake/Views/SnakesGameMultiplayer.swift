//
//  SnakesGameMultiplayer.swift
//  ArenaStake
//
//  Real-time multiplayer Snakes game
//  - NO BOTS - Only real players
//  - Kill other players to collect their entry fee as currency drops
//  - Joystick controls, hold to boost
//  - Players can join/leave anytime
//

import SwiftUI
import SpriteKit
import FirebaseAuth
import FirebaseFirestore

// MARK: - Data Models

struct SnakesPlayer: Codable, Identifiable {
    var id: String
    var username: String
    var x: Double
    var y: Double
    var dx: Double
    var dy: Double
    var score: Double
    var size: Double
    var entryAmount: Double
    var entryType: String
    var color: String
    var isAlive: Bool
    var isBoosting: Bool
    var lastUpdate: Date
    var segmentCount: Int
}

struct CurrencyDrop: Codable, Identifiable {
    var id: String
    var x: Double
    var y: Double
    var value: Double
    var currencyType: String
    var droppedBy: String
    var createdAt: Date
}

// MARK: - Snakes Multiplayer Manager

@MainActor
class SnakesMultiplayerManager: ObservableObject {
    @Published var currentLobbyId: String?
    @Published var players: [SnakesPlayer] = []
    @Published var currencyDrops: [CurrencyDrop] = []
    @Published var isConnected = false
    @Published var errorMessage: String?
    @Published var earnedCurrency: Double = 0
    @Published var earnedCurrencyType: String = "coins"
    
    var currentPlayerId: String?
    var currentPlayerUsername: String = "Player"
    var entryType: String = "coins"
    var entryAmount: Double = 0
    
    private let db = Firestore.firestore()
    private var playersListener: ListenerRegistration?
    private var dropsListener: ListenerRegistration?
    private var updateTimer: Timer?
    
    var localX: Double = 0
    var localY: Double = 0
    var localDx: Double = 0
    var localDy: Double = 0
    var localScore: Double = 200
    var localSize: Double = 15
    var localIsBoosting = false
    var localSegmentCount: Int = 10
    
    let mapSize: Double = 3000
    private let updateInterval: TimeInterval = 0.1
    
    func joinLobby(entryType: String, entryAmount: Double, username: String, oduserId: String) async throws {
        self.entryType = entryType
        self.entryAmount = entryAmount
        self.currentPlayerId = oduserId
        self.currentPlayerUsername = username
        self.earnedCurrency = 0
        self.earnedCurrencyType = entryType
        
        // Only 2 lobbies: one for coins, one for cash - all players join same lobby
        let lobbyId = "snakes_\(entryType)"
        self.currentLobbyId = lobbyId
        
        let lobbyRef = db.collection("snakes_lobbies").document(lobbyId)
        
        do {
            let lobbyDoc = try await lobbyRef.getDocument()
            if !lobbyDoc.exists {
                try await lobbyRef.setData([
                    "id": lobbyId,
                    "entryType": entryType,
                    "entryAmount": entryAmount,
                    "playerCount": 1,
                    "createdAt": FieldValue.serverTimestamp(),
                    "isActive": true
                ])
            } else {
                try await lobbyRef.updateData([
                    "playerCount": FieldValue.increment(Int64(1))
                ])
            }
        } catch {
            print("Error with lobby: \(error)")
        }
        
        let spawnX = Double.random(in: -mapSize * 0.5...mapSize * 0.5)
        let spawnY = Double.random(in: -mapSize * 0.5...mapSize * 0.5)
        localX = spawnX
        localY = spawnY
        localScore = 200 + entryAmount * 10
        
        let playerData: [String: Any] = [
            "id": oduserId,
            "username": username,
            "x": spawnX,
            "y": spawnY,
            "dx": Double.random(in: -1...1),
            "dy": Double.random(in: -1...1),
            "score": localScore,
            "size": 15.0,
            "entryAmount": entryAmount,
            "entryType": entryType,
            "color": randomSnakeColor(),
            "isAlive": true,
            "isBoosting": false,
            "lastUpdate": FieldValue.serverTimestamp(),
            "segmentCount": 10
        ]
        
        let playerRef = db.collection("snakes_lobbies").document(lobbyId)
            .collection("players").document(oduserId)
        
        try await playerRef.setData(playerData)
        
        startListeningToPlayers(lobbyId: lobbyId)
        startListeningToDrops(lobbyId: lobbyId)
        startPositionUpdates(lobbyId: lobbyId)
        
        isConnected = true
    }
    
    func leaveLobby() async {
        guard let lobbyId = currentLobbyId, let odplayerId = currentPlayerId else { return }
        
        stopListening()
        
        let playerRef = db.collection("snakes_lobbies").document(lobbyId)
            .collection("players").document(odplayerId)
        let lobbyRef = db.collection("snakes_lobbies").document(lobbyId)
        
        do {
            // Check if player document exists before deleting
            let playerDoc = try await playerRef.getDocument()
            if playerDoc.exists {
                try await playerRef.delete()
                
                // Only decrement if we successfully deleted the player
                let lobbyDoc = try await lobbyRef.getDocument()
                if lobbyDoc.exists {
                    try await lobbyRef.updateData([
                        "playerCount": FieldValue.increment(Int64(-1))
                    ])
                }
            }
        } catch {
            print("Error leaving lobby: \(error)")
        }
        
        currentLobbyId = nil
        currentPlayerId = nil
        isConnected = false
        players = []
        currencyDrops = []
    }
    
    private func startListeningToPlayers(lobbyId: String) {
        playersListener = db.collection("snakes_lobbies").document(lobbyId)
            .collection("players")
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }
                
                if let error = error {
                    Task { @MainActor in
                        self.errorMessage = "Failed to sync players: \(error.localizedDescription)"
                    }
                    return
                }
                
                guard let documents = snapshot?.documents else { return }
                
                Task { @MainActor in
                    self.players = documents.compactMap { doc -> SnakesPlayer? in
                        let data = doc.data()
                        guard let odid = data["id"] as? String else { return nil }
                        
                        return SnakesPlayer(
                            id: odid,
                            username: data["username"] as? String ?? "Player",
                            x: data["x"] as? Double ?? 0,
                            y: data["y"] as? Double ?? 0,
                            dx: data["dx"] as? Double ?? 0,
                            dy: data["dy"] as? Double ?? 0,
                            score: data["score"] as? Double ?? 200,
                            size: data["size"] as? Double ?? 15,
                            entryAmount: data["entryAmount"] as? Double ?? 0,
                            entryType: data["entryType"] as? String ?? "coins",
                            color: data["color"] as? String ?? "#00AAFF",
                            isAlive: data["isAlive"] as? Bool ?? true,
                            isBoosting: data["isBoosting"] as? Bool ?? false,
                            lastUpdate: (data["lastUpdate"] as? Timestamp)?.dateValue() ?? Date(),
                            segmentCount: data["segmentCount"] as? Int ?? 10
                        )
                    }
                }
            }
    }
    
    private func startListeningToDrops(lobbyId: String) {
        dropsListener = db.collection("snakes_lobbies").document(lobbyId)
            .collection("currency_drops")
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }
                
                if let error = error {
                    print("Error listening to drops: \(error)")
                    return
                }
                
                guard let documents = snapshot?.documents else { return }
                
                Task { @MainActor in
                    self.currencyDrops = documents.compactMap { doc -> CurrencyDrop? in
                        let data = doc.data()
                        
                        return CurrencyDrop(
                            id: doc.documentID,
                            x: data["x"] as? Double ?? 0,
                            y: data["y"] as? Double ?? 0,
                            value: data["value"] as? Double ?? 0,
                            currencyType: data["currencyType"] as? String ?? "coins",
                            droppedBy: data["droppedBy"] as? String ?? "",
                            createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
                        )
                    }
                }
            }
    }
    
    private func startPositionUpdates(lobbyId: String) {
        updateTimer = Timer.scheduledTimer(withTimeInterval: updateInterval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                await self?.sendPositionUpdate()
            }
        }
    }
    
    private func sendPositionUpdate() async {
        guard let lobbyId = currentLobbyId, let odplayerId = currentPlayerId else { return }
        
        let updates: [String: Any] = [
            "x": localX,
            "y": localY,
            "dx": localDx,
            "dy": localDy,
            "score": localScore,
            "size": localSize,
            "isBoosting": localIsBoosting,
            "lastUpdate": FieldValue.serverTimestamp(),
            "segmentCount": localSegmentCount
        ]
        
        do {
            try await db.collection("snakes_lobbies").document(lobbyId)
                .collection("players").document(odplayerId).updateData(updates)
        } catch {
            // Ignore
        }
    }
    
    func stopListening() {
        playersListener?.remove()
        dropsListener?.remove()
        updateTimer?.invalidate()
        playersListener = nil
        dropsListener = nil
        updateTimer = nil
    }
    
    func playerDied() async {
        guard let lobbyId = currentLobbyId, let odplayerId = currentPlayerId else { return }
        
        do {
            try await db.collection("snakes_lobbies").document(lobbyId)
                .collection("players").document(odplayerId).updateData([
                    "isAlive": false
                ])
        } catch {
            print("Error marking player dead: \(error)")
        }
        
        let dropCount = max(1, Int(entryAmount / 2))
        let valuePerDrop = entryAmount / Double(dropCount)
        
        for i in 0..<dropCount {
            let dropId = "\(odplayerId)_drop_\(i)_\(Date().timeIntervalSince1970)"
            let offsetX = Double.random(in: -50...50)
            let offsetY = Double.random(in: -50...50)
            
            let dropData: [String: Any] = [
                "x": localX + offsetX,
                "y": localY + offsetY,
                "value": valuePerDrop,
                "currencyType": entryType,
                "droppedBy": currentPlayerUsername,
                "createdAt": FieldValue.serverTimestamp()
            ]
            
            do {
                try await db.collection("snakes_lobbies").document(lobbyId)
                    .collection("currency_drops").document(dropId).setData(dropData)
            } catch {
                print("Error creating drop: \(error)")
            }
        }
    }
    
    func collectDrop(dropId: String, value: Double, currencyType: String) async {
        guard let lobbyId = currentLobbyId else { return }
        
        earnedCurrency += value
        earnedCurrencyType = currencyType
        
        do {
            try await db.collection("snakes_lobbies").document(lobbyId)
                .collection("currency_drops").document(dropId).delete()
        } catch {
            print("Error collecting drop: \(error)")
        }
    }
    
    func awardEarnedCurrency(oduserId: String) async {
        guard earnedCurrency > 0 else { return }
        
        do {
            if earnedCurrencyType == "cash" {
                try await db.collection("users").document(oduserId).updateData([
                    "cashBalance": FieldValue.increment(earnedCurrency)
                ])
            } else {
                try await db.collection("users").document(oduserId).updateData([
                    "coinBalance": FieldValue.increment(Int64(earnedCurrency))
                ])
            }
        } catch {
            print("Error awarding currency: \(error)")
        }
    }
    
    func respawn() async {
        guard let lobbyId = currentLobbyId, let odplayerId = currentPlayerId else { return }
        
        let spawnX = Double.random(in: -mapSize * 0.5...mapSize * 0.5)
        let spawnY = Double.random(in: -mapSize * 0.5...mapSize * 0.5)
        localX = spawnX
        localY = spawnY
        localScore = 200 + entryAmount * 10
        localSize = 15
        localSegmentCount = 10
        
        do {
            try await db.collection("snakes_lobbies").document(lobbyId)
                .collection("players").document(odplayerId).updateData([
                    "x": spawnX,
                    "y": spawnY,
                    "score": localScore,
                    "size": 15.0,
                    "isAlive": true,
                    "segmentCount": 10,
                    "lastUpdate": FieldValue.serverTimestamp()
                ])
        } catch {
            print("Error respawning: \(error)")
        }
    }
    
    private func randomSnakeColor() -> String {
        let colors = ["#00AAFF", "#FF4444", "#44FF44", "#FFAA00", "#AA44FF", "#FF44AA", "#44FFFF", "#FFFF44"]
        return colors.randomElement() ?? "#00AAFF"
    }
}

// MARK: - Multiplayer Snakes Scene

class SnakesMultiplayerScene: SKScene {
    
    weak var multiplayerManager: SnakesMultiplayerManager?
    
    var mapSize: CGFloat = 3000
    
    var playerSegments: [SKShapeNode] = []
    var playerSize: CGFloat = 15
    var playerScore: CGFloat = 200
    var isPlayerAlive = true
    var playerColor: UIColor = UIColor(red: 0.3, green: 0.8, blue: 1.0, alpha: 1.0)
    
    var otherPlayerNodes: [String: [SKShapeNode]] = [:]
    var playerNameLabels: [String: SKLabelNode] = [:]
    
    var currencyDropNodes: [String: SKShapeNode] = [:]
    
    var cameraNode: SKCameraNode!
    
    var joystickBase: SKShapeNode!
    var joystickKnob: SKShapeNode!
    var joystickActive = false
    var dx: CGFloat = 0
    var dy: CGFloat = 1
    var isBoosting = false
    var moveSpeed: CGFloat = 1.0  // Renamed from 'speed' to avoid conflict with SKScene.speed
    
    var scoreLabel: SKLabelNode!
    var earningsLabel: SKLabelNode!
    var playerCountLabel: SKLabelNode!
    var boostIndicator: SKShapeNode!
    
    // Minimap
    var minimapContainer: SKShapeNode!
    var minimapPlayerDot: SKShapeNode!
    var minimapOtherDots: [String: SKShapeNode] = [:]
    let minimapSize: CGFloat = 120
    
    var lastUpdateTime: TimeInterval = 0
    var gameOverCallback: (() -> Void)?
    
    override func didMove(to view: SKView) {
        backgroundColor = SKColor(red: 0.02, green: 0.05, blue: 0.08, alpha: 1.0)
        
        mapSize = CGFloat(multiplayerManager?.mapSize ?? 3000)
        
        setupCamera()
        setupBackground()
        setupBoundary()
        setupPlayerSnake()
        setupUI()
        setupJoystick()
        setupMinimap()
    }
    
    func setupCamera() {
        cameraNode = SKCameraNode()
        cameraNode.position = CGPoint(x: 0, y: 0)
        addChild(cameraNode)
        camera = cameraNode
    }
    
    func setupBackground() {
        // Deep space background with gradient effect
        backgroundColor = SKColor(red: 0.02, green: 0.03, blue: 0.08, alpha: 1.0)
        
        // Add radial gradient background layers
        let gradientColors = [
            SKColor(red: 0.05, green: 0.08, blue: 0.15, alpha: 0.8),
            SKColor(red: 0.03, green: 0.05, blue: 0.12, alpha: 0.6),
            SKColor(red: 0.02, green: 0.03, blue: 0.08, alpha: 0.4)
        ]
        
        for (index, color) in gradientColors.enumerated() {
            let radius = mapSize * CGFloat(1.5 - Double(index) * 0.3)
            let gradient = SKShapeNode(circleOfRadius: radius)
            gradient.fillColor = color
            gradient.strokeColor = .clear
            gradient.position = .zero
            gradient.zPosition = -200 + CGFloat(index)
            addChild(gradient)
        }
        
        // Hexagonal grid pattern
        let hexSize: CGFloat = 80
        let hexHeight = hexSize * sqrt(3)
        let gridColor = SKColor(red: 0.1, green: 0.15, blue: 0.25, alpha: 0.3)
        let accentColor = SKColor(red: 0.2, green: 0.4, blue: 0.6, alpha: 0.15)
        
        var row = 0
        for y in stride(from: -mapSize, to: mapSize, by: hexHeight * 0.75) {
            let xOffset: CGFloat = (row % 2 == 0) ? 0 : hexSize * 0.75
            for x in stride(from: -mapSize + xOffset, to: mapSize, by: hexSize * 1.5) {
                let hex = createHexagon(size: hexSize * 0.48)
                hex.position = CGPoint(x: x, y: y)
                hex.strokeColor = (row + Int(x / hexSize)) % 5 == 0 ? accentColor : gridColor
                hex.fillColor = .clear
                hex.lineWidth = 1
                hex.zPosition = -100
                addChild(hex)
            }
            row += 1
        }
        
        // Add ambient floating particles
        for _ in 0..<60 {
            let particle = SKShapeNode(circleOfRadius: CGFloat.random(in: 1...3))
            particle.fillColor = SKColor(red: 0.3, green: 0.5, blue: 0.8, alpha: CGFloat.random(in: 0.1...0.3))
            particle.strokeColor = .clear
            particle.position = CGPoint(
                x: CGFloat.random(in: -mapSize...mapSize),
                y: CGFloat.random(in: -mapSize...mapSize)
            )
            particle.zPosition = -90
            addChild(particle)
            
            // Gentle floating animation
            let moveX = CGFloat.random(in: -100...100)
            let moveY = CGFloat.random(in: -100...100)
            let duration = Double.random(in: 8...15)
            let move = SKAction.moveBy(x: moveX, y: moveY, duration: duration)
            let moveBack = move.reversed()
            particle.run(SKAction.repeatForever(SKAction.sequence([move, moveBack])))
            
            // Pulse animation
            let fade = SKAction.sequence([
                SKAction.fadeAlpha(to: CGFloat.random(in: 0.05...0.15), duration: Double.random(in: 2...4)),
                SKAction.fadeAlpha(to: CGFloat.random(in: 0.2...0.4), duration: Double.random(in: 2...4))
            ])
            particle.run(SKAction.repeatForever(fade))
        }
        
        // Add nebula clouds
        for _ in 0..<8 {
            let cloudSize = CGFloat.random(in: 300...600)
            let cloud = SKShapeNode(circleOfRadius: cloudSize)
            let hue = CGFloat.random(in: 0.5...0.7)
            cloud.fillColor = SKColor(hue: hue, saturation: 0.6, brightness: 0.3, alpha: 0.08)
            cloud.strokeColor = .clear
            cloud.position = CGPoint(
                x: CGFloat.random(in: -mapSize * 0.8...mapSize * 0.8),
                y: CGFloat.random(in: -mapSize * 0.8...mapSize * 0.8)
            )
            cloud.zPosition = -150
            cloud.blendMode = .add
            addChild(cloud)
        }
    }
    
    func createHexagon(size: CGFloat) -> SKShapeNode {
        let path = CGMutablePath()
        for i in 0..<6 {
            let angle = CGFloat(i) * .pi / 3 - .pi / 6
            let point = CGPoint(x: cos(angle) * size, y: sin(angle) * size)
            if i == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()
        let hex = SKShapeNode(path: path)
        return hex
    }
    
    func setupBoundary() {
        // Outer glow layer
        let outerGlow = SKShapeNode(rectOf: CGSize(width: mapSize * 2 + 40, height: mapSize * 2 + 40), cornerRadius: 20)
        outerGlow.strokeColor = SKColor(red: 1.0, green: 0.2, blue: 0.3, alpha: 0.2)
        outerGlow.lineWidth = 30
        outerGlow.fillColor = .clear
        outerGlow.zPosition = -52
        outerGlow.glowWidth = 15
        addChild(outerGlow)
        
        // Main boundary - electric fence style
        let boundary = SKShapeNode(rectOf: CGSize(width: mapSize * 2, height: mapSize * 2), cornerRadius: 10)
        boundary.strokeColor = SKColor(red: 1.0, green: 0.3, blue: 0.2, alpha: 0.9)
        boundary.lineWidth = 6
        boundary.fillColor = .clear
        boundary.zPosition = -50
        boundary.glowWidth = 8
        addChild(boundary)
        
        // Inner warning line
        let innerWarning = SKShapeNode(rectOf: CGSize(width: mapSize * 2 - 60, height: mapSize * 2 - 60), cornerRadius: 8)
        innerWarning.strokeColor = SKColor(red: 1.0, green: 0.5, blue: 0.2, alpha: 0.3)
        innerWarning.lineWidth = 2
        innerWarning.fillColor = .clear
        innerWarning.zPosition = -51
        addChild(innerWarning)
        
        // Animated pulse effect on boundary
        let pulseOut = SKAction.customAction(withDuration: 2.0) { node, time in
            let progress = time / 2.0
            let alpha = 0.5 + 0.4 * sin(progress * .pi * 2)
            (node as? SKShapeNode)?.strokeColor = SKColor(red: 1.0, green: 0.3, blue: 0.2, alpha: alpha)
        }
        boundary.run(SKAction.repeatForever(pulseOut))
        
        // Corner warning markers
        let corners = [
            CGPoint(x: -mapSize + 50, y: -mapSize + 50),
            CGPoint(x: mapSize - 50, y: -mapSize + 50),
            CGPoint(x: -mapSize + 50, y: mapSize - 50),
            CGPoint(x: mapSize - 50, y: mapSize - 50)
        ]
        
        for corner in corners {
            let marker = SKShapeNode(circleOfRadius: 15)
            marker.fillColor = SKColor(red: 1.0, green: 0.3, blue: 0.2, alpha: 0.6)
            marker.strokeColor = SKColor(red: 1.0, green: 0.5, blue: 0.3, alpha: 0.8)
            marker.lineWidth = 2
            marker.position = corner
            marker.zPosition = -49
            marker.glowWidth = 5
            addChild(marker)
            
            let pulse = SKAction.sequence([
                SKAction.scale(to: 1.3, duration: 0.8),
                SKAction.scale(to: 1.0, duration: 0.8)
            ])
            marker.run(SKAction.repeatForever(pulse))
        }
    }
    
    func setupPlayerSnake() {
        guard let manager = multiplayerManager else { return }
        
        let startX = CGFloat(manager.localX)
        let startY = CGFloat(manager.localY)
        playerScore = CGFloat(manager.localScore)
        
        let initialLength = max(10, Int(playerScore / 30))
        
        for i in 0..<initialLength {
            let segment = createSegment(isHead: i == 0, color: playerColor, segmentSize: playerSize, segmentIndex: i)
            segment.position = CGPoint(x: startX - CGFloat(i) * playerSize * 0.6, y: startY)
            segment.zPosition = i == 0 ? 100 : CGFloat(99 - i)
            playerSegments.append(segment)
            addChild(segment)
        }
        
        cameraNode.position = CGPoint(x: startX, y: startY)
    }
    
    func createSegment(isHead: Bool, color: UIColor, segmentSize: CGFloat, segmentIndex: Int = 0) -> SKShapeNode {
        // Create a more snake-like segment with gradient effect
        let segment = SKShapeNode(circleOfRadius: segmentSize)
        
        // Calculate color variation for scale effect
        let darkenAmount = CGFloat(segmentIndex % 3) * 0.08
        let segmentColor = darkerColor(color, by: darkenAmount)
        
        segment.fillColor = segmentColor
        segment.strokeColor = darkerColor(color, by: 0.3)
        segment.lineWidth = 2
        segment.glowWidth = isHead ? 3 : 1
        
        // Add scale pattern overlay
        if !isHead && segmentIndex % 2 == 0 {
            let scalePattern = SKShapeNode(circleOfRadius: segmentSize * 0.6)
            scalePattern.fillColor = lighterColor(color, by: 0.15)
            scalePattern.strokeColor = .clear
            scalePattern.position = CGPoint(x: 0, y: segmentSize * 0.1)
            scalePattern.zPosition = 0.5
            segment.addChild(scalePattern)
        }
        
        if isHead {
            // Larger, more detailed head
            segment.fillColor = lighterColor(color, by: 0.1)
            segment.glowWidth = 5
            
            let eyeOffset = segmentSize * 0.35
            let eyeY = segmentSize * 0.25
            
            // Left eye with detailed styling
            let leftEyeOuter = SKShapeNode(circleOfRadius: segmentSize * 0.32)
            leftEyeOuter.fillColor = UIColor.white
            leftEyeOuter.strokeColor = darkerColor(color, by: 0.4)
            leftEyeOuter.lineWidth = 2
            leftEyeOuter.position = CGPoint(x: -eyeOffset, y: eyeY)
            leftEyeOuter.zPosition = 1
            
            let leftIris = SKShapeNode(circleOfRadius: segmentSize * 0.2)
            leftIris.fillColor = SKColor(red: 0.2, green: 0.8, blue: 0.4, alpha: 1.0)
            leftIris.strokeColor = .clear
            leftIris.position = CGPoint(x: 3, y: 0)
            leftIris.zPosition = 0.5
            leftEyeOuter.addChild(leftIris)
            
            let leftPupil = SKShapeNode(circleOfRadius: segmentSize * 0.1)
            leftPupil.fillColor = UIColor.black
            leftPupil.strokeColor = .clear
            leftPupil.position = CGPoint(x: 4, y: 0)
            leftPupil.zPosition = 1
            leftEyeOuter.addChild(leftPupil)
            
            let leftHighlight = SKShapeNode(circleOfRadius: segmentSize * 0.06)
            leftHighlight.fillColor = UIColor.white.withAlphaComponent(0.8)
            leftHighlight.strokeColor = .clear
            leftHighlight.position = CGPoint(x: 1, y: 3)
            leftHighlight.zPosition = 2
            leftEyeOuter.addChild(leftHighlight)
            
            segment.addChild(leftEyeOuter)
            
            // Right eye
            let rightEyeOuter = SKShapeNode(circleOfRadius: segmentSize * 0.32)
            rightEyeOuter.fillColor = UIColor.white
            rightEyeOuter.strokeColor = darkerColor(color, by: 0.4)
            rightEyeOuter.lineWidth = 2
            rightEyeOuter.position = CGPoint(x: eyeOffset, y: eyeY)
            rightEyeOuter.zPosition = 1
            
            let rightIris = SKShapeNode(circleOfRadius: segmentSize * 0.2)
            rightIris.fillColor = SKColor(red: 0.2, green: 0.8, blue: 0.4, alpha: 1.0)
            rightIris.strokeColor = .clear
            rightIris.position = CGPoint(x: 3, y: 0)
            rightIris.zPosition = 0.5
            rightEyeOuter.addChild(rightIris)
            
            let rightPupil = SKShapeNode(circleOfRadius: segmentSize * 0.1)
            rightPupil.fillColor = UIColor.black
            rightPupil.strokeColor = .clear
            rightPupil.position = CGPoint(x: 4, y: 0)
            rightPupil.zPosition = 1
            rightEyeOuter.addChild(rightPupil)
            
            let rightHighlight = SKShapeNode(circleOfRadius: segmentSize * 0.06)
            rightHighlight.fillColor = UIColor.white.withAlphaComponent(0.8)
            rightHighlight.strokeColor = .clear
            rightHighlight.position = CGPoint(x: 1, y: 3)
            rightHighlight.zPosition = 2
            rightEyeOuter.addChild(rightHighlight)
            
            segment.addChild(rightEyeOuter)
            
            // Forked tongue
            let tongue = SKShapeNode()
            let tonguePath = CGMutablePath()
            tonguePath.move(to: CGPoint(x: 0, y: segmentSize * 0.7))
            tonguePath.addLine(to: CGPoint(x: 0, y: segmentSize * 1.3))
            tonguePath.addLine(to: CGPoint(x: -4, y: segmentSize * 1.5))
            tonguePath.move(to: CGPoint(x: 0, y: segmentSize * 1.3))
            tonguePath.addLine(to: CGPoint(x: 4, y: segmentSize * 1.5))
            tongue.path = tonguePath
            tongue.strokeColor = SKColor(red: 1.0, green: 0.3, blue: 0.4, alpha: 0.9)
            tongue.lineWidth = 2
            tongue.lineCap = .round
            tongue.zPosition = 2
            segment.addChild(tongue)
            
            // Animate tongue flicking
            let flickOut = SKAction.scaleY(to: 1.2, duration: 0.15)
            let flickIn = SKAction.scaleY(to: 0.5, duration: 0.1)
            let wait = SKAction.wait(forDuration: Double.random(in: 1.5...3.0))
            tongue.run(SKAction.repeatForever(SKAction.sequence([wait, flickOut, flickIn, flickOut, flickIn])))
        }
        
        return segment
    }
    
    func darkerColor(_ color: UIColor, by amount: CGFloat) -> UIColor {
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        return UIColor(hue: h, saturation: s, brightness: max(0, b - amount), alpha: a)
    }
    
    func lighterColor(_ color: UIColor, by amount: CGFloat) -> UIColor {
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        return UIColor(hue: h, saturation: max(0, s - amount * 0.5), brightness: min(1, b + amount), alpha: a)
    }
    
    func setupUI() {
        // Top bar offset to avoid EXIT button
        let topOffset: CGFloat = 70
        
        // SCORE - center top with glassmorphism style
        let scoreBg = SKShapeNode(rectOf: CGSize(width: 130, height: 55), cornerRadius: 16)
        scoreBg.fillColor = SKColor(white: 0.1, alpha: 0.85)
        scoreBg.strokeColor = SKColor(red: 0.3, green: 0.6, blue: 1.0, alpha: 0.5)
        scoreBg.lineWidth = 1.5
        scoreBg.glowWidth = 2
        scoreBg.position = CGPoint(x: 0, y: size.height / 2 - topOffset - 28)
        scoreBg.zPosition = 1000
        cameraNode.addChild(scoreBg)
        
        // Score icon
        let scoreIcon = SKLabelNode(text: "⭐")
        scoreIcon.fontSize = 14
        scoreIcon.position = CGPoint(x: -45, y: size.height / 2 - topOffset - 32)
        scoreIcon.zPosition = 1001
        cameraNode.addChild(scoreIcon)
        
        scoreLabel = SKLabelNode(text: "200")
        scoreLabel.fontName = "AvenirNext-Bold"
        scoreLabel.fontSize = 24
        scoreLabel.fontColor = UIColor.white
        scoreLabel.position = CGPoint(x: 8, y: size.height / 2 - topOffset - 38)
        scoreLabel.zPosition = 1001
        cameraNode.addChild(scoreLabel)
        
        // EARNED - left side with gold/green gradient effect
        let earningsBg = SKShapeNode(rectOf: CGSize(width: 105, height: 55), cornerRadius: 16)
        earningsBg.fillColor = SKColor(red: 0.05, green: 0.15, blue: 0.05, alpha: 0.9)
        earningsBg.strokeColor = SKColor(red: 0.3, green: 0.9, blue: 0.4, alpha: 0.6)
        earningsBg.lineWidth = 1.5
        earningsBg.glowWidth = 3
        earningsBg.position = CGPoint(x: -size.width / 2 + 68, y: size.height / 2 - topOffset - 28)
        earningsBg.zPosition = 1000
        cameraNode.addChild(earningsBg)
        
        let earningsIcon = SKLabelNode(text: "💰")
        earningsIcon.fontSize = 16
        earningsIcon.position = CGPoint(x: -size.width / 2 + 35, y: size.height / 2 - topOffset - 32)
        earningsIcon.zPosition = 1001
        cameraNode.addChild(earningsIcon)
        
        earningsLabel = SKLabelNode(text: "0")
        earningsLabel.fontName = "AvenirNext-Bold"
        earningsLabel.fontSize = 20
        earningsLabel.fontColor = SKColor(red: 0.4, green: 1.0, blue: 0.5, alpha: 1.0)
        earningsLabel.position = CGPoint(x: -size.width / 2 + 78, y: size.height / 2 - topOffset - 38)
        earningsLabel.zPosition = 1001
        cameraNode.addChild(earningsLabel)
        
        // PLAYERS - pill badge style
        let playersBg = SKShapeNode(rectOf: CGSize(width: 80, height: 28), cornerRadius: 14)
        playersBg.fillColor = SKColor(white: 0.15, alpha: 0.85)
        playersBg.strokeColor = SKColor(white: 0.4, alpha: 0.5)
        playersBg.lineWidth = 1
        playersBg.position = CGPoint(x: size.width / 2 - 55, y: size.height / 2 - topOffset - 28)
        playersBg.zPosition = 1000
        cameraNode.addChild(playersBg)
        
        let playersIcon = SKLabelNode(text: "👥")
        playersIcon.fontSize = 12
        playersIcon.position = CGPoint(x: size.width / 2 - 78, y: size.height / 2 - topOffset - 32)
        playersIcon.zPosition = 1001
        cameraNode.addChild(playersIcon)
        
        playerCountLabel = SKLabelNode(text: "1")
        playerCountLabel.fontName = "AvenirNext-Bold"
        playerCountLabel.fontSize = 16
        playerCountLabel.fontColor = UIColor.white
        playerCountLabel.position = CGPoint(x: size.width / 2 - 45, y: size.height / 2 - topOffset - 35)
        playerCountLabel.zPosition = 1001
        cameraNode.addChild(playerCountLabel)
        
        // BOOST indicator - sleeker bar
        let boostBg = SKShapeNode(rectOf: CGSize(width: 84, height: 10), cornerRadius: 5)
        boostBg.fillColor = SKColor(white: 0.1, alpha: 0.6)
        boostBg.strokeColor = SKColor(white: 0.3, alpha: 0.4)
        boostBg.lineWidth = 1
        boostBg.position = CGPoint(x: 0, y: size.height / 2 - topOffset - 65)
        boostBg.zPosition = 999
        cameraNode.addChild(boostBg)
        
        boostIndicator = SKShapeNode(rectOf: CGSize(width: 78, height: 6), cornerRadius: 3)
        boostIndicator.fillColor = SKColor(red: 0.2, green: 0.8, blue: 1.0, alpha: 1.0)
        boostIndicator.strokeColor = .clear
        boostIndicator.glowWidth = 3
        boostIndicator.position = CGPoint(x: 0, y: size.height / 2 - topOffset - 65)
        boostIndicator.zPosition = 1000
        cameraNode.addChild(boostIndicator)
    }
    
    func setupJoystick() {
        // Outer glow ring
        let outerGlow = SKShapeNode(circleOfRadius: 58)
        outerGlow.fillColor = .clear
        outerGlow.strokeColor = SKColor(red: 0.3, green: 0.6, blue: 1.0, alpha: 0.2)
        outerGlow.lineWidth = 4
        outerGlow.glowWidth = 8
        outerGlow.position = CGPoint(x: -size.width / 2 + 95, y: -size.height / 2 + 75)
        outerGlow.zPosition = 999
        cameraNode.addChild(outerGlow)
        
        // Base with gradient-like effect
        joystickBase = SKShapeNode(circleOfRadius: 52)
        joystickBase.fillColor = SKColor(white: 0.08, alpha: 0.85)
        joystickBase.strokeColor = SKColor(red: 0.4, green: 0.6, blue: 0.9, alpha: 0.6)
        joystickBase.lineWidth = 2
        joystickBase.position = CGPoint(x: -size.width / 2 + 95, y: -size.height / 2 + 75)
        joystickBase.zPosition = 1000
        cameraNode.addChild(joystickBase)
        
        // Inner ring decoration
        let innerRing = SKShapeNode(circleOfRadius: 38)
        innerRing.fillColor = .clear
        innerRing.strokeColor = SKColor(white: 0.25, alpha: 0.4)
        innerRing.lineWidth = 1
        innerRing.position = .zero
        innerRing.zPosition = 0.5
        joystickBase.addChild(innerRing)
        
        // Direction indicators
        let directions = [CGPoint(x: 0, y: 35), CGPoint(x: 0, y: -35), CGPoint(x: 35, y: 0), CGPoint(x: -35, y: 0)]
        for dir in directions {
            let indicator = SKShapeNode(circleOfRadius: 3)
            indicator.fillColor = SKColor(white: 0.4, alpha: 0.5)
            indicator.strokeColor = .clear
            indicator.position = dir
            indicator.zPosition = 0.5
            joystickBase.addChild(indicator)
        }
        
        // Knob with glow effect
        joystickKnob = SKShapeNode(circleOfRadius: 24)
        joystickKnob.fillColor = SKColor(red: 0.3, green: 0.6, blue: 1.0, alpha: 0.9)
        joystickKnob.strokeColor = UIColor.white.withAlphaComponent(0.8)
        joystickKnob.lineWidth = 2
        joystickKnob.glowWidth = 5
        joystickKnob.position = CGPoint.zero
        joystickKnob.zPosition = 1001
        joystickBase.addChild(joystickKnob)
        
        // Knob inner highlight
        let knobHighlight = SKShapeNode(circleOfRadius: 10)
        knobHighlight.fillColor = SKColor(white: 1.0, alpha: 0.3)
        knobHighlight.strokeColor = .clear
        knobHighlight.position = CGPoint(x: -5, y: 5)
        knobHighlight.zPosition = 1
        joystickKnob.addChild(knobHighlight)
    }
    
    func setupMinimap() {
        // Minimap with futuristic frame
        let minimapFrame = SKShapeNode(rectOf: CGSize(width: minimapSize + 8, height: minimapSize + 8), cornerRadius: 12)
        minimapFrame.fillColor = .clear
        minimapFrame.strokeColor = SKColor(red: 0.3, green: 0.5, blue: 0.8, alpha: 0.4)
        minimapFrame.lineWidth = 2
        minimapFrame.glowWidth = 4
        minimapFrame.position = CGPoint(x: size.width / 2 - minimapSize / 2 - 15, y: -size.height / 2 + minimapSize / 2 + 15)
        minimapFrame.zPosition = 999
        cameraNode.addChild(minimapFrame)
        
        minimapContainer = SKShapeNode(rectOf: CGSize(width: minimapSize, height: minimapSize), cornerRadius: 10)
        minimapContainer.fillColor = SKColor(red: 0.02, green: 0.05, blue: 0.1, alpha: 0.9)
        minimapContainer.strokeColor = SKColor(red: 0.2, green: 0.4, blue: 0.6, alpha: 0.6)
        minimapContainer.lineWidth = 1.5
        minimapContainer.position = CGPoint(x: size.width / 2 - minimapSize / 2 - 15, y: -size.height / 2 + minimapSize / 2 + 15)
        minimapContainer.zPosition = 1000
        cameraNode.addChild(minimapContainer)
        
        // Hexagonal grid overlay on minimap
        for i in stride(from: -minimapSize/2 + 10, to: minimapSize/2, by: 20) {
            for j in stride(from: -minimapSize/2 + 10, to: minimapSize/2, by: 20) {
                let dot = SKShapeNode(circleOfRadius: 0.5)
                dot.fillColor = SKColor(white: 0.3, alpha: 0.3)
                dot.strokeColor = .clear
                dot.position = CGPoint(x: i, y: j)
                dot.zPosition = 0.5
                minimapContainer.addChild(dot)
            }
        }
        
        // Danger zone boundary with glow
        let boundaryRect = SKShapeNode(rectOf: CGSize(width: minimapSize - 12, height: minimapSize - 12), cornerRadius: 4)
        boundaryRect.fillColor = .clear
        boundaryRect.strokeColor = SKColor(red: 1.0, green: 0.3, blue: 0.3, alpha: 0.7)
        boundaryRect.lineWidth = 1.5
        boundaryRect.glowWidth = 2
        boundaryRect.position = .zero
        boundaryRect.zPosition = 1
        minimapContainer.addChild(boundaryRect)
        
        // Player dot with pulsing glow
        minimapPlayerDot = SKShapeNode(circleOfRadius: 5)
        minimapPlayerDot.fillColor = SKColor(red: 0.2, green: 0.9, blue: 1.0, alpha: 1.0)
        minimapPlayerDot.strokeColor = UIColor.white
        minimapPlayerDot.lineWidth = 1.5
        minimapPlayerDot.glowWidth = 4
        minimapPlayerDot.zPosition = 10
        minimapContainer.addChild(minimapPlayerDot)
        
        // Pulse animation for player dot
        let pulse = SKAction.sequence([
            SKAction.scale(to: 1.3, duration: 0.5),
            SKAction.scale(to: 1.0, duration: 0.5)
        ])
        minimapPlayerDot.run(SKAction.repeatForever(pulse))
        
        // Label with icon
        let mapLabel = SKLabelNode(text: "📍 RADAR")
        mapLabel.fontName = "AvenirNext-Bold"
        mapLabel.fontSize = 9
        mapLabel.fontColor = UIColor.gray
        mapLabel.position = CGPoint(x: 0, y: minimapSize / 2 - 12)
        mapLabel.zPosition = 5
        minimapContainer.addChild(mapLabel)
    }
    
    func updateMinimap() {
        guard let manager = multiplayerManager else { return }
        
        // Scale factor: map world coords to minimap coords
        let scale = (minimapSize - 14) / (mapSize * 2)
        
        // Update player position on minimap
        if !playerSegments.isEmpty {
            let head = playerSegments[0]
            minimapPlayerDot.position = CGPoint(
                x: head.position.x * scale,
                y: head.position.y * scale
            )
        }
        
        // Update other players on minimap
        let currentPlayerId = manager.currentPlayerId
        var activePlayerIds: Set<String> = []
        
        for player in manager.players {
            if player.id == currentPlayerId { continue }
            if !player.isAlive { continue }
            
            activePlayerIds.insert(player.id)
            
            // Create dot if doesn't exist
            if minimapOtherDots[player.id] == nil {
                let dot = SKShapeNode(circleOfRadius: 3)
                dot.fillColor = hexToUIColor(player.color)
                dot.strokeColor = UIColor.clear
                dot.zPosition = 5
                minimapContainer.addChild(dot)
                minimapOtherDots[player.id] = dot
            }
            
            // Update position
            if let dot = minimapOtherDots[player.id] {
                dot.position = CGPoint(
                    x: CGFloat(player.x) * scale,
                    y: CGFloat(player.y) * scale
                )
            }
        }
        
        // Remove dots for players who left or died
        for (playerId, dot) in minimapOtherDots {
            if !activePlayerIds.contains(playerId) {
                dot.removeFromParent()
                minimapOtherDots.removeValue(forKey: playerId)
            }
        }
    }
    
    // MARK: - Touch Handling
    
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard isPlayerAlive else {
            // Respawn on tap when dead
            respawnPlayer()
            return
        }
        
        for touch in touches {
            let location = touch.location(in: cameraNode)
            
            if location.x < 0 {
                let joystickLocation = joystickBase.position
                let distance = hypot(location.x - joystickLocation.x, location.y - joystickLocation.y)
                
                if distance < 80 {
                    joystickActive = true
                    updateJoystick(location: location)
                }
            } else {
                isBoosting = true
                moveSpeed = 2.0
                multiplayerManager?.localIsBoosting = true
                HapticManager.shared.snakesBoost()
            }
        }
    }
    
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard isPlayerAlive else { return }
        
        for touch in touches {
            let location = touch.location(in: cameraNode)
            
            if joystickActive && location.x < 0 {
                updateJoystick(location: location)
            }
        }
    }
    
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let location = touch.location(in: cameraNode)
            
            if location.x < 0 {
                joystickActive = false
                joystickKnob.position = CGPoint.zero
            } else {
                isBoosting = false
                moveSpeed = 1.0
                multiplayerManager?.localIsBoosting = false
            }
        }
    }
    
    func updateJoystick(location: CGPoint) {
        let joystickLocation = joystickBase.position
        var jdx = location.x - joystickLocation.x
        var jdy = location.y - joystickLocation.y
        let distance = hypot(jdx, jdy)
        
        let maxDistance: CGFloat = 42
        if distance > maxDistance {
            jdx = jdx / distance * maxDistance
            jdy = jdy / distance * maxDistance
        }
        
        joystickKnob.position = CGPoint(x: jdx, y: jdy)
        
        if distance > 10 {
            let magnitude = hypot(jdx, jdy)
            dx = jdx / magnitude
            dy = jdy / magnitude
            
            multiplayerManager?.localDx = Double(dx)
            multiplayerManager?.localDy = Double(dy)
        }
    }
    
    // MARK: - Update Loop
    
    override func update(_ currentTime: TimeInterval) {
        let deltaTime = lastUpdateTime == 0 ? 0 : CGFloat(currentTime - lastUpdateTime)
        lastUpdateTime = currentTime
        
        guard isPlayerAlive else { return }
        
        updatePlayerMovement(deltaTime: deltaTime)
        syncWithManager()
        updateOtherPlayers()
        updateCurrencyDrops()
        checkCollisions()
        
        if !playerSegments.isEmpty {
            cameraNode.position = playerSegments[0].position
        }
        
        updateUI()
    }
    
    func updatePlayerMovement(deltaTime: CGFloat) {
        guard !playerSegments.isEmpty else { return }
        
        if isBoosting && playerScore > 200 {
            playerScore -= playerScore / 1500
        }
        
        let currentSpeed = playerSize * 0.35 * moveSpeed
        let head = playerSegments[0]
        head.position.x += dx * currentSpeed
        head.position.y += dy * currentSpeed
        
        let angle = atan2(dy, dx)
        head.zRotation = angle - .pi / 2
        
        for i in 1..<playerSegments.count {
            let current = playerSegments[i]
            let previous = playerSegments[i - 1]
            
            let distance = hypot(current.position.x - previous.position.x,
                               current.position.y - previous.position.y)
            
            if distance > playerSize * 0.5 {
                let ratio: CGFloat = 0.5
                current.position.x += (previous.position.x - current.position.x) * ratio
                current.position.y += (previous.position.y - current.position.y) * ratio
            }
        }
        
        let newSize = 15 * pow(playerScore / 200, 0.2)
        if abs(newSize - playerSize) > 0.5 {
            playerSize = newSize
        }
        
        let targetLength = max(10, Int(playerScore / 25))
        if playerSegments.count < targetLength {
            addPlayerSegment()
        } else if playerSegments.count > targetLength && playerSegments.count > 10 {
            removePlayerSegment()
        }
        
        if abs(head.position.x) > mapSize || abs(head.position.y) > mapSize {
            playerDied()
        }
    }
    
    func addPlayerSegment() {
        guard let lastSegment = playerSegments.last else { return }
        
        let segment = createSegment(isHead: false, color: playerColor, segmentSize: playerSize, segmentIndex: playerSegments.count)
        segment.position = lastSegment.position
        segment.zPosition = CGFloat(99 - playerSegments.count)
        
        playerSegments.append(segment)
        addChild(segment)
    }
    
    func removePlayerSegment() {
        guard playerSegments.count > 10, let segment = playerSegments.last else { return }
        segment.removeFromParent()
        playerSegments.removeLast()
    }
    
    func syncWithManager() {
        guard let manager = multiplayerManager, !playerSegments.isEmpty else { return }
        
        let head = playerSegments[0]
        manager.localX = Double(head.position.x)
        manager.localY = Double(head.position.y)
        manager.localScore = Double(playerScore)
        manager.localSize = Double(playerSize)
        manager.localSegmentCount = playerSegments.count
    }
    
    // MARK: - Other Players
    
    func updateOtherPlayers() {
        guard let manager = multiplayerManager else { return }
        
        let currentPlayerId = manager.currentPlayerId
        
        for player in manager.players {
            if player.id == currentPlayerId { continue }
            
            if !player.isAlive {
                removePlayerNodes(odplayerId: player.id)
                continue
            }
            
            let color = hexToUIColor(player.color)
            
            if otherPlayerNodes[player.id] == nil {
                createOtherPlayerNodes(player: player, color: color)
            }
            
            updateOtherPlayerPosition(player: player)
        }
        
        let activeIds = Set(manager.players.filter { $0.isAlive }.map { $0.id })
        for odplayerId in otherPlayerNodes.keys {
            if !activeIds.contains(odplayerId) && odplayerId != currentPlayerId {
                removePlayerNodes(odplayerId: odplayerId)
            }
        }
        
        let aliveCount = manager.players.filter { $0.isAlive }.count
        playerCountLabel.text = "\(aliveCount)"
    }
    
    func createOtherPlayerNodes(player: SnakesPlayer, color: UIColor) {
        var segments: [SKShapeNode] = []
        let segmentCount = max(10, player.segmentCount)
        
        for i in 0..<segmentCount {
            let segment = createSegment(isHead: i == 0, color: color, segmentSize: CGFloat(player.size), segmentIndex: i)
            segment.position = CGPoint(x: player.x - Double(i) * player.size * 0.6, y: player.y)
            segment.zPosition = i == 0 ? 50 : CGFloat(49 - i)
            segments.append(segment)
            addChild(segment)
        }
        
        otherPlayerNodes[player.id] = segments
        
        let nameLabel = SKLabelNode(text: "\(player.username) ($\(Int(player.entryAmount)))")
        nameLabel.fontName = "AvenirNext-Bold"
        nameLabel.fontSize = 14
        nameLabel.fontColor = color
        nameLabel.position = CGPoint(x: player.x, y: player.y + player.size + 20)
        nameLabel.zPosition = 200
        addChild(nameLabel)
        playerNameLabels[player.id] = nameLabel
    }
    
    func updateOtherPlayerPosition(player: SnakesPlayer) {
        guard let segments = otherPlayerNodes[player.id], !segments.isEmpty else { return }
        
        let head = segments[0]
        let targetX = CGFloat(player.x)
        let targetY = CGFloat(player.y)
        
        head.position.x += (targetX - head.position.x) * 0.3
        head.position.y += (targetY - head.position.y) * 0.3
        
        let angle = atan2(CGFloat(player.dy), CGFloat(player.dx))
        head.zRotation = angle - .pi / 2
        
        for i in 1..<segments.count {
            let current = segments[i]
            let previous = segments[i - 1]
            
            let distance = hypot(current.position.x - previous.position.x,
                               current.position.y - previous.position.y)
            
            if distance > CGFloat(player.size) * 0.5 {
                current.position.x += (previous.position.x - current.position.x) * 0.5
                current.position.y += (previous.position.y - current.position.y) * 0.5
            }
        }
        
        if let label = playerNameLabels[player.id] {
            label.position = CGPoint(x: head.position.x, y: head.position.y + CGFloat(player.size) + 25)
            label.text = "\(player.username) ($\(Int(player.entryAmount)))"
        }
    }
    
    func removePlayerNodes(odplayerId: String) {
        if let segments = otherPlayerNodes[odplayerId] {
            for segment in segments {
                segment.removeFromParent()
            }
            otherPlayerNodes.removeValue(forKey: odplayerId)
        }
        
        if let label = playerNameLabels[odplayerId] {
            label.removeFromParent()
            playerNameLabels.removeValue(forKey: odplayerId)
        }
    }
    
    // MARK: - Currency Drops
    
    func updateCurrencyDrops() {
        guard let manager = multiplayerManager else { return }
        
        let activeDropIds = Set(manager.currencyDrops.map { $0.id })
        
        for drop in manager.currencyDrops {
            if currencyDropNodes[drop.id] == nil {
                createCurrencyDropNode(drop: drop)
            }
        }
        
        for dropId in currencyDropNodes.keys {
            if !activeDropIds.contains(dropId) {
                currencyDropNodes[dropId]?.removeFromParent()
                currencyDropNodes.removeValue(forKey: dropId)
            }
        }
    }
    
    func createCurrencyDropNode(drop: CurrencyDrop) {
        let dropSize: CGFloat = 20 + CGFloat(drop.value) * 2
        let node = SKShapeNode(circleOfRadius: dropSize)
        node.position = CGPoint(x: drop.x, y: drop.y)
        
        if drop.currencyType == "cash" {
            node.fillColor = SKColor(red: 0.0, green: 0.8, blue: 0.2, alpha: 1.0)
            node.strokeColor = UIColor.green
        } else {
            node.fillColor = SKColor(red: 1.0, green: 0.85, blue: 0.0, alpha: 1.0)
            node.strokeColor = UIColor.orange
        }
        
        node.lineWidth = 3
        node.zPosition = 30
        node.name = "drop_\(drop.id)"
        
        let valueLabel = SKLabelNode(text: drop.currencyType == "cash" ? "$\(Int(drop.value))" : "\(Int(drop.value))")
        valueLabel.fontName = "AvenirNext-Bold"
        valueLabel.fontSize = 12
        valueLabel.fontColor = UIColor.white
        valueLabel.position = CGPoint.zero
        valueLabel.zPosition = 1
        valueLabel.verticalAlignmentMode = .center
        node.addChild(valueLabel)
        
        let glow = SKShapeNode(circleOfRadius: dropSize * 1.5)
        glow.fillColor = node.fillColor.withAlphaComponent(0.3)
        glow.strokeColor = UIColor.clear
        glow.zPosition = -1
        node.addChild(glow)
        
        let pulse = SKAction.sequence([
            SKAction.scale(to: 1.2, duration: 0.4),
            SKAction.scale(to: 1.0, duration: 0.4)
        ])
        node.run(SKAction.repeatForever(pulse))
        
        addChild(node)
        currencyDropNodes[drop.id] = node
    }
    
    // MARK: - Collisions
    
    func checkCollisions() {
        guard !playerSegments.isEmpty, let manager = multiplayerManager else { return }
        
        let playerHead = playerSegments[0]
        
        for drop in manager.currencyDrops {
            let distance = hypot(playerHead.position.x - CGFloat(drop.x),
                               playerHead.position.y - CGFloat(drop.y))
            let dropSize: CGFloat = 20 + CGFloat(drop.value) * 2
            
            if distance < playerSize + dropSize {
                playerScore += CGFloat(drop.value) * 10
                
                // Haptic feedback based on value
                if drop.value >= 10 {
                    HapticManager.shared.snakesEatBig()
                } else {
                    HapticManager.shared.snakesEat()
                }
                
                Task {
                    await manager.collectDrop(dropId: drop.id, value: drop.value, currencyType: drop.currencyType)
                }
                
                showCollectFeedback(at: playerHead.position, value: drop.value, currencyType: drop.currencyType)
            }
        }
        
        for (odplayerId, segments) in otherPlayerNodes {
            guard segments.count > 1 else { continue }
            
            for i in 1..<segments.count {
                let segment = segments[i]
                let distance = hypot(playerHead.position.x - segment.position.x,
                                   playerHead.position.y - segment.position.y)
                
                if let player = manager.players.first(where: { $0.id == odplayerId }) {
                    if distance < playerSize + CGFloat(player.size) * 0.5 {
                        playerDied()
                        return
                    }
                }
            }
            
            if let headSegment = segments.first,
               let player = manager.players.first(where: { $0.id == odplayerId }) {
                let distance = hypot(playerHead.position.x - headSegment.position.x,
                                   playerHead.position.y - headSegment.position.y)
                
                if distance < playerSize + CGFloat(player.size) {
                    if playerScore < CGFloat(player.score) {
                        playerDied()
                        return
                    }
                }
            }
        }
    }
    
    func showCollectFeedback(at position: CGPoint, value: Double, currencyType: String) {
        let text = currencyType == "cash" ? "+$\(Int(value))" : "+\(Int(value)) 🪙"
        let popup = SKLabelNode(text: text)
        popup.fontName = "AvenirNext-Bold"
        popup.fontSize = 24
        popup.fontColor = currencyType == "cash" ? UIColor.green : UIColor.yellow
        popup.position = position
        popup.zPosition = 500
        addChild(popup)
        
        let moveUp = SKAction.moveBy(x: 0, y: 60, duration: 0.6)
        let fadeOut = SKAction.fadeOut(withDuration: 0.6)
        popup.run(SKAction.sequence([SKAction.group([moveUp, fadeOut]), SKAction.removeFromParent()]))
    }
    
    func playerDied() {
        guard isPlayerAlive else { return }
        isPlayerAlive = false
        HapticManager.shared.snakesDeath()
        
        Task {
            await multiplayerManager?.playerDied()
        }
        
        for segment in playerSegments {
            segment.removeFromParent()
        }
        playerSegments.removeAll()
        
        showDeathScreen()
    }
    
    func showDeathScreen() {
        let overlay = SKShapeNode(rectOf: CGSize(width: 320, height: 220), cornerRadius: 20)
        overlay.fillColor = SKColor(white: 0.0, alpha: 0.9)
        overlay.strokeColor = UIColor.red
        overlay.lineWidth = 3
        overlay.position = CGPoint.zero
        overlay.zPosition = 2000
        overlay.name = "deathOverlay"
        cameraNode.addChild(overlay)
        
        let deathLabel = SKLabelNode(text: "YOU DIED!")
        deathLabel.fontName = "AvenirNext-Bold"
        deathLabel.fontSize = 36
        deathLabel.fontColor = UIColor.red
        deathLabel.position = CGPoint(x: 0, y: 60)
        deathLabel.zPosition = 2001
        deathLabel.name = "deathLabel"
        cameraNode.addChild(deathLabel)
        
        let earnedText = multiplayerManager?.earnedCurrencyType == "cash"
            ? "$\(String(format: "%.2f", multiplayerManager?.earnedCurrency ?? 0))"
            : "\(Int(multiplayerManager?.earnedCurrency ?? 0)) coins"
        
        let earningsLbl = SKLabelNode(text: "Earned: \(earnedText)")
        earningsLbl.fontName = "AvenirNext-Bold"
        earningsLbl.fontSize = 22
        earningsLbl.fontColor = UIColor.green
        earningsLbl.position = CGPoint(x: 0, y: 10)
        earningsLbl.zPosition = 2001
        earningsLbl.name = "deathLabel"
        cameraNode.addChild(earningsLbl)
        
        let respawnLabel = SKLabelNode(text: "TAP TO RESPAWN")
        respawnLabel.fontName = "AvenirNext-Bold"
        respawnLabel.fontSize = 18
        respawnLabel.fontColor = UIColor.white
        respawnLabel.position = CGPoint(x: 0, y: -40)
        respawnLabel.zPosition = 2001
        respawnLabel.name = "deathLabel"
        cameraNode.addChild(respawnLabel)
        
        let pulse = SKAction.sequence([
            SKAction.fadeAlpha(to: 0.5, duration: 0.5),
            SKAction.fadeAlpha(to: 1.0, duration: 0.5)
        ])
        respawnLabel.run(SKAction.repeatForever(pulse))
    }
    
    func respawnPlayer() {
        cameraNode.enumerateChildNodes(withName: "deathOverlay") { node, _ in
            node.removeFromParent()
        }
        cameraNode.enumerateChildNodes(withName: "deathLabel") { node, _ in
            node.removeFromParent()
        }
        
        isPlayerAlive = true
        playerScore = 200 + CGFloat(multiplayerManager?.entryAmount ?? 0) * 10
        playerSize = 15
        
        let spawnX = CGFloat.random(in: -mapSize * 0.5...mapSize * 0.5)
        let spawnY = CGFloat.random(in: -mapSize * 0.5...mapSize * 0.5)
        
        let initialLength = 10
        for i in 0..<initialLength {
            let segment = createSegment(isHead: i == 0, color: playerColor, segmentSize: playerSize, segmentIndex: i)
            segment.position = CGPoint(x: spawnX - CGFloat(i) * playerSize * 0.6, y: spawnY)
            segment.zPosition = i == 0 ? 100 : CGFloat(99 - i)
            playerSegments.append(segment)
            addChild(segment)
        }
        
        multiplayerManager?.localX = Double(spawnX)
        multiplayerManager?.localY = Double(spawnY)
        multiplayerManager?.localScore = Double(playerScore)
        
        Task {
            await multiplayerManager?.respawn()
        }
    }
    
    func updateUI() {
        scoreLabel.text = "\(Int(playerScore))"
        
        let earned = multiplayerManager?.earnedCurrency ?? 0
        let currencyType = multiplayerManager?.earnedCurrencyType ?? "coins"
        earningsLabel.text = currencyType == "cash" ? "$\(String(format: "%.2f", earned))" : "\(Int(earned))"
        
        boostIndicator.fillColor = isBoosting ? UIColor.orange : UIColor.cyan
        boostIndicator.xScale = isBoosting ? 0.5 : 1.0
        
        updateMinimap()
    }
    
    func hexToUIColor(_ hex: String) -> UIColor {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        hexSanitized = hexSanitized.replacingOccurrences(of: "#", with: "")
        
        var rgb: UInt64 = 0
        Scanner(string: hexSanitized).scanHexInt64(&rgb)
        
        return UIColor(
            red: CGFloat((rgb & 0xFF0000) >> 16) / 255.0,
            green: CGFloat((rgb & 0x00FF00) >> 8) / 255.0,
            blue: CGFloat(rgb & 0x0000FF) / 255.0,
            alpha: 1.0
        )
    }
}

// MARK: - SwiftUI View

struct SnakesMultiplayerView: View {
    let entryType: String
    let entryAmount: Double
    
    @EnvironmentObject var userManager: UserManager
    @StateObject private var multiplayerManager = SnakesMultiplayerManager()
    @Environment(\.dismiss) var dismiss
    
    @State private var isConnecting = true
    @State private var showExitConfirm = false
    
    var body: some View {
        ZStack {
            if isConnecting {
                connectingView
            } else {
                gameView
            }
        }
        .onAppear {
            connectToLobby()
        }
        .onDisappear {
            Task {
                await multiplayerManager.leaveLobby()
            }
        }
        .alert("Leave Game?", isPresented: $showExitConfirm) {
            Button("Stay", role: .cancel) { }
            Button("Leave", role: .destructive) {
                Task {
                    await awardAndLeave()
                }
            }
        } message: {
            let earned = multiplayerManager.earnedCurrency
            let odtype = multiplayerManager.earnedCurrencyType
            let text = odtype == "cash" ? "$\(String(format: "%.2f", earned))" : "\(Int(earned)) coins"
            Text("You've earned \(text). Leave now?")
        }
    }
    
    var connectingView: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 24) {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .green))
                    .scaleEffect(1.5)
                
                Text("Joining Lobby...")
                    .font(.title2.weight(.bold))
                    .foregroundColor(.white)
                
                Text("\(entryType == "cash" ? "$" : "")\(Int(entryAmount)) \(entryType) lobby")
                    .font(.subheadline)
                    .foregroundColor(.gray)
            }
        }
    }
    
    var gameView: some View {
        GeometryReader { geometry in
            ZStack {
                SnakesMultiplayerSpriteView(
                    sceneSize: geometry.size,
                    multiplayerManager: multiplayerManager
                )
                .ignoresSafeArea()
                
                VStack {
                    HStack {
                        Spacer()
                        Button(action: { showExitConfirm = true }) {
                            HStack(spacing: 8) {
                                Image(systemName: "xmark.circle.fill")
                                Text("EXIT")
                                    .font(.caption.bold())
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Color.red.opacity(0.8))
                            .cornerRadius(20)
                        }
                        .padding(20)
                    }
                    Spacer()
                }
            }
        }
        .statusBar(hidden: true)
    }
    
    func connectToLobby() {
        Task {
            do {
                // Use Firebase Auth UID, not the local UUID
                guard let oduserId = Auth.auth().currentUser?.uid else {
                    print("No Firebase user logged in")
                    return
                }
                
                try await multiplayerManager.joinLobby(
                    entryType: entryType,
                    entryAmount: entryAmount,
                    username: userManager.currentUser.username,
                    oduserId: oduserId
                )
                isConnecting = false
            } catch {
                print("Failed to join lobby: \(error)")
            }
        }
    }
    
    func awardAndLeave() async {
        guard let oduserId = Auth.auth().currentUser?.uid else { return }
        await multiplayerManager.awardEarnedCurrency(oduserId: oduserId)
        
        if multiplayerManager.earnedCurrencyType == "cash" {
            userManager.updateBalance(cash: multiplayerManager.earnedCurrency)
        } else {
            userManager.updateBalance(coins: Int(multiplayerManager.earnedCurrency))
        }
        
        await multiplayerManager.leaveLobby()
        dismiss()
    }
}

// MARK: - SpriteKit UIViewRepresentable

struct SnakesMultiplayerSpriteView: UIViewRepresentable {
    let sceneSize: CGSize
    let multiplayerManager: SnakesMultiplayerManager
    
    func makeUIView(context: Context) -> SKView {
        let skView = SKView()
        skView.ignoresSiblingOrder = true
        skView.showsFPS = false
        skView.showsNodeCount = false
        
        let scene = SnakesMultiplayerScene(size: sceneSize)
        scene.scaleMode = .aspectFill
        scene.multiplayerManager = multiplayerManager
        skView.presentScene(scene)
        
        return skView
    }
    
    func updateUIView(_ uiView: SKView, context: Context) {}
}

// MARK: - Preview

#Preview {
    SnakesMultiplayerView(entryType: "coins", entryAmount: 10)
        .environmentObject(UserManager())
}
