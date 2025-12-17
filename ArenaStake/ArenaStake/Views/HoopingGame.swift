//
//  HoopingGame.swift
//  ArenaStake
//
//  3D Basketball Game - Swipe to shoot hoops!
//

import SwiftUI

// MARK: - Main Game View

struct HoopingGameView: View {
    let gameMode: GameMode?
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var userManager: UserManager
    
    // Game phase
    @State private var phase: GamePhase = .p1Countdown
    @State private var countdown = 3
    @State private var player = 1
    
    // Scores
    @State private var p1Score = 0
    @State private var p2Score = 0
    @State private var streak = 0
    @State private var timeRemaining: Int = 45
    
    // Ball state
    @State private var ballX: CGFloat = 0
    @State private var ballY: CGFloat = 0
    @State private var ballZ: CGFloat = 0 // Depth: 0 = front, 1 = at hoop
    @State private var velX: CGFloat = 0
    @State private var velY: CGFloat = 0
    @State private var velZ: CGFloat = 0
    @State private var ballAngle: Double = 0
    @State private var shooting = false
    @State private var scored = false
    @State private var missed = false
    @State private var ballEnteredHoop = false  // Track if ball entered rim from above
    
    // Swipe state
    @State private var swipeStartTime: Date = Date()
    @State private var swipeStartY: CGFloat = 0
    @State private var swipeStartX: CGFloat = 0
    
    // Hoop position (normalized)
    @State private var hoopX: CGFloat = 0.5 // 0-1 horizontal position
    @State private var hoopMoving = false
    @State private var hoopDir: CGFloat = 1
    
    // Layout
    @State private var width: CGFloat = 0
    @State private var height: CGFloat = 0
    
    // Constants
    private let ballBaseSize: CGFloat = 100  // Larger starting size
    private let gravity: CGFloat = 0.0008  // Very light gravity
    private let hoopZ: CGFloat = 0.65 // Depth where hoop is
    
    private let timer = Timer.publish(every: 1.0/60.0, on: .main, in: .common).autoconnect()
    
    enum GamePhase {
        case p1Countdown, p1Playing, p1Done, p2Countdown, p2Playing, finished
    }
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Brick wall background
                BrickWallBackground()
                
                // 3D Court floor
                Court3D()
                
                // Ball BEHIND hoop when going through
                if ballGoingThroughHoop {
                    Ball3D(
                        screenX: ballScreenX,
                        screenY: ballScreenY,
                        size: ballSize,
                        angle: ballAngle,
                        opacity: missed ? 0.4 : 1.0
                    )
                }
                
                // Hoop with backboard and pole
                Hoop3D(hoopX: hoopX, width: width, height: height)
                
                // Ball IN FRONT of hoop when not going through
                if !ballGoingThroughHoop {
                    Ball3D(
                        screenX: ballScreenX,
                        screenY: ballScreenY,
                        size: ballSize,
                        angle: ballAngle,
                        opacity: missed ? 0.4 : 1.0
                    )
                }
                
                // Swipe hint when not shooting
                if !shooting && (phase == .p1Playing || phase == .p2Playing) {
                    VStack {
                        Spacer()
                        VStack(spacing: 4) {
                            Image(systemName: "chevron.up")
                                .font(.system(size: 24, weight: .bold))
                            Image(systemName: "chevron.up")
                                .font(.system(size: 24, weight: .bold))
                                .opacity(0.5)
                            Text("SWIPE UP")
                                .font(.system(size: 12, weight: .bold))
                        }
                        .foregroundColor(.white.opacity(0.6))
                        .padding(.bottom, 30)
                    }
                }
                
                // Scoreboard
                VStack {
                    Scoreboard(
                        p1Score: p1Score,
                        p2Score: p2Score,
                        currentPlayer: player,
                        timeRemaining: timeRemaining,
                        onClose: { dismiss() }
                    )
                    Spacer()
                }
                
                // Streak indicator
                if streak > 1 && !scored && !missed {
                    VStack {
                        Spacer()
                        Text("🔥 \(streak)x STREAK!")
                            .font(.system(size: 20, weight: .black))
                            .foregroundColor(.orange)
                            .shadow(color: .black, radius: 4)
                            .padding(.bottom, 200)
                    }
                }
                
