import SwiftUI
import SceneKit

// MARK: - Main View

struct HoopingGame3DView: View {
    let gameMode: GameMode?
    let onGameFinished: ((Int) -> Void)?
    
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var userManager: UserManager
    
    @StateObject private var gameController = GameController()
    
    init(gameMode: GameMode?, onGameFinished: ((Int) -> Void)? = nil) {
        self.gameMode = gameMode
        self.onGameFinished = onGameFinished
    }
    
    var body: some View {
        ZStack {
            // 3D Scene
            SceneKitContainer(controller: gameController)
                .ignoresSafeArea()
            
            // Back button (interactive)
            VStack {
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 30))
                            .foregroundColor(.white.opacity(0.8))
                    }
                    .padding(.leading, 16)
                    Spacer()
                }
                .padding(.top, 50)
                Spacer()
            }
            
            // UI Overlay (non-interactive - allows swipe through)
            VStack {
                // Top bar
                HStack(alignment: .top) {
                    Color.clear.frame(width: 50)
                    
                    Spacer()
                    
                    // Scoreboard (just time and score)
                    HStack(spacing: 0) {
                        VStack(spacing: 2) {
                            Text("SCORE")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(.green)
                            Text("\(gameController.myScore)")
                                .font(.system(size: 22, weight: .bold, design: .monospaced))
                                .foregroundColor(.white)
                        }
                        .frame(width: 60)
                        .padding(.vertical, 8)
                        .background(Color.black.opacity(0.8))
                        
                        Text(String(format: "%02d:%02d", gameController.timeRemaining / 60, gameController.timeRemaining % 60))
                            .font(.system(size: 26, weight: .bold, design: .monospaced))
                            .foregroundColor(.orange)
                            .frame(width: 85)
                            .padding(.vertical, 10)
                            .background(Color.black.opacity(0.9))
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    
                    Spacer()
                    
                    // Streak
                    if gameController.streak > 1 {
                        HStack(spacing: 4) {
                            Image(systemName: "flame.fill")
                            Text("\(gameController.streak)")
                        }
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.orange)
                        .padding(10)
                        .background(Circle().fill(Color.black.opacity(0.5)))
                        .padding(.trailing, 16)
                    } else {
                        Color.clear.frame(width: 50)
                    }
                }
                .padding(.top, 50)
                
                Spacer()
                
                // Swipe hint
                if gameController.phase == .playing {
                    VStack(spacing: 4) {
                        Image(systemName: "chevron.up")
                        Image(systemName: "chevron.up").opacity(0.5)
                        Text("SWIPE UP")
                            .font(.system(size: 12, weight: .bold))
                    }
                    .foregroundColor(.white.opacity(0.6))
                    .padding(.bottom, 40)
                }
            }
            .allowsHitTesting(false)
            
            // Countdown
            if gameController.phase == .countdown {
                CountdownView(
                    player: 1,
                    count: gameController.countdown
                )
            }
            
            // Game over
            if gameController.phase == .finished {
                SimpleGameOverView(
                    score: gameController.myScore,
                    onContinue: {
                        onGameFinished?(gameController.myScore)
                    }
                )
            }
        }
        .onAppear {
            gameController.onGameEnd = { [self] score in
                onGameFinished?(score)
            }
        }
    }
}

// MARK: - Simple Game Over View (for async matching)

struct SimpleGameOverView: View {
    let score: Int
    let onContinue: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.85).ignoresSafeArea()
            
            VStack(spacing: 24) {
                Text("GAME OVER")
                    .font(.system(size: 32, weight: .black))
                    .foregroundColor(.white)
                
                VStack(spacing: 8) {
                    Text("YOUR SCORE")
                        .font(.caption.weight(.bold))
                        .foregroundColor(.gray)
                    Text("\(score)")
                        .font(.system(size: 64, weight: .black, design: .monospaced))
                        .foregroundColor(.green)
                }
                .padding(24)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.white.opacity(0.1))
                )
                
                Text("Your score will be matched against another player")
                    .font(.caption)
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
            }
        }
        .onAppear {
            onContinue()
        }
    }
}

// MARK: - Game Controller

class GameController: NSObject, ObservableObject, SCNPhysicsContactDelegate {
    @Published var myScore = 0
    @Published var timeRemaining = 45
    @Published var streak = 0
    @Published var countdown = 3
    @Published var phase: GamePhase = .countdown
    
