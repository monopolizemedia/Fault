//
//  DinoDashGame.swift
//  FAULT
//
//  PVP Dinosaur Runner Game - Based on Chrome's No Internet Game
//

import SwiftUI

// MARK: - Game State

enum RunnerState: Int, CaseIterable {
    case idle
    case running
    case jumping
    case gameOver
    
    var imageName: String {
        switch self {
        case .idle: return "figure.stand"
        case .running: return "figure.run"
        case .jumping: return "figure.jump"
        case .gameOver: return "figure.fall"
        }
    }
}

// MARK: - Obstacle Types

enum ObstacleType: CaseIterable {
    case small
    case medium
    case large
    case double
    
    var width: CGFloat {
        switch self {
        case .small: return 20
        case .medium: return 30
        case .large: return 40
        case .double: return 50
        }
    }
    
    var height: CGFloat {
        switch self {
        case .small: return 30
        case .medium: return 40
        case .large: return 50
        case .double: return 45
        }
    }
}

// MARK: - Main PVP Game View (Turn-Based)

struct DinoDashGameView: View {
    let gameMode: GameMode?
    let onGameFinished: ((Int) -> Void)?
    
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var userManager: UserManager
    
    @State private var gamePhase: GamePhase = .countdown
    @State private var countdown = 3
    
    // Score
    @State private var myScore = 0
    
    init(gameMode: GameMode?, onGameFinished: ((Int) -> Void)? = nil) {
        self.gameMode = gameMode
        self.onGameFinished = onGameFinished
    }
    
    // Current player state
    @State private var playerPosY: CGFloat = 0
    @State private var playerState: RunnerState = .running
    @State private var isJumping = false
    @State private var isGameOver = false
    
    // Game state
    @State private var gameSpeed: Double = 4.5
    @State private var lastSpeedMilestone: Int = 0  // Track last 100-point milestone
    @State private var obstaclePositions: [CGFloat] = [600, 1000, 1400, 1800]
    @State private var obstacleTypes: [ObstacleType] = []
    
    let gameTimer = Timer.publish(every: 0.016, on: .main, in: .common).autoconnect()
    let countdownTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    enum GamePhase {
        case countdown
        case playing
        case crashed
        case finished
    }
    
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Background
                Color.black.ignoresSafeArea()
                SpaceRunnerBackground()
                
                VStack(spacing: 0) {
                    // Header with scores
                    gameHeader
                    
                    // Full screen game area
                    FullScreenGameArea(
                        playerNumber: 1,
                        score: myScore,
                        runnerPosY: $playerPosY,
                        runnerState: $playerState,
                        isJumping: $isJumping,
                        isGameOver: isGameOver,
                        obstaclePositions: $obstaclePositions,
                        obstacleTypes: obstacleTypes,
                        onTap: { playerJump() },
                        geometry: geometry
                    )
                }
                
                // Countdown overlay
                if gamePhase == .countdown {
                    countdownOverlay
                }
                