                // Score feedback
                if scored {
                    VStack(spacing: 8) {
                        Text("SWISH!")
                            .font(.system(size: 42, weight: .black))
                            .foregroundColor(.green)
                        Text("+\(3 + max(0, streak - 1) * 2)")
                            .font(.system(size: 32, weight: .bold))
                            .foregroundColor(.yellow)
                    }
                    .shadow(color: .black, radius: 8)
                }
                
                if missed {
                    Text("MISS!")
                        .font(.system(size: 38, weight: .black))
                        .foregroundColor(.red)
                        .shadow(color: .black, radius: 8)
                }
                
                // Overlays
                if phase == .p1Countdown || phase == .p2Countdown {
                    countdownView
                }
                if phase == .p1Done {
                    p1DoneView
                }
                if phase == .finished {
                    finishedView
                }
            }
            .onAppear {
                width = geo.size.width
                height = geo.size.height
                resetBall()
            }
            .gesture(
                DragGesture(minimumDistance: 20)
                    .onChanged { v in
                        guard phase == .p1Playing || phase == .p2Playing else { return }
                        guard !shooting else { return }
                        
                        // Record swipe start
                        if swipeStartY == 0 {
                            swipeStartTime = Date()
                            swipeStartY = v.startLocation.y
                            swipeStartX = v.startLocation.x
                        }
                    }
                    .onEnded { v in
                        guard phase == .p1Playing || phase == .p2Playing else { return }
                        guard !shooting else { return }
                        
                        let dy = swipeStartY - v.location.y // Positive = swiped up
                        let dx = v.location.x - swipeStartX // Horizontal direction
                        let swipeTime = Date().timeIntervalSince(swipeStartTime)
                        
                        // Reset for next swipe
                        swipeStartY = 0
                        swipeStartX = 0
                        
                        // Only shoot if swiped upward
                        if dy > 30 {
                            // Speed based on swipe distance (clamped)
                            let power = min(dy / 100, 1.2)
                            
                            // Arc: ball rises slightly then falls DOWN through hoop
                            velZ = 0.018 + power * 0.004  // Forward toward hoop
                            velY = -0.012 * power  // Small upward start, gravity pulls down
                            velX = dx * 0.0001  // Minimal horizontal
                            
                            shooting = true
                            HapticManager.shared.hoopingShoot()
                        }
                    }
            )
        }
        .onReceive(timer) { _ in
            update()
        }
    }
    
    // MARK: - Ball Position Calculations
    
    // Convert 3D position to screen position
    private var ballScreenX: CGFloat {
        let perspectiveX = (ballX - 0.5) * (1 - ballZ * 0.6) + 0.5
        return perspectiveX * width
    }
    
    private var ballScreenY: CGFloat {
        // Map Z to screen position (forward movement)
        let baseY = height * 0.82 // Start position at bottom
        let hoopScreenY = height * 0.40 // Hoop position
        
        // Linear interpolation based on depth
        let depthY = baseY + (hoopScreenY - baseY) * (ballZ / hoopZ)
        
        // Add vertical offset from ballY (gravity effect) - NOT dampened by depth
        return depthY + ballY * height
    }
    
    private var ballSize: CGFloat {
        // Ball gets smaller as it goes toward the hoop (3D perspective)
        // At Z=0 (front): full size 100
        // At Z=hoopZ (at hoop): about 35% size = 35
        let progress = ballZ / hoopZ  // 0 to 1 as ball approaches hoop
        let scale = 1.0 - (progress * 0.65)  // Shrinks to 35% at hoop
        return max(ballBaseSize * scale, 30)  // Minimum size 30
    }
    
    // Check if ball is going through the hoop (should render behind rim/net)
    private var ballGoingThroughHoop: Bool {
        let atHoopDepth = ballZ >= hoopZ - 0.08 && ballZ <= hoopZ + 0.1
        let inHoopX = abs(ballX - hoopX) < 0.12
        let belowRim = ballY > -0.02  // At or below rim level
        
        return atHoopDepth && inHoopX && belowRim && shooting
    }
    
    // MARK: - Game Logic
    
    private func update() {
        if phase == .p1Countdown || phase == .p2Countdown { return }
        
        // Check if time ran out
        if timeRemaining <= 0 && (phase == .p1Playing || phase == .p2Playing) {
            if player == 1 {
                phase = .p1Done
            } else {
                phase = .finished
            }
            return
        }
        
        // Move hoop
        if hoopMoving && (phase == .p1Playing || phase == .p2Playing) && !shooting {
            hoopX += hoopDir * 0.003
            if hoopX < 0.25 || hoopX > 0.75 {
                hoopDir *= -1
            }
        }
        
        guard shooting else { return }
        
        // Physics - GRAVITY ALWAYS PULLS DOWN
        velY += gravity  // Always adds downward velocity
        
        ballX += velX
        ballY += velY
        ballZ += velZ
        ballAngle += velZ * 80
        
        // Check if ball is at hoop depth - MORE FORGIVING
        let atHoopDepth = ballZ >= hoopZ - 0.12 && ballZ <= hoopZ + 0.12
        let inHoopX = abs(ballX - hoopX) < 0.12  // More forgiving X tolerance
        
        // STEP 1: Ball enters the rim area (wider detection zone)
        if atHoopDepth && !ballEnteredHoop && !scored && !missed {
            // Ball is roughly at hoop level and within the hoop opening
            let inXZone = abs(ballX - hoopX) < 0.15
            let inYZone = ballY >= -0.05 && ballY <= 0.08
            
            if inXZone && inYZone {
                // Ball entered the hoop area!
                ballEnteredHoop = true
            }
        }
        
        // STEP 2: Ball passes through the net (below rim level) - SIMPLIFIED
        if ballEnteredHoop && !scored {
            // Ball just needs to continue falling through the general hoop area
            let stillInHoopX = abs(ballX - hoopX) < 0.18  // Very forgiving once entered
            
            if ballY > 0.05 && ballY < 0.30 && stillInHoopX && velY > 0 {
                // SCORED! Ball went through the net
                scored = true
                ballEnteredHoop = false
                streak += 1
                let points = 3 + max(0, streak - 1) * 2
                if player == 1 { p1Score += points } else { p2Score += points }
                HapticManager.shared.hoopingScore()
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                    nextShot()
                }
            }
            
            // Only reset if ball clearly missed (way off to side or fell too far)
            if abs(ballX - hoopX) > 0.25 || ballY > 0.35 {
                ballEnteredHoop = false
            }
        }
        
        // Backboard collision - bounce the ball
        if ballZ >= hoopZ - 0.08 && ballZ <= hoopZ + 0.05 {
            let hitBackboard = abs(ballX - hoopX) < 0.15 && ballY < -0.02 && ballY > -0.12
            
            if hitBackboard && !scored && !ballEnteredHoop {
                // Bounce off backboard toward hoop
                velY = abs(velY) * 0.5 + 0.008
                velZ *= 0.15
                ballZ = hoopZ - 0.06
                // Nudge ball toward center
                velX += (hoopX - ballX) * 0.05
                HapticManager.shared.hoopingRimHit()
            }
        }
        
        // Missed - ball fell past hoop
        if ballY > 0.25 && ballZ > hoopZ * 0.5 {
            if !scored && !missed {
                missed = true
                streak = 0
                HapticManager.shared.hoopingMiss()
            }
        }
        
        // Reset ball after miss
        if missed && (ballY > 0.35 || ballZ > hoopZ + 0.2) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                resetBall()
                shooting = false
                missed = false
            }
        }
        
        // Ball went off screen to the side = miss
        if ballX < -0.2 || ballX > 1.2 {
            if !scored && !missed {
                missed = true
                streak = 0
            }
        }
    }
    
    private func resetBall() {
        ballX = 0.5
        ballY = 0
        ballEnteredHoop = false
        ballZ = 0
        velX = 0
        velY = 0
        velZ = 0
        ballAngle = 0
        scored = false
        missed = false
    }
    
    private func nextShot() {
        hoopX = CGFloat.random(in: 0.3...0.7)
        hoopMoving = streak > 2
        resetBall()
        shooting = false
    }
    
    private func startPlayer2() {
        player = 2
        streak = 0
        timeRemaining = 45
        hoopX = 0.5
        hoopMoving = false
        resetBall()
        shooting = false
        countdown = 3
        phase = .p2Countdown
        startCountdown()
    }
    
    private func restart() {
        player = 1
        p1Score = 0
        p2Score = 0
        streak = 0
        timeRemaining = 45
        hoopX = 0.5
        hoopMoving = false
        resetBall()
        shooting = false
        countdown = 3
        phase = .p1Countdown
        startCountdown()
    }
    
    private func startCountdown() {
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { t in
            if countdown > 1 {
                countdown -= 1
            } else {
                t.invalidate()
                phase = player == 1 ? .p1Playing : .p2Playing
                startGameTimer()
            }
        }
    }
    
    private func startGameTimer() {
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { t in
            guard phase == .p1Playing || phase == .p2Playing else {
                t.invalidate()
                return
            }
            
            if timeRemaining > 0 {
                timeRemaining -= 1
            } else {
                t.invalidate()
            }
        }
    }
    
    // MARK: - Overlay Views
    
    private var countdownView: some View {
        ZStack {
            Color.black.opacity(0.8).ignoresSafeArea()
            VStack(spacing: 20) {
                Text("PLAYER \(player)")
                    .font(.system(size: 32, weight: .black))
                    .foregroundColor(player == 1 ? .orange : .cyan)
                
                Text("🏀")
                    .font(.system(size: 70))
                
                Text("\(countdown)")
                    .font(.system(size: 100, weight: .black))
                    .foregroundColor(.white)
                
                Text("Swipe up to shoot!")
                    .foregroundColor(.gray)
                
                if player == 2 {
                    Text("Beat \(p1Score) points!")
                        .font(.headline)
                        .foregroundColor(.yellow)
                }
            }
        }
        .onAppear { startCountdown() }
    }
    
    private var p1DoneView: some View {
        ZStack {
            Color.black.opacity(0.9).ignoresSafeArea()
            VStack(spacing: 20) {
                Text("PLAYER 1 DONE!")
                    .font(.system(size: 28, weight: .black))
                    .foregroundColor(.orange)
                
                Text("\(p1Score)")
                    .font(.system(size: 60, weight: .black))
                    .foregroundColor(.white)
                Text("points")
                    .foregroundColor(.gray)
                
                Button { startPlayer2() } label: {
                    Text("Player 2 Start")
                        .font(.headline)
                        .foregroundColor(.black)
                        .padding(.horizontal, 40)
                        .padding(.vertical, 16)
                        .background(Capsule().fill(Color.cyan))
                }
                .padding(.top, 20)
            }
        }
    }
    
    private var finishedView: some View {
        let winner = p1Score > p2Score ? 1 : (p2Score > p1Score ? 2 : 0)
        return ZStack {
            Color.black.opacity(0.95).ignoresSafeArea()
            VStack(spacing: 16) {
                if winner == 0 {
                    Text("TIE GAME!")
                        .font(.system(size: 32, weight: .black))
                        .foregroundColor(.yellow)
                } else {
                    Text("PLAYER \(winner) WINS!")
                        .font(.system(size: 32, weight: .black))
                        .foregroundColor(winner == 1 ? .orange : .cyan)
                }
                
                Text("🏆")
                    .font(.system(size: 60))
                
                HStack(spacing: 40) {
                    VStack {
                        Text("P1").foregroundColor(.orange)
                        Text("\(p1Score)")
                            .font(.system(size: 36, weight: .black))
                            .foregroundColor(winner == 1 ? .white : .gray)
                    }
                    Text("vs").foregroundColor(.gray)
                    VStack {
                        Text("P2").foregroundColor(.cyan)
                        Text("\(p2Score)")
                            .font(.system(size: 36, weight: .black))
                            .foregroundColor(winner == 2 ? .white : .gray)
                    }
                }
                
                HStack(spacing: 16) {
                    Button { restart() } label: {
                        Text("Play Again")
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding(.horizontal, 30)
                            .padding(.vertical, 14)
                            .background(Capsule().fill(Color.orange))
                    }
                    Button { dismiss() } label: {
                        Text("Exit")
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding(.horizontal, 30)
                            .padding(.vertical, 14)
                            .background(Capsule().stroke(Color.white, lineWidth: 2))
                    }
                }
                .padding(.top, 20)
            }
        }
    }
}