    var onGameEnd: ((Int) -> Void)?
    
    var scene: SCNScene!
    var cameraNode: SCNNode!
    var ballNode: SCNNode!
    var hoopPosition = SCNVector3(0, 3.05, -4)
    
    private var countdownTimer: Timer?
    private var gameTimer: Timer?
    
    enum GamePhase {
        case countdown, playing, finished
    }
    
    override init() {
        super.init()
        setupScene()
        startCountdown()
    }
    
    // MARK: - Scene Setup
    
    private func setupScene() {
        scene = SCNScene()
        scene.background.contents = UIColor(red: 0.15, green: 0.08, blue: 0.05, alpha: 1)
        
        setupCamera()
        setupLighting()
        setupEnvironment()
        setupHoop()
        setupBall()
        
        scene.physicsWorld.gravity = SCNVector3(0, -8, 0)  // Light gravity for good arcs
        scene.physicsWorld.contactDelegate = self
    }
    
    private func setupCamera() {
        cameraNode = SCNNode()
        cameraNode.camera = SCNCamera()
        cameraNode.camera?.fieldOfView = 65
        cameraNode.camera?.zNear = 0.1
        cameraNode.camera?.zFar = 100
        cameraNode.position = SCNVector3(0, 2.5, 6)
        cameraNode.look(at: SCNVector3(0, 3, 0))
        scene.rootNode.addChildNode(cameraNode)
    }
    
    private func setupLighting() {
        // Ambient light
        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.intensity = 400
        ambient.light?.color = UIColor(white: 0.6, alpha: 1)
        scene.rootNode.addChildNode(ambient)
        
        // Main spotlight
        let spotlight = SCNNode()
        spotlight.light = SCNLight()
        spotlight.light?.type = .spot
        spotlight.light?.intensity = 1200
        spotlight.light?.spotInnerAngle = 35
        spotlight.light?.spotOuterAngle = 70
        spotlight.light?.castsShadow = true
        spotlight.light?.shadowRadius = 8
        spotlight.light?.shadowSampleCount = 16
        spotlight.position = SCNVector3(0, 8, 3)
        spotlight.look(at: SCNVector3(0, 2, -2))
        scene.rootNode.addChildNode(spotlight)
        
        // Fill light
        let fill = SCNNode()
        fill.light = SCNLight()
        fill.light?.type = .omni
        fill.light?.intensity = 300
        fill.light?.color = UIColor(red: 1, green: 0.95, blue: 0.9, alpha: 1)
        fill.position = SCNVector3(-3, 4, 2)
        scene.rootNode.addChildNode(fill)
    }
    