                // Final results
                if gamePhase == .finished {
                    gameOverOverlay
                }
            }
        }
        .onAppear {
            setupGame()
        }
        .onReceive(countdownTimer) { _ in
            handleCountdown()
        }
        .onReceive(gameTimer) { _ in
            if gamePhase == .playing {
                updateGame()
            }
        }
    }
    
    // MARK: - Setup
    
    private func setupGame() {
        obstacleTypes = (0..<4).map { _ in ObstacleType.allCases.randomElement()! }
    }
    
    
    // MARK: - Game Header
    
    private var gameHeader: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "xmark")
                    .font(.title2)
                    .foregroundColor(.white)
                    .padding(12)
                    .background(Circle().fill(Color.white.opacity(0.2)))
            }
            
            Spacer()
            
            Text("DINO DASH")
                .font(.system(size: 20, weight: .black))
                .foregroundColor(.white)
            
            Spacer()
            
            // Score display
            Text("\(myScore)")
                .font(.system(size: 24, weight: .black, design: .monospaced))
                .foregroundColor(.green)
                .padding(10)
                .background(Circle().fill(Color.white.opacity(0.15)))
        }
        .padding(.horizontal)
        .padding(.top, 8)
        .frame(height: 70)
    }
    
    // MARK: - Countdown Overlay
    
    private var countdownOverlay: some View {
        ZStack {
            Color.black.opacity(0.7).ignoresSafeArea()
            
            VStack(spacing: 20) {
                Text("GET READY!")
                    .font(.system(size: 28, weight: .black))
                    .foregroundColor(.green)
                
                Text("\(countdown)")
                    .font(.system(size: 120, weight: .black))
                    .foregroundColor(.white)
                    .shadow(color: .green, radius: 20)
                
                Text("TAP TO JUMP")
                    .font(.headline)
                    .foregroundColor(.gray)
            }
        }
    }
    
    // MARK: - Game Over Overlay
    
    private var gameOverOverlay: some View {
        ZStack {
            Color.black.opacity(0.9).ignoresSafeArea()
            
            VStack(spacing: 24) {
                Text("GAME OVER")
                    .font(.system(size: 32, weight: .black))
                    .foregroundColor(.white)
                
                VStack(spacing: 8) {
                    Text("YOUR SCORE")
                        .font(.caption.weight(.bold))
                        .foregroundColor(.gray)
                    Text("\(myScore)")
                        .font(.system(size: 64, weight: .black, design: .monospaced))
                        .foregroundColor(.green)
                }
                .padding(24)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(Color.white.opacity(0.1))
                )
                
                Text("Your score will be matched against another player")
                    .font(.caption)
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
            }
        }
        .onAppear {
            // Call the callback to submit score
            onGameFinished?(myScore)
        }
    }
    
    // MARK: - Game Logic
    
    private func handleCountdown() {
        if gamePhase == .countdown {
            if countdown > 1 {
                countdown -= 1
            } else {
                gamePhase = .playing
            }
        }
    }
    
    private func playerJump() {
        guard !isJumping && !isGameOver && gamePhase == .playing else { return }
        
        isJumping = true
        playerState = .jumping
        HapticManager.shared.dinoJump()
        
        withAnimation(.easeOut(duration: 0.3)) {
            playerPosY = -100
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            withAnimation(.easeIn(duration: 0.3)) {
                playerPosY = 0
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                isJumping = false
                if !isGameOver {
                    playerState = .running
                    HapticManager.shared.dinoLand()
                }
            }
        }
    }
    
    private func updateGame() {
        // Move obstacles
        for i in 0..<obstaclePositions.count {
            obstaclePositions[i] -= gameSpeed
            
            // Reset obstacle when off screen
            if obstaclePositions[i] < -80 {
                let maxPos = obstaclePositions.max() ?? 400
                obstaclePositions[i] = maxPos + CGFloat.random(in: 350...550)
                if i < obstacleTypes.count {
                    obstacleTypes[i] = ObstacleType.allCases.randomElement()!
                }
                
                // Add score when passing obstacle
                myScore += Int.random(in: 10...20)
                HapticManager.shared.dinoScore()
            }
        }
        
        // Check collision ONLY if not already game over
        if !isGameOver {
            for i in 0..<obstaclePositions.count {
                guard i < obstacleTypes.count else { continue }
                
                let cactusX = obstaclePositions[i]
                
                // Tighter collision - only the core of each object
                // Dino core is centered at x=100, only 8 pixels wide
                let dinoLeft: CGFloat = 96
                let dinoRight: CGFloat = 104
                
                // Cactus core - use only 1/3 of actual width for forgiving collision
                let cactusHalfWidth = obstacleTypes[i].width / 6
                let cactusLeft = cactusX - cactusHalfWidth
                let cactusRight = cactusX + cactusHalfWidth
                
                // Check if cactus core overlaps dino core
                let isOverlapping = cactusRight > dinoLeft && cactusLeft < dinoRight
                
                // Safe if jumping - any negative Y means in the air
                let isInAir = playerPosY < 0
                
                // Die if cactus overlaps dino AND dino is on the ground
                if isOverlapping && !isInAir {
                    isGameOver = true
                    playerState = .gameOver
                    gamePhase = .crashed
                    HapticManager.shared.dinoCrash()
                    
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                        gamePhase = .finished
                    }
                    break
                }
            }
        }
        
        // Speed up every 100 points
        let currentMilestone = myScore / 100
        if currentMilestone > lastSpeedMilestone {
            lastSpeedMilestone = currentMilestone
            gameSpeed = min(gameSpeed + 0.3, 12.0)
        }
    }
}