// MARK: - Brick Wall Background (3D Realistic)

struct BrickWallBackground: View {
    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Dark gradient base
                LinearGradient(
                    colors: [
                        Color(red: 0.15, green: 0.08, blue: 0.05),
                        Color(red: 0.25, green: 0.12, blue: 0.08)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                
                // Brick pattern
                Canvas { ctx, size in
                    let brickWidth: CGFloat = 55
                    let brickHeight: CGFloat = 26
                    let mortarWidth: CGFloat = 3
                    
                    var row = 0
                    var y: CGFloat = 0
                    
                    while y < size.height * 0.58 {
                        var x: CGFloat = row % 2 == 0 ? 0 : -brickWidth / 2
                        
                        while x < size.width + brickWidth {
                            // Mortar shadow (darker line)
                            let mortarRect = CGRect(x: x, y: y, width: brickWidth, height: brickHeight)
                            ctx.fill(Path(mortarRect), with: .color(Color(red: 0.2, green: 0.1, blue: 0.08)))
                            
                            // Brick color with variation
                            let seed = (x + y * 100).truncatingRemainder(dividingBy: 7)
                            let variation = (seed - 3.5) * 0.025
                            let brickColor = Color(
                                red: 0.58 + variation,
                                green: 0.26 + variation * 0.4,
                                blue: 0.18 + variation * 0.3
                            )
                            
                            let rect = CGRect(
                                x: x + mortarWidth / 2,
                                y: y + mortarWidth / 2,
                                width: brickWidth - mortarWidth,
                                height: brickHeight - mortarWidth
                            )
                            
                            // Brick base
                            ctx.fill(Path(roundedRect: rect, cornerRadius: 1), with: .color(brickColor))
                            
                            // Top highlight
                            let highlightRect = CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: 2)
                            ctx.fill(Path(highlightRect), with: .color(Color.white.opacity(0.12)))
                            
                            // Bottom shadow
                            let shadowRect = CGRect(x: rect.minX, y: rect.maxY - 2, width: rect.width, height: 2)
                            ctx.fill(Path(shadowRect), with: .color(Color.black.opacity(0.2)))
                            
                            // Left edge highlight
                            let leftEdge = CGRect(x: rect.minX, y: rect.minY, width: 2, height: rect.height)
                            ctx.fill(Path(leftEdge), with: .color(Color.white.opacity(0.06)))
                            
                            x += brickWidth
                        }
                        y += brickHeight
                        row += 1
                    }
                }
                
                // Vignette / ambient shadow overlay
                RadialGradient(
                    colors: [Color.clear, Color.black.opacity(0.4)],
                    center: .center,
                    startRadius: geo.size.width * 0.3,
                    endRadius: geo.size.width * 0.9
                )
                
                // Top shadow (from ceiling)
                VStack {
                    LinearGradient(
                        colors: [Color.black.opacity(0.5), Color.clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 100)
                    Spacer()
                }
                
                // Warm spotlight effect on hoop area
                RadialGradient(
                    colors: [Color.orange.opacity(0.15), Color.clear],
                    center: UnitPoint(x: 0.5, y: 0.35),
                    startRadius: 0,
                    endRadius: geo.size.width * 0.5
                )
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - 3D Court (Realistic Hardwood)

struct Court3D: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let courtTop = h * 0.50
            
            ZStack {
                // Main court with perspective
                Canvas { ctx, size in
                    // Court shape
                    let courtPath = Path { p in
                        p.move(to: CGPoint(x: -w * 0.4, y: h))
                        p.addLine(to: CGPoint(x: w * 0.12, y: courtTop))
                        p.addLine(to: CGPoint(x: w * 0.88, y: courtTop))
                        p.addLine(to: CGPoint(x: w * 1.4, y: h))
                        p.closeSubpath()
                    }
                    
                    // Court base gradient (hardwood look)
                    ctx.fill(courtPath, with: .linearGradient(
                        Gradient(colors: [
                            Color(red: 0.72, green: 0.28, blue: 0.18),
                            Color(red: 0.65, green: 0.22, blue: 0.14),
                            Color(red: 0.55, green: 0.18, blue: 0.12)
                        ]),
                        startPoint: CGPoint(x: w/2, y: courtTop),
                        endPoint: CGPoint(x: w/2, y: h)
                    ))
                    
                    // Wood grain lines (perspective)
                    for i in 0..<20 {
                        let progress = CGFloat(i) / 20
                        let xOffset = (progress - 0.5) * w * 2
                        
                        var grainPath = Path()
                        grainPath.move(to: CGPoint(x: w/2 + xOffset * 0.3, y: courtTop + 5))
                        grainPath.addLine(to: CGPoint(x: w/2 + xOffset, y: h))
                        
                        ctx.stroke(grainPath, with: .color(Color.black.opacity(0.08)), lineWidth: 1)
                    }
                    
                    // Center circle
                    let circleY = courtTop + (h - courtTop) * 0.22
                    var circlePath = Path()
                    circlePath.addEllipse(in: CGRect(x: w/2 - 45, y: circleY - 12, width: 90, height: 28))
                    ctx.stroke(circlePath, with: .color(.white.opacity(0.6)), lineWidth: 3)
                    
                    // Inner circle
                    var innerCircle = Path()
                    innerCircle.addEllipse(in: CGRect(x: w/2 - 20, y: circleY - 6, width: 40, height: 14))
                    ctx.stroke(innerCircle, with: .color(.white.opacity(0.6)), lineWidth: 2)
                    
                    // Free throw key
                    let keyTop = courtTop + 8
                    let keyBottom = circleY + 50
                    
                    var keyPath = Path()
                    keyPath.move(to: CGPoint(x: w/2 - 28, y: keyTop))
                    keyPath.addLine(to: CGPoint(x: w/2 - 55, y: keyBottom))
                    keyPath.addLine(to: CGPoint(x: w/2 + 55, y: keyBottom))
                    keyPath.addLine(to: CGPoint(x: w/2 + 28, y: keyTop))
                    ctx.stroke(keyPath, with: .color(.white.opacity(0.5)), lineWidth: 2)
                    
                    // Three point arc
                    var arcPath = Path()
                    arcPath.addArc(
                        center: CGPoint(x: w/2, y: courtTop - 20),
                        radius: 70,
                        startAngle: .degrees(20),
                        endAngle: .degrees(160),
                        clockwise: false
                    )
                    ctx.stroke(arcPath, with: .color(.white.opacity(0.35)), lineWidth: 2)
                }
                
                // Floor reflection/shine
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.0),
                        Color.white.opacity(0.08),
                        Color.white.opacity(0.02)
                    ],
                    startPoint: UnitPoint(x: 0.3, y: 0.5),
                    endPoint: UnitPoint(x: 0.7, y: 1.0)
                )
                .mask(
                    Path { p in
                        p.move(to: CGPoint(x: -w * 0.4, y: h))
                        p.addLine(to: CGPoint(x: w * 0.12, y: courtTop))
                        p.addLine(to: CGPoint(x: w * 0.88, y: courtTop))
                        p.addLine(to: CGPoint(x: w * 1.4, y: h))
                        p.closeSubpath()
                    }
                )
                