    private func setupEnvironment() {
        // Floor (court)
        let floor = SCNFloor()
        floor.reflectivity = 0.15
        floor.reflectionFalloffEnd = 3
        
        let floorMaterial = SCNMaterial()
        floorMaterial.diffuse.contents = UIColor(red: 0.7, green: 0.25, blue: 0.18, alpha: 1)
        floorMaterial.roughness.contents = 0.3
        floor.materials = [floorMaterial]
        
        let floorNode = SCNNode(geometry: floor)
        floorNode.physicsBody = SCNPhysicsBody.static()
        floorNode.physicsBody?.restitution = 0.5
        scene.rootNode.addChildNode(floorNode)
        
        // Court lines
        addCourtLines()
        
        // Back wall - brick texture, full height with physics
        let wall = SCNBox(width: 20, height: 20, length: 0.5, chamferRadius: 0)
        let wallMaterial = SCNMaterial()
        
        // Create brick pattern
        let brickSize = CGSize(width: 512, height: 512)
        UIGraphicsBeginImageContextWithOptions(brickSize, true, 1.0)
        let ctx = UIGraphicsGetCurrentContext()!
        
        // Brick background color
        UIColor(red: 0.6, green: 0.25, blue: 0.15, alpha: 1).setFill()
        ctx.fill(CGRect(origin: .zero, size: brickSize))
        
        // Draw brick pattern
        let brickWidth: CGFloat = 64
        let brickHeight: CGFloat = 32
        let mortarWidth: CGFloat = 4
        UIColor(red: 0.4, green: 0.35, blue: 0.3, alpha: 1).setFill()  // Mortar color
        
        for row in 0..<Int(brickSize.height / brickHeight) {
            let offset: CGFloat = (row % 2 == 0) ? 0 : brickWidth / 2
            // Horizontal mortar line
            ctx.fill(CGRect(x: 0, y: CGFloat(row) * brickHeight, width: brickSize.width, height: mortarWidth))
            // Vertical mortar lines
            for col in 0..<Int(brickSize.width / brickWidth) + 1 {
                let x = CGFloat(col) * brickWidth + offset
                ctx.fill(CGRect(x: x - mortarWidth/2, y: CGFloat(row) * brickHeight, width: mortarWidth, height: brickHeight))
            }
        }
        
        let brickImage = UIGraphicsGetImageFromCurrentImageContext()!
        UIGraphicsEndImageContext()
        
        wallMaterial.diffuse.contents = brickImage
        wallMaterial.diffuse.wrapS = .repeat
        wallMaterial.diffuse.wrapT = .repeat
        wallMaterial.diffuse.contentsTransform = SCNMatrix4MakeScale(4, 4, 1)  // Tile the texture
        wallMaterial.roughness.contents = 0.8
        wall.materials = [wallMaterial]
        
        let wallNode = SCNNode(geometry: wall)
        wallNode.position = SCNVector3(0, 8, -6)
        wallNode.name = "backWall"
        
        // Physics so ball bounces off
        wallNode.physicsBody = SCNPhysicsBody(type: .static, shape: nil)
        wallNode.physicsBody?.restitution = 0.7
        wallNode.physicsBody?.friction = 0.5
        scene.rootNode.addChildNode(wallNode)
        
        // Pole
        let pole = SCNCylinder(radius: 0.08, height: 4)
        let poleMaterial = SCNMaterial()
        poleMaterial.diffuse.contents = UIColor.white
        poleMaterial.metalness.contents = 0.3
        pole.materials = [poleMaterial]
        
        let poleNode = SCNNode(geometry: pole)
        poleNode.position = SCNVector3(0, 2, -4.5)
        scene.rootNode.addChildNode(poleNode)
    }
    
    private func addCourtLines() {
        // Free throw circle
        let circle = SCNTorus(ringRadius: 1.8, pipeRadius: 0.03)
        let lineMaterial = SCNMaterial()
        lineMaterial.diffuse.contents = UIColor.white
        circle.materials = [lineMaterial]
        
        let circleNode = SCNNode(geometry: circle)
        circleNode.position = SCNVector3(0, 0.01, 0)
        // Torus is already flat by default, no rotation needed
        scene.rootNode.addChildNode(circleNode)
        
        // Free throw line
        let ftLine = SCNBox(width: 3.6, height: 0.02, length: 0.08, chamferRadius: 0)
        ftLine.materials = [lineMaterial]
        
        let ftLineNode = SCNNode(geometry: ftLine)
        ftLineNode.position = SCNVector3(0, 0.01, -1.8)
        scene.rootNode.addChildNode(ftLineNode)
        
        // Key lines
        let keyLine = SCNBox(width: 0.06, height: 0.02, length: 2, chamferRadius: 0)
        keyLine.materials = [lineMaterial]
        
        let leftKey = SCNNode(geometry: keyLine)
        leftKey.position = SCNVector3(-1.8, 0.01, -2.8)
        scene.rootNode.addChildNode(leftKey)
        
        let rightKey = SCNNode(geometry: keyLine)
        rightKey.position = SCNVector3(1.8, 0.01, -2.8)
        scene.rootNode.addChildNode(rightKey)
    }
    