// MARK: - Full Screen Game Area (Turn-Based)

struct FullScreenGameArea: View {
    let playerNumber: Int
    let score: Int
    @Binding var runnerPosY: CGFloat
    @Binding var runnerState: RunnerState
    @Binding var isJumping: Bool
    let isGameOver: Bool
    @Binding var obstaclePositions: [CGFloat]
    let obstacleTypes: [ObstacleType]
    let onTap: () -> Void
    let geometry: GeometryProxy
    
    private var groundY: CGFloat {
        geometry.size.height / 2 + 40  // Center of screen
    }
    
    var body: some View {
        ZStack {
            // Scrolling ground in center
            ScrollingGround(isGameOver: isGameOver)
                .frame(height: 60)
                .position(x: geometry.size.width / 2, y: groundY)
            
            // Obstacles on the ground
            ForEach(0..<obstaclePositions.count, id: \.self) { i in
                if i < obstacleTypes.count {
                    ObstacleShape(type: obstacleTypes[i])
                        .position(x: obstaclePositions[i], y: groundY - 35)
                }
            }
            
            // T-Rex runner positioned on the ground (centered)
            RunnerCharacter(state: runnerState, playerNumber: playerNumber)
                .position(x: 100, y: groundY - 50 + runnerPosY)
            
            // Score display at top right
            VStack {
                HStack {
                    Spacer()
                    
                    Text("\(String(format: "%05d", score))")
                        .font(.system(size: 32, weight: .black, design: .monospaced))
                        .foregroundColor(.white.opacity(0.9))
                        .shadow(color: .black, radius: 2)
                }
                .padding(.horizontal, 24)
                .padding(.top, 20)
                
                Spacer()
            }
            
            // Crashed indicator
            if isGameOver {
                VStack {
                    Text("CRASHED!")
                        .font(.system(size: 36, weight: .black))
                        .foregroundColor(.red)
                        .shadow(color: .red, radius: 15)
                    
                    Text("Score: \(score)")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.white)
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            onTap()
        }
        .clipped()
    }
}

// MARK: - Runner Character (Pixel Dinosaur)

struct RunnerCharacter: View {
    let state: RunnerState
    let playerNumber: Int
    
    @State private var legFrame = 0
    let runTimer = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()
    
    private let dinoGreen = Color(red: 0.2, green: 0.75, blue: 0.3)
    
    var body: some View {
        PixelDino(legFrame: legFrame, isJumping: state == .jumping, isDead: state == .gameOver, color: dinoGreen)
            .onReceive(runTimer) { _ in
                if state == .running { legFrame = (legFrame + 1) % 2 }
            }
    }
}

struct PixelDino: View {
    let legFrame: Int
    let isJumping: Bool
    let isDead: Bool
    let color: Color
    
