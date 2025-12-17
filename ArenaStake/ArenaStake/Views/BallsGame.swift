//
//  BallsGame.swift
//  ArenaStake
//
//  Falling Ball Game - Tilt to navigate, tap to jump!
//  Based on BALLS by Ryan Maksymic
//

import SwiftUI
import SpriteKit
import CoreMotion

// MARK: - Physics Categories

struct BallsPhysicsCategory {
    static let none: UInt32 = 0
    static let ball: UInt32 = 0b1
    static let platform: UInt32 = 0b10
    static let wall: UInt32 = 0b100
    static let coin: UInt32 = 0b1000
    static let spike: UInt32 = 0b10000
}

// MARK: - Balls Game Scene

class BallsGameScene: SKScene, SKPhysicsContactDelegate {
    
    // Motion
    var motionManager: CMMotionManager!
    
    // Game objects
    var ball: SKShapeNode!
    var cameraNode: SKCameraNode!
    
    // Game state
    var score: Int = 0
    var isGameOver = false
    var gameStarted = false
    var gameOverCallback: ((Int) -> Void)?
    
    // Camera
    var cameraSpeed: CGFloat = 2.0
    var maxCameraSpeed: CGFloat = 6.0
    var cameraAcceleration: CGFloat = 0.001
    
    // Platform generation
    var lastPlatformY: CGFloat = 0
    var platformSpacing: CGFloat = 120
    var platformCount = 0
    
    // UI
    var scoreLabel: SKLabelNode!
    
    override func didMove(to view: SKView) {
        backgroundColor = SKColor(red: 0.1, green: 0.1, blue: 0.2, alpha: 1.0)
        
        physicsWorld.gravity = CGVector(dx: 0, dy: -20)
        physicsWorld.contactDelegate = self
        
        setupMotionManager()
        setupCamera()
        setupBall()
        setupUI()
        setupInitialPlatforms()
        setupWalls()
        setupBackground()
    }
    
    func setupMotionManager() {
        motionManager = CMMotionManager()
        if motionManager.isAccelerometerAvailable {
            motionManager.accelerometerUpdateInterval = 0.02
            motionManager.startAccelerometerUpdates()
        }
    }
    
    func setupCamera() {
        cameraNode = SKCameraNode()
        cameraNode.position = CGPoint(x: size.width / 2, y: size.height / 2)
        addChild(cameraNode)
        camera = cameraNode
    }
    
    func setupBall() {
        ball = SKShapeNode(circleOfRadius: 20)
        ball.position = CGPoint(x: size.width / 2, y: size.height - 100)
        ball.fillColor = SKColor(red: 1.0, green: 0.4, blue: 0.4, alpha: 1.0)
        ball.strokeColor = SKColor(red: 0.8, green: 0.2, blue: 0.2, alpha: 1.0)
        ball.lineWidth = 3
        ball.zPosition = 10
        ball.name = "ball"
        
        // Add gradient effect
        let innerBall = SKShapeNode(circleOfRadius: 12)
        innerBall.fillColor = SKColor(red: 1.0, green: 0.6, blue: 0.6, alpha: 1.0)
        innerBall.strokeColor = .clear
        innerBall.position = CGPoint(x: -3, y: 3)
        ball.addChild(innerBall)
        
        // Add shine
        let shine = SKShapeNode(circleOfRadius: 5)
        shine.fillColor = .white
        shine.strokeColor = .clear
        shine.alpha = 0.6
        shine.position = CGPoint(x: -6, y: 6)
        ball.addChild(shine)
        
        ball.physicsBody = SKPhysicsBody(circleOfRadius: 20)
        ball.physicsBody?.categoryBitMask = BallsPhysicsCategory.ball
        ball.physicsBody?.collisionBitMask = BallsPhysicsCategory.platform | BallsPhysicsCategory.wall
        ball.physicsBody?.contactTestBitMask = BallsPhysicsCategory.coin | BallsPhysicsCategory.spike
        ball.physicsBody?.restitution = 0.3
        ball.physicsBody?.friction = 0.2
        ball.physicsBody?.mass = 1.0
        ball.physicsBody?.allowsRotation = true
        ball.physicsBody?.isDynamic = false // Start static until game begins
        
        addChild(ball)
    }
    