    private func setupHoop() {
        // NO SCALE - physics doesn't work with scaled nodes
        // All sizes are direct (no parent scale)
        
        // Backboard - 2x size
        let backboard = SCNBox(width: 3.6, height: 2.4, length: 0.3, chamferRadius: 0)
        let bbMaterial = SCNMaterial()
        bbMaterial.diffuse.contents = UIColor.white
        backboard.materials = [bbMaterial]
        
        let backboardNode = SCNNode(geometry: backboard)
        backboardNode.position = SCNVector3(hoopPosition.x, hoopPosition.y + 1, hoopPosition.z - 0.5)
        
        // Explicit physics shape from geometry
        let physicsShape = SCNPhysicsShape(geometry: backboard, options: [SCNPhysicsShape.Option.type: SCNPhysicsShape.ShapeType.convexHull])
        backboardNode.physicsBody = SCNPhysicsBody(type: .kinematic, shape: physicsShape)
        backboardNode.physicsBody?.restitution = 0.9
        backboardNode.physicsBody?.friction = 0.5
        backboardNode.name = "backboard"
        scene.rootNode.addChildNode(backboardNode)
        
        // Red square on backboard
        let squareFrame = SCNBox(width: 1.4, height: 1, length: 0.05, chamferRadius: 0)
        let redMaterial = SCNMaterial()
        redMaterial.diffuse.contents = UIColor.red
        squareFrame.materials = [redMaterial]
        
        let squareNode = SCNNode(geometry: squareFrame)
        squareNode.position = SCNVector3(hoopPosition.x, hoopPosition.y + 0.8, hoopPosition.z - 0.32)
        scene.rootNode.addChildNode(squareNode)
        
        // Rim connector (visual only - no physics)
        let connector = SCNBox(width: 0.4, height: 0.2, length: 0.8, chamferRadius: 0)
        let connectorMaterial = SCNMaterial()
        connectorMaterial.diffuse.contents = UIColor.orange
        connector.materials = [connectorMaterial]
        
        let connectorNode = SCNNode(geometry: connector)
        connectorNode.position = SCNVector3(hoopPosition.x, hoopPosition.y, hoopPosition.z + 0.2)
        scene.rootNode.addChildNode(connectorNode)
        
        // Rim with physics - ball bounces off the ring but can go through center
        let rim = SCNTorus(ringRadius: 0.6, pipeRadius: 0.08)
        let rimMaterial = SCNMaterial()
        rimMaterial.diffuse.contents = UIColor.orange
        rimMaterial.metalness.contents = 0.7
        rim.materials = [rimMaterial]
        
        let rimNode = SCNNode(geometry: rim)
        rimNode.position = SCNVector3(hoopPosition.x, hoopPosition.y, hoopPosition.z + 0.7)
        rimNode.name = "rim"
        
        // Use concave polyhedron to preserve hollow center of torus
        let rimShape = SCNPhysicsShape(geometry: rim, options: [
            SCNPhysicsShape.Option.type: SCNPhysicsShape.ShapeType.concavePolyhedron
        ])
        rimNode.physicsBody = SCNPhysicsBody(type: .static, shape: rimShape)
        rimNode.physicsBody?.restitution = 0.8
        rimNode.physicsBody?.friction = 0.3
        scene.rootNode.addChildNode(rimNode)
        
        // Net (visual only)
        addNetDirect()
        
        // Score trigger - invisible box inside net that detects scoring
        let trigger = SCNBox(width: 0.4, height: 0.15, length: 0.4, chamferRadius: 0)
        let triggerNode = SCNNode(geometry: trigger)
        triggerNode.position = SCNVector3(hoopPosition.x, hoopPosition.y - 0.5, hoopPosition.z + 0.7)
        triggerNode.opacity = 0
        triggerNode.name = "scoreTrigger"
        
        // Physics for collision detection
        triggerNode.physicsBody = SCNPhysicsBody(type: .kinematic, shape: nil)
        triggerNode.physicsBody?.categoryBitMask = 2  // Score trigger category
        triggerNode.physicsBody?.contactTestBitMask = 1  // Detect contact with ball
        triggerNode.physicsBody?.collisionBitMask = 0  // Don't physically block anything
        scene.rootNode.addChildNode(triggerNode)
    }
    