    var body: some View {
        Canvas { ctx, size in
            let p: CGFloat = 3.5  // Bigger pixels
            let ox = size.width / 2 - 30
            let oy = size.height / 2 - 30
            
            func px(_ x: Int, _ y: Int) {
                ctx.fill(Path(CGRect(x: ox + CGFloat(x) * p, y: oy + CGFloat(y) * p, width: p, height: p)), with: .color(color))
            }
            func dark(_ x: Int, _ y: Int) {
                ctx.fill(Path(CGRect(x: ox + CGFloat(x) * p, y: oy + CGFloat(y) * p, width: p, height: p)), with: .color(.black))
            }
            
            // ===== T-REX HEAD (top, boxy like Chrome dino) =====
            // Top of head
            for x in 8...16 { px(x, 0) }
            for x in 7...17 { px(x, 1) }
            for x in 7...17 { px(x, 2) }
            for x in 7...17 { px(x, 3) }
            
            // Eye
            if isDead {
                dark(14, 1); dark(15, 2)  // X eye when dead
                dark(15, 1); dark(14, 2)
            } else {
                dark(14, 2); dark(15, 2)  // Normal eye
            }
            
            // Mouth/jaw area
            for x in 10...17 { px(x, 4) }
            for x in 13...17 { px(x, 5) }
            
            // ===== NECK =====
            for x in 5...9 { px(x, 4) }
            for x in 4...8 { px(x, 5) }
            
            // ===== BODY (thick, muscular) =====
            for x in 3...9 { px(x, 6) }
            for x in 2...10 { px(x, 7) }
            for x in 1...10 { px(x, 8) }
            for x in 1...9 { px(x, 9) }
            for x in 2...8 { px(x, 10) }
            for x in 3...7 { px(x, 11) }
            
            // ===== TINY ARMS =====
            px(9, 7); px(10, 7)
            px(10, 8); px(11, 8)
            
            // ===== TAIL (long, thick, tapering) =====
            px(1, 7); px(0, 7)
            px(0, 6); px(-1, 6)
            px(-1, 5); px(-2, 5)
            px(-2, 4); px(-3, 4)
            px(-3, 3); px(-4, 3)
            px(-4, 2)
            
            // ===== LEGS =====
            if isJumping {
                // Legs tucked when jumping
                for x in 4...5 { px(x, 12) }
                for x in 6...7 { px(x, 12) }
            } else if legFrame == 0 {
                // Left leg forward, right back
                px(4, 12); px(4, 13); px(4, 14); px(3, 14); px(5, 14)
                px(6, 12); px(7, 12)
            } else {
                // Right leg forward, left back
                px(4, 12); px(5, 12)
                px(6, 12); px(6, 13); px(6, 14); px(5, 14); px(7, 14)
            }
        }
        .frame(width: 90, height: 75)
    }
}

// MARK: - Obstacle Shape (Pixel Cactus)

struct ObstacleShape: View {
    let type: ObstacleType
    private let cactusColor = Color(red: 0.4, green: 0.6, blue: 0.35)
    
    var body: some View {
        Canvas { ctx, size in
            let p: CGFloat = 3.5  // Bigger pixels to match T-Rex
            let ox = size.width / 2 - 15
            let oy = size.height - 8
            
            func px(_ x: Int, _ y: Int) {
                ctx.fill(Path(CGRect(x: ox + CGFloat(x) * p, y: oy - CGFloat(y) * p, width: p, height: p)), with: .color(cactusColor))
            }
            
            switch type {
            case .small:
                // Small cactus
                for y in 0...10 { px(2, y); px(3, y) }
                px(0, 5); px(1, 5); px(1, 6); px(1, 7)
                px(4, 4); px(5, 4); px(5, 5); px(5, 6)
            case .medium:
                // Medium cactus
                for y in 0...13 { px(3, y); px(4, y) }
                px(0, 6); px(1, 6); px(1, 7); px(2, 7); px(2, 8)
                px(5, 5); px(6, 5); px(6, 6); px(7, 6)
            case .large:
                // Tall cactus
                for y in 0...16 { px(3, y); px(4, y) }
                px(0, 9); px(1, 9); px(1, 10); px(2, 10); px(2, 11)
                px(5, 6); px(6, 6); px(6, 7); px(7, 7)
                px(0, 5); px(1, 5); px(1, 6)
            case .double:
                // Two cacti cluster
                for y in 0...12 { px(1, y); px(2, y) }
                px(0, 6); px(3, 5)
                for y in 0...14 { px(6, y); px(7, y) }
                px(5, 7); px(8, 6)
            }
        }
        .frame(width: type.width + 25, height: type.height + 20)
    }
}

// MARK: - Scrolling Ground

struct ScrollingGround: View {
    let isGameOver: Bool
    @State private var offset: CGFloat = 0
    private let groundColor = Color(white: 0.4)
    