    func setupUI() {
        // Score background
        let scoreBg = SKShapeNode(rectOf: CGSize(width: 120, height: 50), cornerRadius: 12)
        scoreBg.fillColor = SKColor(white: 0.0, alpha: 0.6)
        scoreBg.strokeColor = SKColor(white: 1.0, alpha: 0.3)
        scoreBg.lineWidth = 2
        scoreBg.position = CGPoint(x: 0, y: size.height / 2 - 50)
        scoreBg.zPosition = 100
        cameraNode.addChild(scoreBg)
        
        scoreLabel = SKLabelNode(text: "0")
        scoreLabel.fontName = "AvenirNext-Bold"
        scoreLabel.fontSize = 32
        scoreLabel.fontColor = .white
        scoreLabel.position = CGPoint(x: 0, y: size.height / 2 - 60)
        scoreLabel.zPosition = 101
        cameraNode.addChild(scoreLabel)
        
        // Tap to start label
        let startLabel = SKLabelNode(text: "TAP TO START")
        startLabel.fontName = "AvenirNext-Bold"
        startLabel.fontSize = 28
        startLabel.fontColor = .white
        startLabel.position = CGPoint(x: 0, y: 0)
        startLabel.zPosition = 101
        startLabel.name = "startLabel"
        cameraNode.addChild(startLabel)
        
        // Pulsing animation
        let pulse = SKAction.sequence([
            SKAction.fadeAlpha(to: 0.5, duration: 0.5),
            SKAction.fadeAlpha(to: 1.0, duration: 0.5)
        ])
        startLabel.run(SKAction.repeatForever(pulse))
    }
    
    func setupBackground() {
        // Create starfield effect
        for _ in 0..<50 {
            let star = SKShapeNode(circleOfRadius: CGFloat.random(in: 1...3))
            star.fillColor = .white
            star.strokeColor = .clear
            star.alpha = CGFloat.random(in: 0.3...0.8)
            star.position = CGPoint(
                x: CGFloat.random(in: 0...size.width),
                y: CGFloat.random(in: -2000...size.height)
            )
            star.zPosition = -10
            star.name = "star"
            addChild(star)
            
            // Twinkle animation
            let twinkle = SKAction.sequence([
                SKAction.fadeAlpha(to: 0.2, duration: Double.random(in: 0.5...1.5)),
                SKAction.fadeAlpha(to: 0.8, duration: Double.random(in: 0.5...1.5))
            ])
            star.run(SKAction.repeatForever(twinkle))
        }
    }
    
    func setupWalls() {
        // Left wall
        let leftWall = SKNode()
        leftWall.position = CGPoint(x: 0, y: 0)
        leftWall.physicsBody = SKPhysicsBody(edgeFrom: CGPoint(x: 0, y: 10000), to: CGPoint(x: 0, y: -100000))
        leftWall.physicsBody?.categoryBitMask = BallsPhysicsCategory.wall
        leftWall.physicsBody?.friction = 0
        addChild(leftWall)
        
        // Right wall
        let rightWall = SKNode()
        rightWall.position = CGPoint(x: size.width, y: 0)
        rightWall.physicsBody = SKPhysicsBody(edgeFrom: CGPoint(x: 0, y: 10000), to: CGPoint(x: 0, y: -100000))
        rightWall.physicsBody?.categoryBitMask = BallsPhysicsCategory.wall
        rightWall.physicsBody?.friction = 0
        addChild(rightWall)
    }
    