                // Spotlight on court center
                RadialGradient(
                    colors: [Color.white.opacity(0.1), Color.clear],
                    center: UnitPoint(x: 0.5, y: 0.65),
                    startRadius: 0,
                    endRadius: w * 0.4
                )
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - 3D Hoop

struct Hoop3D: View {
    let hoopX: CGFloat
    let width: CGFloat
    let height: CGFloat
    
    var body: some View {
        let centerX = width * hoopX
        let hoopY = height * 0.38
        
        ZStack {
            // Pole
            Rectangle()
                .fill(LinearGradient(
                    colors: [Color.white, Color.gray.opacity(0.8)],
                    startPoint: .leading,
                    endPoint: .trailing
                ))
                .frame(width: 8, height: height * 0.25)
                .position(x: centerX, y: hoopY + height * 0.13)
            
            // Backboard with realistic styling
            ZStack {
                // Backboard shadow
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.black.opacity(0.3))
                    .frame(width: 95, height: 68)
                    .offset(x: 3, y: 3)
                
                // Main backboard - glass effect
                RoundedRectangle(cornerRadius: 6)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white,
                                Color(white: 0.95),
                                Color(white: 0.88),
                                Color(white: 0.92)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 95, height: 68)
                
                // Glass reflection
                RoundedRectangle(cornerRadius: 6)
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.8), Color.clear],
                            startPoint: .topLeading,
                            endPoint: .center
                        )
                    )
                    .frame(width: 95, height: 68)
                
                // Backboard border
                RoundedRectangle(cornerRadius: 6)
                    .stroke(
                        LinearGradient(
                            colors: [Color.gray.opacity(0.5), Color.gray.opacity(0.8)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 3
                    )
                    .frame(width: 95, height: 68)
                
                // Red outer rectangle
                RoundedRectangle(cornerRadius: 3)
                    .stroke(Color.red, lineWidth: 3)
                    .frame(width: 82, height: 56)
                
                // Red inner target square
                Rectangle()
                    .stroke(Color.red, lineWidth: 3)
                    .frame(width: 42, height: 32)
                    .offset(y: 6)
            }
            .position(x: centerX, y: hoopY - 28)
            
            // Rim connector (bracket)
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [Color.gray, Color.gray.opacity(0.7)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 8, height: 12)
                .position(x: centerX, y: hoopY + 2)
            
            // Rim - 3D effect
            ZStack {
                // Rim shadow
                Ellipse()
                    .fill(Color.black.opacity(0.3))
                    .frame(width: 54, height: 18)
                    .offset(y: 3)
                
                // Rim back
                Ellipse()
                    .fill(Color(red: 0.7, green: 0.3, blue: 0.1))
                    .frame(width: 52, height: 16)
                
                // Rim front (orange metal)
                Ellipse()
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color(red: 1.0, green: 0.5, blue: 0.1),
                                Color(red: 0.9, green: 0.35, blue: 0.05),
                                Color(red: 0.7, green: 0.25, blue: 0.0)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 5
                    )
                    .frame(width: 52, height: 16)
                
                // Rim highlight
                Ellipse()
                    .trim(from: 0.1, to: 0.4)
                    .stroke(Color.white.opacity(0.4), lineWidth: 2)
                    .frame(width: 52, height: 16)
            }
            .position(x: centerX, y: hoopY + 12)
            
            // Net - realistic mesh
            ZStack {
                // Net vertical strings
                ForEach(Array(0..<9), id: \.self) { i in
                    let offsetX = CGFloat(i - 4) * 6
                    Path { path in
                        path.move(to: CGPoint(x: centerX + offsetX * 0.85, y: hoopY + 18))
                        path.addCurve(
                            to: CGPoint(x: centerX + offsetX * 0.3, y: hoopY + 55),
                            control1: CGPoint(x: centerX + offsetX * 1.1, y: hoopY + 32),
                            control2: CGPoint(x: centerX + offsetX * 0.5, y: hoopY + 45)
                        )
                    }
                    .stroke(
                        LinearGradient(
                            colors: [Color.white.opacity(0.9), Color.white.opacity(0.6)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 1.5
                    )
                }
                
                // Net horizontal rings
                ForEach(Array(0..<4), id: \.self) { i in
                    let y = hoopY + 22 + CGFloat(i) * 9
                    let shrink = CGFloat(i) * 4
                    let opacity = 0.8 - Double(i) * 0.15
                    
                    Ellipse()
                        .stroke(Color.white.opacity(opacity), lineWidth: 1)
                        .frame(width: 44 - shrink * 2, height: 8 - CGFloat(i))
                        .position(x: centerX, y: y)
                }
            }
        }
    }
}