    var body: some View {
        GeometryReader { geometry in
            VStack {
                Spacer()
                
                ZStack {
                    // Ground line (like Chrome dino)
                    Rectangle()
                        .fill(groundColor)
                        .frame(height: 2)
                    
                    // Ground texture - small pebbles/bumps
                    HStack(spacing: 0) {
                        ForEach(0..<50, id: \.self) { i in
                            HStack(spacing: CGFloat.random(in: 8...25)) {
                                Rectangle()
                                    .fill(groundColor.opacity(0.6))
                                    .frame(width: CGFloat.random(in: 1...4), height: 1)
                                Rectangle()
                                    .fill(groundColor.opacity(0.4))
                                    .frame(width: CGFloat.random(in: 2...6), height: 1)
                            }
                        }
                    }
                    .offset(x: isGameOver ? 0 : offset, y: 4)
                }
                .padding(.bottom, 25)
            }
        }
        .onAppear {
            if !isGameOver {
                withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) {
                    offset = -300
                }
            }
        }
    }
}

// MARK: - Space Runner Background (Beautiful Starry Night)

struct SpaceRunnerBackground: View {
    var body: some View {
        ZStack {
            // Deep space gradient
            LinearGradient(
                colors: [
                    Color(red: 0.02, green: 0.02, blue: 0.1),
                    Color(red: 0.04, green: 0.02, blue: 0.12),
                    Color(red: 0.02, green: 0.02, blue: 0.08),
                    Color.black
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            
            // Subtle nebula glow
            Circle()
                .fill(RadialGradient(colors: [Color.purple.opacity(0.12), .clear], center: .center, startRadius: 0, endRadius: 180))
                .frame(width: 360, height: 360)
                .position(x: 70, y: 100)
                .blur(radius: 40)
            
            Circle()
                .fill(RadialGradient(colors: [Color.blue.opacity(0.08), .clear], center: .center, startRadius: 0, endRadius: 140))
                .frame(width: 280, height: 280)
                .position(x: UIScreen.main.bounds.width - 50, y: 180)
                .blur(radius: 30)
            
            // Stars with twinkling
            GameStarField()
        }
        .ignoresSafeArea()
    }
}

struct GameStarField: View {
    var body: some View {
        ZStack {
            // Dim background stars
            ForEach(0..<60, id: \.self) { i in
                GameStar(
                    size: CGFloat((i % 3) + 1),
                    opacity: Double((i % 4) + 3) / 10.0,
                    twinkle: i % 5 == 0
                )
                .position(
                    x: CGFloat((i * 41) % Int(UIScreen.main.bounds.width)),
                    y: CGFloat((i * 67) % Int(UIScreen.main.bounds.height))
                )
            }
            
            // Bright stars with glow
            ForEach(0..<15, id: \.self) { i in
                BrightGameStar()
                    .position(
                        x: CGFloat((i * 73 + 20) % Int(UIScreen.main.bounds.width)),
                        y: CGFloat((i * 47 + 30) % Int(UIScreen.main.bounds.height))
                    )
            }
        }
    }
}

struct GameStar: View {
    let size: CGFloat
    let opacity: Double
    let twinkle: Bool
    @State private var currentOpacity: Double = 0.5
    
    var body: some View {
        Circle()
            .fill(Color.white)
            .frame(width: size, height: size)
            .opacity(twinkle ? currentOpacity : opacity)
            .onAppear {
                if twinkle {
                    withAnimation(.easeInOut(duration: Double.random(in: 1...2)).repeatForever(autoreverses: true)) {
                        currentOpacity = Double.random(in: 0.3...0.9)
                    }
                }
            }
    }
}

struct BrightGameStar: View {
    @State private var glow: CGFloat = 3
    
    var body: some View {
        ZStack {
            Circle()
                .fill(Color.white.opacity(0.3))
                .frame(width: 8, height: 8)
                .blur(radius: glow)
            Circle()
                .fill(Color.white)
                .frame(width: 2, height: 2)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: Double.random(in: 1.5...2.5)).repeatForever(autoreverses: true)) {
                glow = CGFloat.random(in: 2...5)
            }
        }
    }
}

// MARK: - Online Entry Point

struct DinoDashOnlineView: View {
    let gameMode: GameMode
    @EnvironmentObject var userManager: UserManager
    
    var body: some View {
        AsyncGameWrapper(gameType: "dino_dash", gameMode: gameMode) { onFinished in
            DinoDashGameView(gameMode: gameMode, onGameFinished: onFinished)
        }
    }
}

// MARK: - Preview

#Preview {
    DinoDashGameView(gameMode: nil)
        .environmentObject(UserManager())
}
