//
//  FlappyFrenzyGame.swift
//  ArenaStake
//
//  PVP Flappy Bird-style Game - Tap to fly through pipes!
//

import SwiftUI

// MARK: - Bird State

enum BirdState {
    case idle
    case flying
    case falling
    case crashed
    
    var rotation: Double {
        switch self {
        case .idle: return 0
        case .flying: return -20
        case .falling: return 30
        case .crashed: return 90
        }
    }
}

// MARK: - Pipe Data

struct PipeGap: Identifiable {
    let id = UUID()
    var x: CGFloat
    var gapY: CGFloat  // Center of the gap
    let gapHeight: CGFloat
    var passed: Bool = false
}

// MARK: - Main Game View (Async - Play First, Match Later)

struct FlappyFrenzyGameView: View {
    let gameMode: GameMode?
    let onGameFinished: ((Int) -> Void)?
    
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var userManager: UserManager
    
    @State private var gamePhase: FlappyGamePhase = .countdown
    @State private var countdown = 3
    
    // Score
    @State private var myScore = 0
    
    init(gameMode: GameMode?, onGameFinished: ((Int) -> Void)? = nil) {
        self.gameMode = gameMode
        self.onGameFinished = onGameFinished
    }
    
    // Bird physics
    @State private var birdY: CGFloat = 0
    @State private var birdVelocity: CGFloat = 0
    @State private var birdState: BirdState = .idle
    @State private var isGameOver = false
    
    // Pipes
    @State private var pipes: [PipeGap] = []
    @State private var pipeSpeed: CGFloat = 3.0
    
    // Wing animation
    @State private var wingFrame = 0
    
    // Timers
    let gameTimer = Timer.publish(every: 0.016, on: .main, in: .common).autoconnect()
    let countdownTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    let wingTimer = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()
    
    // Physics constants
    let gravity: CGFloat = 0.6
    let flapStrength: CGFloat = -10
    let maxFallSpeed: CGFloat = 12
    let pipeWidth: CGFloat = 60
    let gapSize: CGFloat = 180
    let pipeSpacing: CGFloat = 280
    
    enum FlappyGamePhase {
        case countdown
        case playing
        case crashed
        case finished
    }
    
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Background
                FlappySkyBackground()
                