// MARK: - 3D Ball (Realistic Basketball)

struct Ball3D: View {
    let screenX: CGFloat
    let screenY: CGFloat
    let size: CGFloat
    let angle: Double
    var opacity: Double = 1.0
    
    var body: some View {
        ZStack {
            // Shadow on ground
            Ellipse()
                .fill(
                    RadialGradient(
                        colors: [Color.black.opacity(0.5), Color.black.opacity(0)],
                        center: .center,
                        startRadius: 0,
                        endRadius: size * 0.5
                    )
                )
                .frame(width: size * 0.9, height: size * 0.3)
                .offset(y: size * 0.55)
            
            // Main ball
            ZStack {
                // Base leather texture gradient
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(red: 0.95, green: 0.55, blue: 0.15),
                                Color(red: 0.9, green: 0.45, blue: 0.1),
                                Color(red: 0.75, green: 0.35, blue: 0.08),
                                Color(red: 0.5, green: 0.22, blue: 0.05)
                            ],
                            center: UnitPoint(x: 0.35, y: 0.3),
                            startRadius: 0,
                            endRadius: size * 0.65
                        )
                    )
                
                // Leather texture overlay
                Circle()
                    .fill(
                        AngularGradient(
                            colors: [
                                Color.white.opacity(0.05),
                                Color.black.opacity(0.1),
                                Color.white.opacity(0.05),
                                Color.black.opacity(0.1),
                                Color.white.opacity(0.05)
                            ],
                            center: .center
                        )
                    )
                