    private func addNetDirect() {
        let netMaterial = SCNMaterial()
        netMaterial.diffuse.contents = UIColor.white.withAlphaComponent(0.9)
        
        let rimZ = hoopPosition.z + 0.7
        
        // Create net strings
        for i in 0..<12 {
            let angle = Float(i) * .pi * 2 / 12
            let topX = cos(angle) * 0.55
            let topZ = sin(angle) * 0.55
            
            let string = SCNCylinder(radius: 0.02, height: 0.6)
            string.materials = [netMaterial]
            
            let stringNode = SCNNode(geometry: string)
            stringNode.position = SCNVector3(
                hoopPosition.x + topX * 0.7,
                hoopPosition.y - 0.3,
                rimZ + topZ * 0.7
            )
            scene.rootNode.addChildNode(stringNode)
        }
        
        // Horizontal rings
        for i in 1..<4 {
            let ringRadius = 0.55 - Float(i) * 0.12
            let ring = SCNTorus(ringRadius: CGFloat(ringRadius), pipeRadius: 0.015)
            ring.materials = [netMaterial]
            
            let ringNode = SCNNode(geometry: ring)
            ringNode.position = SCNVector3(hoopPosition.x, hoopPosition.y - Float(i) * 0.18, rimZ)
            scene.rootNode.addChildNode(ringNode)
        }
    }
    
    private func addNet(to parent: SCNNode) {
        let netMaterial = SCNMaterial()
        netMaterial.diffuse.contents = UIColor.white.withAlphaComponent(0.9)
        
        let rimZ: Float = 0.16  // Match rim position
        
        // Create net strings (half size)
        for i in 0..<12 {
            let angle = Float(i) * .pi * 2 / 12
            let topX = cos(angle) * 0.105
            let topY = sin(angle) * 0.105
            let bottomX = cos(angle) * 0.04
            let bottomY = sin(angle) * 0.04
            
            // Create a cylinder for each string
            let stringLength: Float = 0.2
            let string = SCNCylinder(radius: 0.004, height: CGFloat(stringLength))
            string.materials = [netMaterial]
            
            let stringNode = SCNNode(geometry: string)
            
            // Position string below rim
            let midX = (topX + bottomX) / 2
            let midY = (topY + bottomY) / 2
            stringNode.position = SCNVector3(midX, -stringLength/2, rimZ + midY)
            
            // Calculate rotation
            let dx = bottomX - topX
            let dy = bottomY - topY
            stringNode.eulerAngles.z = atan2(dx, stringLength) * 0.3
            stringNode.eulerAngles.x = atan2(dy, stringLength) * 0.3
            
            parent.addChildNode(stringNode)
        }
        
        // Horizontal rings (half size)
        for i in 1..<4 {
            let ringRadius = 0.105 - Float(i) * 0.02
            let ring = SCNTorus(ringRadius: CGFloat(ringRadius), pipeRadius: 0.003)
            ring.materials = [netMaterial]
            
            let ringNode = SCNNode(geometry: ring)
            ringNode.position = SCNVector3(0, -Float(i) * 0.06, rimZ)
            parent.addChildNode(ringNode)
        }
    }
    
    private func setupBall() {
        let ball = SCNSphere(radius: 0.24)  // Bigger ball to match bigger hoop
        
        let ballMaterial = SCNMaterial()
        ballMaterial.diffuse.contents = UIColor(red: 0.9, green: 0.45, blue: 0.1, alpha: 1)
        ballMaterial.roughness.contents = 0.6
        ballMaterial.metalness.contents = 0.0
        ball.materials = [ballMaterial]
        
        ballNode = SCNNode(geometry: ball)
        ballNode.position = SCNVector3(0, 2.0, 5)
        ballNode.scale = SCNVector3(0.6, 0.6, 0.6)  // Smaller when waiting to shoot
        ballNode.name = "ball"
        
        // Ball physics
        ballNode.physicsBody = SCNPhysicsBody.dynamic()
        ballNode.physicsBody?.mass = 0.6
        ballNode.physicsBody?.restitution = 0.7
        ballNode.physicsBody?.friction = 0.5
        ballNode.physicsBody?.categoryBitMask = 1  // Ball category
        ballNode.physicsBody?.contactTestBitMask = 2  // Detect contact with score trigger
        ballNode.physicsBody?.isAffectedByGravity = false
        
        // Add seam lines
        addBallSeams()
        
        scene.rootNode.addChildNode(ballNode)
    }
    
    private func addBallSeams() {
        let seamMaterial = SCNMaterial()
        seamMaterial.diffuse.contents = UIColor.black.withAlphaComponent(0.5)
        
        let seam = SCNTorus(ringRadius: 0.242, pipeRadius: 0.008)  // Bigger seams for bigger ball
        seam.materials = [seamMaterial]
        
        // Horizontal seam (around equator - default orientation)
        let hSeamNode = SCNNode(geometry: seam)
        ballNode.addChildNode(hSeamNode)
        
        // Vertical seam (rotated 90 degrees around Z)
        let vSeamNode = SCNNode(geometry: seam)
        vSeamNode.eulerAngles.z = .pi / 2
        ballNode.addChildNode(vSeamNode)
    }
    