    func setupInitialPlatforms() {
        lastPlatformY = size.height - 200
        
        // Create initial platforms
        for _ in 0..<15 {
            createPlatform(at: lastPlatformY)
            lastPlatformY -= platformSpacing
        }
    }
    
    func createPlatform(at y: CGFloat) {
        platformCount += 1
        
        // Vary platform width based on progress
        let minWidth: CGFloat = max(60, 150 - CGFloat(platformCount) * 2)
        let maxWidth: CGFloat = max(100, 250 - CGFloat(platformCount) * 3)
        let width = CGFloat.random(in: minWidth...maxWidth)
        
        // Random X position
        let x = CGFloat.random(in: width/2 + 10...size.width - width/2 - 10)
        
        let platform = SKShapeNode(rectOf: CGSize(width: width, height: 15), cornerRadius: 7)
        platform.position = CGPoint(x: x, y: y)
        platform.name = "platform"
        
        // Color based on depth
        let hue = CGFloat((platformCount * 5) % 360) / 360.0
        platform.fillColor = SKColor(hue: hue, saturation: 0.7, brightness: 0.8, alpha: 1.0)
        platform.strokeColor = SKColor(hue: hue, saturation: 0.8, brightness: 0.6, alpha: 1.0)
        platform.lineWidth = 2
        platform.zPosition = 5
        
        platform.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: width, height: 15))
        platform.physicsBody?.categoryBitMask = BallsPhysicsCategory.platform
        platform.physicsBody?.collisionBitMask = BallsPhysicsCategory.ball
        platform.physicsBody?.isDynamic = false
        platform.physicsBody?.friction = 0.3
        
        addChild(platform)
        
        // Occasionally add a coin
        if Int.random(in: 0...4) == 0 {
            createCoin(at: CGPoint(x: x, y: y + 40))
        }
        
        // Occasionally add spikes (after some platforms)
        if platformCount > 10 && Int.random(in: 0...8) == 0 {
            createSpike(at: CGPoint(x: CGFloat.random(in: 30...size.width - 30), y: y + 30))
        }
    }
    
    func createCoin(at position: CGPoint) {
        let coin = SKShapeNode(circleOfRadius: 12)
        coin.position = position
        coin.fillColor = SKColor(red: 1.0, green: 0.85, blue: 0.2, alpha: 1.0)
        coin.strokeColor = SKColor(red: 0.8, green: 0.6, blue: 0.1, alpha: 1.0)
        coin.lineWidth = 2
        coin.zPosition = 6
        coin.name = "coin"
        
        coin.physicsBody = SKPhysicsBody(circleOfRadius: 12)
        coin.physicsBody?.categoryBitMask = BallsPhysicsCategory.coin
        coin.physicsBody?.collisionBitMask = 0
        coin.physicsBody?.contactTestBitMask = BallsPhysicsCategory.ball
        coin.physicsBody?.isDynamic = false
        
        addChild(coin)
        
        // Floating animation
        let float = SKAction.sequence([
            SKAction.moveBy(x: 0, y: 8, duration: 0.5),
            SKAction.moveBy(x: 0, y: -8, duration: 0.5)
        ])
        coin.run(SKAction.repeatForever(float))
    }
    
    func createSpike(at position: CGPoint) {
        let spike = SKShapeNode()
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: 15))
        path.addLine(to: CGPoint(x: -10, y: -10))
        path.addLine(to: CGPoint(x: 10, y: -10))
        path.closeSubpath()
        spike.path = path
        spike.position = position
        spike.fillColor = SKColor(red: 1.0, green: 0.2, blue: 0.2, alpha: 1.0)
        spike.strokeColor = SKColor(red: 0.7, green: 0.1, blue: 0.1, alpha: 1.0)
        spike.lineWidth = 2
        spike.zPosition = 6
        spike.name = "spike"
        
        spike.physicsBody = SKPhysicsBody(polygonFrom: path)
        spike.physicsBody?.categoryBitMask = BallsPhysicsCategory.spike
        spike.physicsBody?.collisionBitMask = 0
        spike.physicsBody?.contactTestBitMask = BallsPhysicsCategory.ball
        spike.physicsBody?.isDynamic = false
        
        addChild(spike)
    }
    
    // MARK: - Touch Handling
    
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !isGameOver else { return }
        
        if !gameStarted {
            startGame()
            return
        }
        
        // Jump anytime
        ball.physicsBody?.applyImpulse(CGVector(dx: 0, dy: 450))
    }
    
    func startGame() {
        gameStarted = true
        ball.physicsBody?.isDynamic = true
        
        // Remove start label
        cameraNode.childNode(withName: "startLabel")?.removeFromParent()
    }
    
    // MARK: - Update Loop
    
    override func update(_ currentTime: TimeInterval) {
        guard gameStarted && !isGameOver else { return }
        
        // Update gravity based on accelerometer
        updateGravity()
        
        // Move camera down
        cameraSpeed = min(maxCameraSpeed, cameraSpeed + cameraAcceleration)
        cameraNode.position.y -= cameraSpeed
        
        // Update score based on depth
        let newScore = max(0, Int((size.height - 100 - ball.position.y) / 10))
        if newScore > score {
            score = newScore
            scoreLabel.text = "\(score)"
        }
        
        // Generate more platforms
        while lastPlatformY > cameraNode.position.y - size.height {
            createPlatform(at: lastPlatformY)
            lastPlatformY -= platformSpacing
        }
        
        // Remove off-screen platforms
        enumerateChildNodes(withName: "platform") { node, _ in
            if node.position.y > self.cameraNode.position.y + self.size.height {
                node.removeFromParent()
            }
        }
        
        enumerateChildNodes(withName: "coin") { node, _ in
            if node.position.y > self.cameraNode.position.y + self.size.height {
                node.removeFromParent()
            }
        }
        
        enumerateChildNodes(withName: "spike") { node, _ in
            if node.position.y > self.cameraNode.position.y + self.size.height {
                node.removeFromParent()
            }
        }
        
        // Move stars with camera
        enumerateChildNodes(withName: "star") { node, _ in
            if node.position.y > self.cameraNode.position.y + self.size.height/2 {
                node.position.y = self.cameraNode.position.y - self.size.height/2 - CGFloat.random(in: 0...200)
                node.position.x = CGFloat.random(in: 0...self.size.width)
            }
        }
        
        // Check if ball went off top of screen (left behind by camera)
        if ball.position.y > cameraNode.position.y + size.height / 2 + 50 {
            triggerGameOver()
        }
        
        // Check if ball fell off bottom of screen (fell too fast)
        if ball.position.y < cameraNode.position.y - size.height / 2 - 50 {
            triggerGameOver()
        }
        
        // Keep ball on screen horizontally
        if ball.position.x < 20 {
            ball.position.x = 20
        } else if ball.position.x > size.width - 20 {
            ball.position.x = size.width - 20
        }
    }
    
    func updateGravity() {
        if let accelerometerData = motionManager.accelerometerData {
            let tilt = accelerometerData.acceleration.x * 40
            physicsWorld.gravity = CGVector(dx: tilt, dy: -20)
        }
    }
    
    // MARK: - Collision Detection
    
    func didBegin(_ contact: SKPhysicsContact) {
        guard !isGameOver else { return }
        
        let nodeA = contact.bodyA.node
        let nodeB = contact.bodyB.node
        
        // Coin collection
        if nodeA?.name == "coin" {
            collectCoin(nodeA!)
        } else if nodeB?.name == "coin" {
            collectCoin(nodeB!)
        }
        
        // Spike hit
        if nodeA?.name == "spike" || nodeB?.name == "spike" {
            HapticManager.shared.ballsDanger()
            triggerGameOver()
        }
    }
    
    func collectCoin(_ coin: SKNode) {
        score += 25
        scoreLabel.text = "\(score)"
        HapticManager.shared.ballsLand()
        
        // Visual feedback
        let popup = SKLabelNode(text: "+25")
        popup.fontName = "AvenirNext-Bold"
        popup.fontSize = 20
        popup.fontColor = .yellow
        popup.position = coin.position
        popup.zPosition = 150
        addChild(popup)
        
        let moveUp = SKAction.moveBy(x: 0, y: 40, duration: 0.4)
        let fadeOut = SKAction.fadeOut(withDuration: 0.4)
        popup.run(SKAction.sequence([SKAction.group([moveUp, fadeOut]), SKAction.removeFromParent()]))
        
        coin.removeFromParent()
    }
    
    func triggerGameOver() {
        guard !isGameOver else { return }
        isGameOver = true
        HapticManager.shared.ballsGameOver()
        
        motionManager.stopAccelerometerUpdates()
        
        ball.physicsBody?.isDynamic = false
        
        // Game over label
        let gameOverLabel = SKLabelNode(text: "GAME OVER")
        gameOverLabel.fontName = "AvenirNext-Bold"
        gameOverLabel.fontSize = 42
        gameOverLabel.fontColor = .red
        gameOverLabel.position = CGPoint(x: 0, y: 30)
        gameOverLabel.zPosition = 200
        cameraNode.addChild(gameOverLabel)
        
        let finalScoreLabel = SKLabelNode(text: "Score: \(score)")
        finalScoreLabel.fontName = "AvenirNext-Bold"
        finalScoreLabel.fontSize = 28
        finalScoreLabel.fontColor = .white
        finalScoreLabel.position = CGPoint(x: 0, y: -20)
        finalScoreLabel.zPosition = 200
        cameraNode.addChild(finalScoreLabel)
        
        // Callback after delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            self?.gameOverCallback?(self?.score ?? 0)
        }
    }
    
    override func willMove(from view: SKView) {
        motionManager?.stopAccelerometerUpdates()
    }
}