                // Basketball seams - realistic channel pattern
                Canvas { context, canvasSize in
                    let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
                    let r = canvasSize.width / 2 - 2
                    let seamWidth: CGFloat = size * 0.03
                    
                    // Seam color
                    let seamColor = Color.black.opacity(0.55)
                    
                    // Horizontal seam (center line)
                    var hPath = Path()
                    hPath.move(to: CGPoint(x: center.x - r + 2, y: center.y))
                    hPath.addLine(to: CGPoint(x: center.x + r - 2, y: center.y))
                    context.stroke(hPath, with: .color(seamColor), lineWidth: seamWidth)
                    
                    // Vertical seam (center line)
                    var vPath = Path()
                    vPath.move(to: CGPoint(x: center.x, y: center.y - r + 2))
                    vPath.addLine(to: CGPoint(x: center.x, y: center.y + r - 2))
                    context.stroke(vPath, with: .color(seamColor), lineWidth: seamWidth)
                    
                    // Left curved channel
                    var leftPath = Path()
                    leftPath.move(to: CGPoint(x: center.x - r * 0.15, y: center.y - r + 4))
                    leftPath.addQuadCurve(
                        to: CGPoint(x: center.x - r * 0.15, y: center.y + r - 4),
                        control: CGPoint(x: center.x - r * 0.7, y: center.y)
                    )
                    context.stroke(leftPath, with: .color(seamColor), lineWidth: seamWidth)
                    
                    // Right curved channel  
                    var rightPath = Path()
                    rightPath.move(to: CGPoint(x: center.x + r * 0.15, y: center.y - r + 4))
                    rightPath.addQuadCurve(
                        to: CGPoint(x: center.x + r * 0.15, y: center.y + r - 4),
                        control: CGPoint(x: center.x + r * 0.7, y: center.y)
                    )
                    context.stroke(rightPath, with: .color(seamColor), lineWidth: seamWidth)
                }
                .frame(width: size, height: size)
                