    // MARK: - Game Logic
    
    func startCountdown() {
        countdown = 3
        countdownTimer?.invalidate()
        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            if self.countdown > 1 {
                self.countdown -= 1
            } else {
                self.countdownTimer?.invalidate()
                self.phase = .playing
                self.startGameTimer()
            }
        }
    }
    
    private func startGameTimer() {
        gameTimer?.invalidate()
        gameTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            if self.timeRemaining > 0 {
                self.timeRemaining -= 1
            } else {
                self.gameTimer?.invalidate()
                self.phase = .finished
            }
        }
    }
    
    func shoot(power: Float, direction: Float) {
        guard phase == .playing else { return }
        
        // Shoot the current ball
        let shotBall = ballNode!
        let lastX = shotBall.position.x  // Remember X position
        shotBall.scale = SCNVector3(1, 1, 1)  // Full size when shot
        shotBall.physicsBody?.isAffectedByGravity = true
        
        // Calculate shot - more sensitive to finger direction for challenge
        let horizontalForce: Float = 3.0 + power * 0.7
        let verticalForce: Float = 3.5 + power * 1.2  // Lower arc
        let sideForce: Float = direction * 2.5  // More sensitive - aim matters!
        
        let force = SCNVector3(
            sideForce,
            verticalForce,
            -horizontalForce  // Toward hoop (negative Z)
        )
        
        shotBall.physicsBody?.applyForce(force, asImpulse: true)
        
        // Add gentle spin
        shotBall.physicsBody?.applyTorque(SCNVector4(1, 0, 0, 0.5), asImpulse: true)
        
        // Mark this ball as shot (change name so it can still trigger scoring)
        shotBall.name = "shotBall"
        
        // Remove old ball after delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) { [weak shotBall] in
            shotBall?.removeFromParentNode()
        }
        
        // Immediately create a new ball at same X position
        createNewBall(atX: lastX)
    }
    
    private func createNewBall(atX: Float = 0) {
        let ball = SCNSphere(radius: 0.24)
        
        let ballMaterial = SCNMaterial()
        ballMaterial.diffuse.contents = UIColor(red: 0.9, green: 0.45, blue: 0.1, alpha: 1)
        ballMaterial.roughness.contents = 0.6
        ballMaterial.metalness.contents = 0.0
        ball.materials = [ballMaterial]
        
        ballNode = SCNNode(geometry: ball)
        ballNode.position = SCNVector3(atX, 2.0, 5)
        ballNode.scale = SCNVector3(0.6, 0.6, 0.6)  // Smaller when waiting to shoot
        ballNode.name = "ball"
        
        // Ball physics
        ballNode.physicsBody = SCNPhysicsBody.dynamic()
        ballNode.physicsBody?.mass = 0.6
        ballNode.physicsBody?.restitution = 0.7
        ballNode.physicsBody?.friction = 0.5
        ballNode.physicsBody?.categoryBitMask = 1
        ballNode.physicsBody?.contactTestBitMask = 2
        ballNode.physicsBody?.isAffectedByGravity = false
        
        // Add seams
        addBallSeams()
        
        scene.rootNode.addChildNode(ballNode)
    }
    
    func resetBall() {
        // Remove all shot/scored balls
        scene.rootNode.childNodes.filter { 
            $0.name == "shotBall" || $0.name == "scoredBall" 
        }.forEach { $0.removeFromParentNode() }
        
        // Reset current ball position
        ballNode.physicsBody?.isAffectedByGravity = false
        ballNode.physicsBody?.velocity = SCNVector3Zero
        ballNode.physicsBody?.angularVelocity = SCNVector4Zero
        ballNode.position = SCNVector3(0, 2.0, 5)
        ballNode.scale = SCNVector3(0.6, 0.6, 0.6)  // Small when waiting
        ballNode.name = "ball"
    }
    
    func moveBallX(screenX: CGFloat, screenWidth: CGFloat) {
        // Convert screen X to world X (-2 to 2 range)
        let normalizedX = (screenX / screenWidth) - 0.5  // -0.5 to 0.5
        let worldX = Float(normalizedX) * 4.0  // -2 to 2
        ballNode.position.x = worldX
    }
    
    // MARK: - Physics Contact Delegate
    
    func physicsWorld(_ world: SCNPhysicsWorld, didBegin contact: SCNPhysicsContact) {
        // Check if any ball hit the score trigger
        let nodeA = contact.nodeA
        let nodeB = contact.nodeB
        
        let isNodeABall = nodeA.name == "ball" || nodeA.name == "shotBall"
        let isNodeBBall = nodeB.name == "ball" || nodeB.name == "shotBall"
        
        let isBallAndTrigger = (isNodeABall && nodeB.name == "scoreTrigger") ||
                               (nodeA.name == "scoreTrigger" && isNodeBBall)
        
        if isBallAndTrigger {
            // Get the ball node and mark it as scored to prevent double scoring
            let ballNode = isNodeABall ? nodeA : nodeB
            
            // Check if this ball already scored (use a custom flag via name)
            guard ballNode.name != "scoredBall" else { return }
            ballNode.name = "scoredBall"  // Mark as scored
            
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                self.streak += 1
                self.myScore += 2
            }
        }
    }
    
    func resetGame() {
        myScore = 0
        timeRemaining = 45
        streak = 0
        resetBall()
        phase = .countdown
        startCountdown()
    }
}