// MARK: - SpriteKit View Representable

struct BallsSpriteView: UIViewRepresentable {
    let size: CGSize
    let onGameOver: (Int) -> Void
    
    func makeUIView(context: Context) -> SKView {
        let skView = SKView()
        skView.ignoresSiblingOrder = true
        
        let scene = BallsGameScene(size: size)
        scene.scaleMode = .aspectFill
        scene.gameOverCallback = onGameOver
        skView.presentScene(scene)
        
        return skView
    }
    
    func updateUIView(_ uiView: SKView, context: Context) {}
}

// MARK: - SwiftUI Game View

struct BallsGameView: View {
    let gameMode: GameMode?
    let onGameFinished: ((Int) -> Void)?
    
    @Environment(\.dismiss) var dismiss
    @State private var score = 0
    @State private var isGameOver = false
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Game
                BallsSpriteView(size: geometry.size) { finalScore in
                    score = finalScore
                    isGameOver = true
                    
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        onGameFinished?(finalScore)
                    }
                }
                .ignoresSafeArea()
                
                // HUD overlay
                VStack {
                    Spacer()
                    
                    // Instructions
                    if !isGameOver {
                        Text("TILT to move • TAP to jump")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.white.opacity(0.7))
                            .padding(.bottom, 30)
                    }
                }
            }
        }
        .statusBar(hidden: true)
    }
}

// MARK: - Online Game Entry Point

struct BallsOnlineView: View {
    let gameMode: GameMode
    @EnvironmentObject var userManager: UserManager
    
    var body: some View {
        AsyncGameWrapper(gameType: "balls", gameMode: gameMode) { onFinished in
            BallsGameView(gameMode: gameMode, onGameFinished: onFinished)
        }
    }
}

// MARK: - Preview

#Preview {
    BallsGameView(gameMode: nil, onGameFinished: nil)
}