                // Outer edge shadow
                Circle()
                    .stroke(
                        LinearGradient(
                            colors: [Color.black.opacity(0.4), Color.clear, Color.black.opacity(0.5)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: size * 0.06
                    )
                
                // Top highlight shine
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.white.opacity(0.6), Color.white.opacity(0.2), Color.clear],
                            center: UnitPoint(x: 0.3, y: 0.25),
                            startRadius: 0,
                            endRadius: size * 0.25
                        )
                    )
                
                // Secondary subtle highlight
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.white.opacity(0.2), Color.clear],
                            center: UnitPoint(x: 0.6, y: 0.7),
                            startRadius: 0,
                            endRadius: size * 0.15
                        )
                    )
            }
            .frame(width: size, height: size)
            .rotationEffect(.degrees(angle))
            .shadow(color: Color.black.opacity(0.3), radius: 3, x: 2, y: 2)
        }
        .opacity(opacity)
        .position(x: screenX, y: screenY)
    }
}

// MARK: - Scoreboard

struct Scoreboard: View {
    let p1Score: Int
    let p2Score: Int
    let currentPlayer: Int
    let timeRemaining: Int
    let onClose: () -> Void
    
    var body: some View {
        HStack {
            Button(action: onClose) {
                Circle()
                    .fill(Color.black.opacity(0.5))
                    .frame(width: 36, height: 36)
                    .overlay(
                        Image(systemName: "xmark")
                            .foregroundColor(.white)
                            .font(.system(size: 14, weight: .bold))
                    )
            }
            
            Spacer()
            
            // Digital scoreboard style
            HStack(spacing: 0) {
                // P1 Score
                VStack(spacing: 2) {
                    Text("YOU")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.white)
                    Text(String(format: "%02d", p1Score))
                        .font(.system(size: 22, weight: .black, design: .monospaced))
                        .foregroundColor(currentPlayer == 1 ? .red : .red.opacity(0.6))
                }
                .frame(width: 55)
                
                // Shot clock / Timer display
                VStack(spacing: 2) {
                    Text("TIME")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(.gray)
                    Text(String(format: "00:%02d", timeRemaining))
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundColor(timeRemaining <= 10 ? .red : .yellow)
                }
                .frame(width: 60)
                
                // P2 Score
                VStack(spacing: 2) {
                    Text("OPP")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.white)
                    Text(String(format: "%02d", p2Score))
                        .font(.system(size: 22, weight: .black, design: .monospaced))
                        .foregroundColor(currentPlayer == 2 ? .green : .green.opacity(0.6))
                }
                .frame(width: 55)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.black.opacity(0.85))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.gray.opacity(0.5), lineWidth: 1)
                    )
            )
            
            Spacer()
            
            // Help button placeholder for symmetry
            Circle()
                .fill(Color.clear)
                .frame(width: 36, height: 36)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }
}

#Preview {
    HoopingGameView(gameMode: nil)
        .environmentObject(UserManager())
}