// MARK: - SceneKit Container

struct SceneKitContainer: UIViewRepresentable {
    let controller: GameController
    
    func makeUIView(context: Context) -> SCNView {
        let scnView = SCNView()
        scnView.scene = controller.scene
        scnView.backgroundColor = .black
        scnView.antialiasingMode = .multisampling4X
        scnView.allowsCameraControl = false
        
        // Gesture
        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePan))
        scnView.addGestureRecognizer(pan)
        
        context.coordinator.controller = controller
        
        return scnView
    }
    
    func updateUIView(_ uiView: SCNView, context: Context) {}
    
    func makeCoordinator() -> Coordinator { Coordinator() }
    
    class Coordinator: NSObject {
        var controller: GameController?
        var startY: CGFloat = 0
        var startX: CGFloat = 0
        
        @objc func handlePan(_ gesture: UIPanGestureRecognizer) {
            guard let controller = controller,
                  let view = gesture.view else { return }
            
            switch gesture.state {
            case .began:
                let loc = gesture.location(in: view)
                startY = loc.y
                startX = loc.x
                // Move ball to finger X position
                controller.moveBallX(screenX: loc.x, screenWidth: view.bounds.width)
                
            case .changed:
                let loc = gesture.location(in: view)
                // Track ball with finger X position
                controller.moveBallX(screenX: loc.x, screenWidth: view.bounds.width)
                
            case .ended:
                let loc = gesture.location(in: view)
                let dy = startY - loc.y
                let dx = loc.x - startX
                
                if dy > 50 {
                    let power = min(Float(dy) / 250, 1.3)
                    let direction = Float(dx) / 300
                    controller.shoot(power: power, direction: direction)
                }
                
            default: break
            }
        }
    }
}

// MARK: - UI Components

struct ScoreboardView: View {
    let p1Score: Int
    let p2Score: Int
    let time: Int
    let currentPlayer: Int
    
    var body: some View {
        HStack(spacing: 0) {
            ScoreBox(label: "YOU", score: p1Score, active: currentPlayer == 1)
            TimeBox(time: time)
            ScoreBox(label: "OPP", score: p2Score, active: currentPlayer == 2)
        }
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

struct ScoreBox: View {
    let label: String
    let score: Int
    let active: Bool
    
    var body: some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.white.opacity(0.7))
            Text("\(score)")
                .font(.system(size: 22, weight: .bold, design: .monospaced))
                .foregroundColor(active ? .red : .red.opacity(0.5))
        }
        .frame(width: 55)
        .padding(.vertical, 8)
        .background(Color.black.opacity(0.8))
    }
}

struct TimeBox: View {
    let time: Int
    