                VStack(spacing: 0) {
                    // Header
                    gameHeader
                    
                    // Game area
                    FlappyGameArea(
                        geometry: geometry,
                        birdY: birdY,
                        birdState: birdState,
                        wingFrame: wingFrame,
                        pipes: pipes,
                        pipeWidth: pipeWidth,
                        gapSize: gapSize,
                        score: myScore,
                        playerNumber: 1,
                        isGameOver: isGameOver,
                        onTap: { flap() }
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
        .onReceive(wingTimer) { _ in
            if birdState == .flying || birdState == .idle {
                wingFrame = (wingFrame + 1) % 2
            }
        }
    }
    
    // MARK: - Setup
    
    private func setupGame() {
        pipes = generateInitialPipes()
    }
    
    private func generateInitialPipes() -> [PipeGap] {
        var newPipes: [PipeGap] = []
        for i in 0..<4 {
            let x = 400 + CGFloat(i) * pipeSpacing
            let gapY = CGFloat.random(in: -100...100)
            newPipes.append(PipeGap(x: x, gapY: gapY, gapHeight: gapSize))
        }
        return newPipes
    }
    
    
    // MARK: - Game Header
    
    private var gameHeader: some View {
        ZStack {
            // Centered title
            Text("FLAPPY FRENZY")
                .font(.system(size: 14, weight: .black))
                .foregroundColor(.white)
                .shadow(color: .black.opacity(0.5), radius: 2)
            
            // Dismiss button on left
            HStack {
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark")
                        .font(.body)
                        .foregroundColor(.white)
                        .padding(10)
                        .background(Circle().fill(Color.black.opacity(0.4)))
                }
                Spacer()
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .frame(maxWidth: .infinity)
        .frame(height: 60)
    }
    
    // MARK: - Countdown Overlay
    
    private var countdownOverlay: some View {
        GeometryReader { geo in
            ZStack {
                Color.black.opacity(0.7).ignoresSafeArea()
                
                VStack(spacing: 16) {
                    Text("GET READY!")
                        .font(.system(size: 28, weight: .black))
                        .foregroundColor(.green)
                    
                    Text("\(countdown)")
                        .font(.system(size: 80, weight: .black))
                        .foregroundColor(.white)
                        .shadow(color: .green, radius: 20)
                    
                    Text("TAP TO FLY")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                }
                .frame(width: geo.size.width, height: geo.size.height, alignment: .center)
                .offset(x: -110)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }
    
    
    // MARK: - Game Over Overlay
    
    private var gameOverOverlay: some View {
        GeometryReader { geo in
            ZStack {
                Color.black.opacity(0.9).ignoresSafeArea()
                
                VStack(spacing: 24) {
                    Text("GAME OVER")
                        .font(.system(size: 32, weight: .black))
                        .foregroundColor(.white)
                    
                    // Score display
                    VStack(spacing: 8) {
                        Text("YOUR SCORE")
                            .font(.caption.weight(.bold))
                            .foregroundColor(.gray)
                        Text("\(myScore)")
                            .font(.system(size: 64, weight: .black, design: .monospaced))
                            .foregroundColor(.green)
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.white.opacity(0.1))
                    )
                    
                    Text("Your score will be matched against another player")
                        .font(.caption)
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                .frame(width: geo.size.width, height: geo.size.height, alignment: .center)
                .offset(x: -110)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .onAppear {
            // Call the callback to submit score
            print("DEBUG FlappyFrenzy: gameOverOverlay appeared, calling onGameFinished with score \(myScore)")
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
                birdState = .idle
            }
        }
    }
    
    private func flap() {
        guard !isGameOver && gamePhase == .playing else { return }
        
        birdVelocity = flapStrength
        birdState = .flying
        HapticManager.shared.flappyFlap()
    }
    
    private func updateGame() {
        guard !isGameOver else { return }
        
        // Apply gravity
        birdVelocity += gravity
        birdVelocity = min(birdVelocity, maxFallSpeed)
        birdY += birdVelocity
        
        // Update bird state based on velocity
        if birdVelocity < -2 {
            birdState = .flying
        } else if birdVelocity > 2 {
            birdState = .falling
        }
        
        // Move pipes
        for i in 0..<pipes.count {
            pipes[i].x -= pipeSpeed
            
            // Check if bird passed pipe
            if !pipes[i].passed && pipes[i].x < 50 {
                pipes[i].passed = true
                myScore += 1
                HapticManager.shared.flappyScore()
                
                // Speed up every 5 points
                if myScore % 5 == 0 {
                    pipeSpeed = min(pipeSpeed + 0.3, 8.0)
                }
            }
            
            // Reset pipe when off screen
            if pipes[i].x < -pipeWidth {
                let maxX = pipes.map { $0.x }.max() ?? 400
                pipes[i].x = maxX + pipeSpacing
                pipes[i].gapY = CGFloat.random(in: -100...100)
                pipes[i].passed = false
            }
        }
        
        // Check collisions
        checkCollisions()
    }
    
    private func checkCollisions() {
        let birdX: CGFloat = 100
        
        // Check ground collision - bird hits the grass
        if birdY > 250 {
            gameOver()
            return
        }
        
        // Check pipe collisions
        for pipe in pipes {
            // Only check when bird is actually inside the pipe column
            let pipeLeft = pipe.x - pipeWidth / 2 + 15
            let pipeRight = pipe.x + pipeWidth / 2 - 15
            
            guard birdX > pipeLeft && birdX < pipeRight else { continue }
            
            // Top pipe bottom edge (where it ends) - with small buffer
            let topPipeBottom = pipe.gapY - gapSize / 2 + 20
            
            // Bottom pipe top edge (where it starts) - with large buffer for forgiveness
            let bottomPipeTop = pipe.gapY + gapSize / 2 - 50
            
            // Hit top pipe if bird is above the gap opening
            let hitsTopPipe = birdY < topPipeBottom
            
            // Hit bottom pipe only if bird is clearly below the gap AND low on screen
            let hitsBottomPipe = birdY > bottomPipeTop && birdY > 100
            
            if hitsTopPipe || hitsBottomPipe {
                gameOver()
                return
            }
        }
    }
    
    private func gameOver() {
        isGameOver = true
        birdState = .crashed
        gamePhase = .crashed
        HapticManager.shared.flappyCrash()
        
        // Transition to finished state after brief delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            gamePhase = .finished
        }
    }
    
}

// MARK: - Online Game Entry Point (Async - Play First, Match Later)

struct FlappyFrenzyOnlineView: View {
    let gameMode: GameMode
    @EnvironmentObject var userManager: UserManager
    
    var body: some View {
        AsyncGameWrapper(gameType: "flappy_frenzy", gameMode: gameMode) { onFinished in
            FlappyFrenzyGameView(gameMode: gameMode, onGameFinished: onFinished)
        }
    }
}

// MARK: - Flappy Game Area

struct FlappyGameArea: View {
    let geometry: GeometryProxy
    let birdY: CGFloat
    let birdState: BirdState
    let wingFrame: Int
    let pipes: [PipeGap]
    let pipeWidth: CGFloat
    let gapSize: CGFloat
    let score: Int
    let playerNumber: Int
    let isGameOver: Bool
    let onTap: () -> Void
    
    var body: some View {
        ZStack {
            // Ground
            VStack {
                Spacer()
                FlappyGround(isMoving: !isGameOver)
                    .frame(height: 80)
            }
            
            // Pipes
            ForEach(pipes) { pipe in
                FlappyPipe(
                    gapY: pipe.gapY,
                    gapHeight: gapSize,
                    pipeWidth: pipeWidth,
                    screenHeight: geometry.size.height
                )
                .position(x: pipe.x, y: geometry.size.height / 2)
            }
            
            // Bird
            FlappyBird(state: birdState, wingFrame: wingFrame, playerNumber: playerNumber)
                .position(x: 100, y: geometry.size.height / 2 + birdY)
            
            // Score display (centered at top)
            VStack {
                Text("\(score)")
                    .font(.system(size: 56, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .shadow(color: .black, radius: 4, x: 2, y: 2)
                    .padding(.top, 20)
                
                Spacer()
            }
            .frame(maxWidth: .infinity)
            
            // Crashed indicator (centered)
            if isGameOver {
                VStack {
                    Text("CRASHED!")
                        .font(.system(size: 28, weight: .black))
                        .foregroundColor(.red)
                        .shadow(color: .red, radius: 15)
                    
                    Text("Score: \(score)")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .offset(x: -110)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            onTap()
        }
        .clipped()
    }
}

// MARK: - Flappy Bird Character

struct FlappyBird: View {
    let state: BirdState
    let wingFrame: Int
    let playerNumber: Int
    
    private var birdColor: Color {
        playerNumber == 1 ? Color.yellow : Color.orange
    }
    
    var body: some View {
        Canvas { ctx, size in
            let p: CGFloat = 3.0  // Pixel size
            let ox = size.width / 2 - 18
            let oy = size.height / 2 - 15
            
            func px(_ x: Int, _ y: Int, _ color: Color = birdColor) {
                ctx.fill(Path(CGRect(x: ox + CGFloat(x) * p, y: oy + CGFloat(y) * p, width: p, height: p)), with: .color(color))
            }
            
            // Body (round bird shape)
            // Row 0-1: Top of head
            for x in 3...8 { px(x, 0) }
            for x in 2...9 { px(x, 1) }
            
            // Row 2-5: Main body
            for x in 1...10 { px(x, 2) }
            for x in 1...11 { px(x, 3) }
            for x in 1...11 { px(x, 4) }
            for x in 1...10 { px(x, 5) }
            
            // Row 6-7: Bottom
            for x in 2...9 { px(x, 6) }
            for x in 3...8 { px(x, 7) }
            
            // Eye (white background)
            px(7, 2, .white)
            px(8, 2, .white)
            px(7, 3, .white)
            px(8, 3, .white)
            
            // Pupil
            px(8, 3, .black)
            
            // Beak (orange/red)
            let beakColor = Color.orange
            px(10, 3, beakColor)
            px(11, 3, beakColor)
            px(12, 3, beakColor)
            px(10, 4, beakColor)
            px(11, 4, beakColor)
            
            // Wing
            let wingColor = birdColor.opacity(0.7)
            if wingFrame == 0 {
                // Wing up
                px(3, 3, wingColor)
                px(4, 3, wingColor)
                px(5, 3, wingColor)
                px(3, 2, wingColor)
                px(4, 2, wingColor)
            } else {
                // Wing down
                px(3, 4, wingColor)
                px(4, 4, wingColor)
                px(5, 4, wingColor)
                px(3, 5, wingColor)
                px(4, 5, wingColor)
            }
            
            // Tail
            px(0, 3, birdColor.opacity(0.8))
            px(0, 4, birdColor.opacity(0.8))
        }
        .frame(width: 50, height: 40)
        .rotationEffect(.degrees(state.rotation))
    }
}

// MARK: - Flappy Pipe

struct FlappyPipe: View {
    let gapY: CGFloat
    let gapHeight: CGFloat
    let pipeWidth: CGFloat
    let screenHeight: CGFloat
    
    private let pipeColor = Color(red: 0.3, green: 0.7, blue: 0.3)
    private let pipeHighlight = Color(red: 0.4, green: 0.85, blue: 0.4)
    private let pipeShadow = Color(red: 0.2, green: 0.5, blue: 0.2)
    
    var body: some View {
        ZStack {
            // Top pipe
            VStack(spacing: 0) {
                // Pipe body
                ZStack {
                    Rectangle()
                        .fill(pipeColor)
                    
                    // Highlight
                    HStack(spacing: 0) {
                        Rectangle()
                            .fill(pipeHighlight)
                            .frame(width: 8)
                        Spacer()
                        Rectangle()
                            .fill(pipeShadow)
                            .frame(width: 8)
                    }
                }
                .frame(width: pipeWidth - 10, height: screenHeight / 2 + gapY - gapHeight / 2 - 30)
                
                // Pipe cap
                ZStack {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(pipeColor)
                    
                    HStack(spacing: 0) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(pipeHighlight)
                            .frame(width: 8)
                        Spacer()
                        RoundedRectangle(cornerRadius: 4)
                            .fill(pipeShadow)
                            .frame(width: 8)
                    }
                }
                .frame(width: pipeWidth, height: 30)
                
                Spacer()
            }
            
            // Bottom pipe
            VStack(spacing: 0) {
                Spacer()
                
                // Pipe cap
                ZStack {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(pipeColor)
                    
                    HStack(spacing: 0) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(pipeHighlight)
                            .frame(width: 8)
                        Spacer()
                        RoundedRectangle(cornerRadius: 4)
                            .fill(pipeShadow)
                            .frame(width: 8)
                    }
                }
                .frame(width: pipeWidth, height: 30)
                
                // Pipe body
                ZStack {
                    Rectangle()
                        .fill(pipeColor)
                    
                    HStack(spacing: 0) {
                        Rectangle()
                            .fill(pipeHighlight)
                            .frame(width: 8)
                        Spacer()
                        Rectangle()
                            .fill(pipeShadow)
                            .frame(width: 8)
                    }
                }
                .frame(width: pipeWidth - 10, height: screenHeight / 2 - gapY - gapHeight / 2 - 110)
            }
        }
        .frame(width: pipeWidth, height: screenHeight)
    }
}

// MARK: - Flappy Ground

struct FlappyGround: View {
    let isMoving: Bool
    @State private var offset: CGFloat = 0
    
    private let groundColor = Color(red: 0.85, green: 0.75, blue: 0.5)
    private let grassColor = Color(red: 0.4, green: 0.7, blue: 0.3)
    
    var body: some View {
        ZStack(alignment: .top) {
            // Dirt
            Rectangle()
                .fill(groundColor)
            
            // Grass strip on top
            Rectangle()
                .fill(grassColor)
                .frame(height: 20)
            
            // Grass detail
            HStack(spacing: 0) {
                ForEach(0..<40, id: \.self) { i in
                    VStack(spacing: 0) {
                        // Grass blades
                        HStack(spacing: 2) {
                            ForEach(0..<3, id: \.self) { _ in
                                Rectangle()
                                    .fill(Color(red: 0.3, green: 0.6, blue: 0.25))
                                    .frame(width: 2, height: CGFloat.random(in: 5...12))
                            }
                        }
                        Spacer()
                    }
                    .frame(width: 15)
                }
            }
            .offset(x: isMoving ? offset : 0)
        }
        .onAppear {
            if isMoving {
                withAnimation(.linear(duration: 0.5).repeatForever(autoreverses: false)) {
                    offset = -30
                }
            }
        }
        .clipped()
    }
}

// MARK: - Flappy Sky Background

struct FlappySkyBackground: View {
    var body: some View {
        ZStack {
            // Sky gradient
            LinearGradient(
                colors: [
                    Color(red: 0.4, green: 0.7, blue: 0.95),
                    Color(red: 0.5, green: 0.8, blue: 1.0),
                    Color(red: 0.6, green: 0.85, blue: 1.0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            
            // Clouds
            FlappyClouds()
        }
        .ignoresSafeArea()
    }
}

struct FlappyClouds: View {
    var body: some View {
        ZStack {
            ForEach(0..<8, id: \.self) { i in
                FlappyCloud(size: CGFloat.random(in: 60...120))
                    .position(
                        x: CGFloat((i * 97 + 30) % Int(UIScreen.main.bounds.width)),
                        y: CGFloat.random(in: 50...250)
                    )
                    .opacity(Double.random(in: 0.6...0.9))
            }
        }
    }
}

struct FlappyCloud: View {
    let size: CGFloat
    
    var body: some View {
        ZStack {
            // Cloud puffs
            Ellipse()
                .fill(Color.white)
                .frame(width: size, height: size * 0.6)
            
            Ellipse()
                .fill(Color.white)
                .frame(width: size * 0.7, height: size * 0.5)
                .offset(x: -size * 0.3, y: size * 0.1)
            
            Ellipse()
                .fill(Color.white)
                .frame(width: size * 0.6, height: size * 0.4)
                .offset(x: size * 0.3, y: size * 0.15)
            
            Ellipse()
                .fill(Color.white)
                .frame(width: size * 0.5, height: size * 0.35)
                .offset(x: size * 0.1, y: -size * 0.15)
        }
    }
}

// MARK: - Preview

#Preview {
    FlappyFrenzyGameView(gameMode: nil)
        .environmentObject(UserManager())
}