    var body: some View {
        Text(String(format: "%02d:%02d", time / 60, time % 60))
            .font(.system(size: 26, weight: .bold, design: .monospaced))
            .foregroundColor(.orange)
            .frame(width: 85)
            .padding(.vertical, 10)
            .background(Color.black.opacity(0.9))
    }
}

struct CountdownView: View {
    let player: Int
    let count: Int
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.7)
            VStack(spacing: 20) {
                Text("GET READY!")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(.green)
                Text("\(count)")
                    .font(.system(size: 80, weight: .bold, design: .rounded))
                    .foregroundColor(.yellow)
                Text("SWIPE UP TO SHOOT")
                    .font(.subheadline)
                    .foregroundColor(.gray)
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - Online Scoreboard View

struct OnlineScoreboardView: View {
    let myScore: Int
    let opponentScore: Int
    let time: Int
    let opponentFinished: Bool
    var myUsername: String = "YOU"
    var opponentUsername: String = "OPP"
    
    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 2) {
                Text(myUsername.prefix(6).uppercased())
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(.green)
                    .lineLimit(1)
                Text("\(myScore)")
                    .font(.system(size: 22, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
            }
            .frame(width: 60)
            .padding(.vertical, 8)
            .background(Color.black.opacity(0.8))
            
            Text(String(format: "%02d:%02d", time / 60, time % 60))
                .font(.system(size: 26, weight: .bold, design: .monospaced))
                .foregroundColor(.orange)
                .frame(width: 85)
                .padding(.vertical, 10)
                .background(Color.black.opacity(0.9))
            
            VStack(spacing: 2) {
                Text(opponentUsername.prefix(6).uppercased())
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(.red)
                    .lineLimit(1)
                Text("\(opponentScore)")
                    .font(.system(size: 22, weight: .bold, design: .monospaced))
                    .foregroundColor(opponentFinished ? .white : .gray)
            }
            .frame(width: 60)
            .padding(.vertical, 8)
            .background(Color.black.opacity(0.8))
        }
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

// MARK: - Online Game Over View

struct OnlineGameOverView: View {
    let myScore: Int
    @ObservedObject var matchmaking: MatchmakingManager
    let onExit: () -> Void
    var myUsername: String = "YOU"
    var opponentUsername: String = "OPP"
    
    var won: Bool {
        if case .completed(let w) = matchmaking.matchStatus { return w }
        return myScore > matchmaking.opponentScore
    }
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.85)
            VStack(spacing: 25) {
                if matchmaking.opponentFinished {
                    Image(systemName: won ? "trophy.fill" : "xmark.circle.fill")
                        .font(.system(size: 60))
                        .foregroundColor(won ? .yellow : .red)
                    
                    Text(won ? "YOU WIN!" : "YOU LOSE")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundColor(won ? .green : .red)
                } else {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(1.5)
                    
                    Text("Waiting for opponent...")
                        .font(.headline)
                        .foregroundColor(.white)
                }
                
                HStack(spacing: 40) {
                    VStack {
                        Text(myUsername).foregroundColor(.gray)
                        Text("\(myScore)")
                            .font(.system(size: 48, weight: .bold))
                            .foregroundColor(.green)
                    }
                    Text("vs").foregroundColor(.gray)
                    VStack {
                        Text(opponentUsername).foregroundColor(.gray)
                        Text(matchmaking.opponentFinished ? "\(matchmaking.opponentScore)" : "...")
                            .font(.system(size: 48, weight: .bold))
                            .foregroundColor(.orange)
                    }
                }
                
                if matchmaking.opponentFinished {
                    if won, let match = matchmaking.currentMatch {
                        Text("+\(Int(match.prizeAmount)) \(match.prizeType)")
                            .font(.headline)
                            .foregroundColor(.green)
                    }
                    
                    Button("CONTINUE") { onExit() }
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 180)
                        .padding(.vertical, 14)
                        .background(Capsule().fill(Color.purple))
                }
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - Online Entry Point (Async - Play First, Match Later)

struct HoopingOnlineView: View {
    let gameMode: GameMode
    @EnvironmentObject var userManager: UserManager
    
    var body: some View {
        AsyncGameWrapper(gameType: "hooping", gameMode: gameMode) { onFinished in
            HoopingGame3DView(gameMode: gameMode, onGameFinished: onFinished)
        }
    }
}

#Preview {
    HoopingGame3DView(gameMode: nil)
}
