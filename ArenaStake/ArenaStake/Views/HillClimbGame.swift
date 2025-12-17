//
//  HillClimbGame.swift
//  ArenaStake
//
//  Physics-based 2D car game with suspension - Hill Climb Racing style
//  Plays in landscape orientation
//

import SwiftUI
import SpriteKit

// MARK: - Trigonometry Extensions

extension BinaryInteger {
    var degreesToRadians: CGFloat { return CGFloat(Int(self)) * .pi / 180 }
}

extension FloatingPoint {
    var toRadians: Self { return self * .pi / 180 }
    var toDegrees: Self { return self * 180 / .pi }
}

// MARK: - Physics Categories

struct PhysicsCategory {
    static let none: UInt32 = 0
    static let car: UInt32 = 0b1
    static let wheel: UInt32 = 0b10
    static let ground: UInt32 = 0b100
    static let bridge: UInt32 = 0b1000
    static let coin: UInt32 = 0b10000
    static let fuel: UInt32 = 0b100000
    static let boundary: UInt32 = 0b1000000
}

// MARK: - Graphics Helper

class GraphicsHelper {
    static func createGradientTexture(size: CGSize, colors: [SKColor], vertical: Bool = true) -> SKTexture {
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { context in
            let cgColors = colors.map { $0.cgColor }
            let colorSpace = CGColorSpaceCreateDeviceRGB()
            guard let gradient = CGGradient(colorsSpace: colorSpace, colors: cgColors as CFArray, locations: nil) else { return }
            
            if vertical {
                context.cgContext.drawLinearGradient(gradient, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: size.height), options: [])
            } else {
                context.cgContext.drawLinearGradient(gradient, start: CGPoint(x: 0, y: 0), end: CGPoint(x: size.width, y: 0), options: [])
            }
        }
        return SKTexture(image: image)
    }
    
    static func createRoundedRectTexture(size: CGSize, cornerRadius: CGFloat, colors: [SKColor]) -> SKTexture {
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { context in
            let rect = CGRect(origin: .zero, size: size)
            let path = UIBezierPath(roundedRect: rect, cornerRadius: cornerRadius)
            
            let cgColors = colors.map { $0.cgColor }
            let colorSpace = CGColorSpaceCreateDeviceRGB()
            if let gradient = CGGradient(colorsSpace: colorSpace, colors: cgColors as CFArray, locations: nil) {
                context.cgContext.addPath(path.cgPath)
                context.cgContext.clip()
                context.cgContext.drawLinearGradient(gradient, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: size.height), options: [])
            }
        }
        return SKTexture(image: image)
    }
}

// MARK: - Chain Node for Rope Bridge

class HillClimbChainNode: SKSpriteNode {
    init(size: CGSize = CGSize(width: 40, height: 14)) {
        let texture = GraphicsHelper.createRoundedRectTexture(
            size: size,
            cornerRadius: 4,
            colors: [
                SKColor(red: 0.55, green: 0.35, blue: 0.2, alpha: 1.0),
                SKColor(red: 0.35, green: 0.2, blue: 0.1, alpha: 1.0)
            ]
        )
        super.init(texture: texture, color: .clear, size: size)
        setupPhysics()
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupPhysics() {
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        physicsBody = SKPhysicsBody(rectangleOf: size)
        physicsBody?.categoryBitMask = PhysicsCategory.bridge
        physicsBody?.collisionBitMask = PhysicsCategory.wheel | PhysicsCategory.car
        physicsBody?.contactTestBitMask = PhysicsCategory.wheel
        physicsBody?.mass = 0.3
        physicsBody?.friction = 0.8
        physicsBody?.restitution = 0.1
        physicsBody?.usesPreciseCollisionDetection = true
    }
}

// MARK: - Rope Bridge

class RopeBridge: SKNode {
    private var segments: [HillClimbChainNode] = []
    
    init(from startPoint: CGPoint, to endPoint: CGPoint, segmentCount: Int = 12) {
        super.init()
        
        let totalDistance = hypot(endPoint.x - startPoint.x, endPoint.y - startPoint.y)
        let segmentWidth: CGFloat = totalDistance / CGFloat(segmentCount)
        let angle = atan2(endPoint.y - startPoint.y, endPoint.x - startPoint.x)
        
        for i in 0..<segmentCount {
            let segment = HillClimbChainNode(size: CGSize(width: segmentWidth + 5, height: 14))
            let xPos = startPoint.x + CGFloat(i) * segmentWidth * cos(angle) + segmentWidth/2 * cos(angle)
            let yPos = startPoint.y + CGFloat(i) * segmentWidth * sin(angle) + segmentWidth/2 * sin(angle)
            segment.position = CGPoint(x: xPos, y: yPos)
            segment.zRotation = angle
            segment.zPosition = 5
            addChild(segment)
            segments.append(segment)
        }
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func attachToWorld(_ world: SKPhysicsWorld, startAnchor: SKNode, endAnchor: SKNode) {
        guard segments.count > 0 else { return }
        
        // Attach first segment to start anchor
        if let startBody = startAnchor.physicsBody, let firstBody = segments.first?.physicsBody {
            let joint = SKPhysicsJointPin.joint(withBodyA: startBody, bodyB: firstBody, anchor: startAnchor.position)
            world.add(joint)
        }
        
        // Connect segments
        for i in 0..<segments.count - 1 {
            guard let bodyA = segments[i].physicsBody, let bodyB = segments[i+1].physicsBody else { continue }
            let anchorPoint = CGPoint(
                x: (segments[i].position.x + segments[i+1].position.x) / 2,
                y: (segments[i].position.y + segments[i+1].position.y) / 2
            )
            let joint = SKPhysicsJointPin.joint(withBodyA: bodyA, bodyB: bodyB, anchor: anchorPoint)
            joint.shouldEnableLimits = true
            joint.lowerAngleLimit = -CGFloat.pi / 6
            joint.upperAngleLimit = CGFloat.pi / 6
            world.add(joint)
        }
        
        // Attach last segment to end anchor
        if let endBody = endAnchor.physicsBody, let lastBody = segments.last?.physicsBody {
            let joint = SKPhysicsJointPin.joint(withBodyA: lastBody, bodyB: endBody, anchor: endAnchor.position)
            world.add(joint)
        }
    }
}

// MARK: - Vehicle Wheel

class VehicleWheel: SKNode {
    let radius: CGFloat
    private var tireNode: SKShapeNode!
    
    init(radius: CGFloat, position: CGPoint) {
        self.radius = radius
        super.init()
        
        self.position = position
        self.zPosition = 15
        
        createTire()
        setupPhysics()
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func createTire() {
        // Outer tire (black rubber with tread)
        tireNode = SKShapeNode(circleOfRadius: radius)
        tireNode.fillColor = SKColor(red: 0.15, green: 0.15, blue: 0.15, alpha: 1.0)
        tireNode.strokeColor = SKColor(red: 0.1, green: 0.1, blue: 0.1, alpha: 1.0)
        tireNode.lineWidth = 2
        tireNode.zPosition = 0
        addChild(tireNode)
        
        // Tire tread pattern
        for i in 0..<12 {
            let angle = CGFloat(i) * (2 * .pi / 12)
            let tread = SKShapeNode(rectOf: CGSize(width: 4, height: 8))
            tread.fillColor = SKColor(red: 0.25, green: 0.25, blue: 0.25, alpha: 1.0)
            tread.strokeColor = .clear
            tread.position = CGPoint(x: cos(angle) * (radius - 5), y: sin(angle) * (radius - 5))
            tread.zRotation = angle
            tread.zPosition = 1
            tireNode.addChild(tread)
        }
        
        // Inner rim (metallic)
        let rimOuter = SKShapeNode(circleOfRadius: radius * 0.6)
        rimOuter.fillColor = SKColor(red: 0.7, green: 0.7, blue: 0.75, alpha: 1.0)
        rimOuter.strokeColor = SKColor(red: 0.5, green: 0.5, blue: 0.55, alpha: 1.0)
        rimOuter.lineWidth = 2
        rimOuter.zPosition = 2
        tireNode.addChild(rimOuter)
        
        // Rim detail ring
        let rimRing = SKShapeNode(circleOfRadius: radius * 0.5)
        rimRing.fillColor = SKColor(red: 0.85, green: 0.85, blue: 0.9, alpha: 1.0)
        rimRing.strokeColor = .clear
        rimRing.zPosition = 3
        tireNode.addChild(rimRing)
        
        // Hub cap center
        let hubCenter = SKShapeNode(circleOfRadius: radius * 0.25)
        hubCenter.fillColor = SKColor(red: 0.6, green: 0.6, blue: 0.65, alpha: 1.0)
        hubCenter.strokeColor = SKColor(red: 0.4, green: 0.4, blue: 0.45, alpha: 1.0)
        hubCenter.lineWidth = 1
        hubCenter.zPosition = 4
        tireNode.addChild(hubCenter)
        
        // Spokes (5-spoke alloy style)
        for i in 0..<5 {
            let angle = CGFloat(i) * (2 * .pi / 5)
            let spoke = SKShapeNode(rectOf: CGSize(width: 6, height: radius * 0.45))
            spoke.fillColor = SKColor(red: 0.75, green: 0.75, blue: 0.8, alpha: 1.0)
            spoke.strokeColor = SKColor(red: 0.5, green: 0.5, blue: 0.55, alpha: 1.0)
            spoke.lineWidth = 1
            spoke.position = CGPoint(x: cos(angle) * radius * 0.2, y: sin(angle) * radius * 0.2)
            spoke.zRotation = angle + .pi/2
            spoke.zPosition = 3.5
            tireNode.addChild(spoke)
        }
        
        // Center bolt
        let bolt = SKShapeNode(circleOfRadius: radius * 0.08)
        bolt.fillColor = SKColor(red: 0.3, green: 0.3, blue: 0.35, alpha: 1.0)
        bolt.strokeColor = .clear
        bolt.zPosition = 5
        tireNode.addChild(bolt)
    }
    
    private func setupPhysics() {
        physicsBody = SKPhysicsBody(circleOfRadius: radius)
        physicsBody?.categoryBitMask = PhysicsCategory.wheel
        physicsBody?.collisionBitMask = PhysicsCategory.ground | PhysicsCategory.bridge
        physicsBody?.contactTestBitMask = PhysicsCategory.ground | PhysicsCategory.coin | PhysicsCategory.fuel
        physicsBody?.friction = 1.0
        physicsBody?.restitution = 0.1
        physicsBody?.mass = 0.8
        physicsBody?.allowsRotation = true
        physicsBody?.usesPreciseCollisionDetection = true
    }
}

// MARK: - Vehicle Chassis

class VehicleChassis: SKNode {
    let chassisSize: CGSize
    private var bodyNode: SKShapeNode!
    
    init(size: CGSize, position: CGPoint) {
        self.chassisSize = size
        super.init()
        
        self.position = position
        self.zPosition = 10
        
        createCarBody()
        setupPhysics()
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func createCarBody() {
        let w = chassisSize.width
        let h = chassisSize.height
        
        // Main body shape (jeep/truck style)
        let bodyPath = CGMutablePath()
        bodyPath.move(to: CGPoint(x: -w/2, y: -h/3))
        bodyPath.addLine(to: CGPoint(x: -w/2, y: h/6))
        bodyPath.addQuadCurve(to: CGPoint(x: -w/2 + 15, y: h/3), control: CGPoint(x: -w/2, y: h/3))
        bodyPath.addLine(to: CGPoint(x: -w/5, y: h/3))
        bodyPath.addLine(to: CGPoint(x: -w/6, y: h/2 + 5))
        bodyPath.addLine(to: CGPoint(x: w/5, y: h/2 + 5))
        bodyPath.addLine(to: CGPoint(x: w/4, y: h/3))
        bodyPath.addLine(to: CGPoint(x: w/2 - 10, y: h/3))
        bodyPath.addQuadCurve(to: CGPoint(x: w/2, y: h/6), control: CGPoint(x: w/2, y: h/3))
        bodyPath.addLine(to: CGPoint(x: w/2, y: -h/3))
        bodyPath.closeSubpath()
        
        bodyNode = SKShapeNode(path: bodyPath)
        bodyNode.fillColor = SKColor(red: 0.9, green: 0.25, blue: 0.2, alpha: 1.0)
        bodyNode.strokeColor = SKColor(red: 0.6, green: 0.15, blue: 0.1, alpha: 1.0)
        bodyNode.lineWidth = 3
        bodyNode.zPosition = 0
        addChild(bodyNode)
        
        // Body highlight (top gradient effect)
        let highlight = SKShapeNode(rectOf: CGSize(width: w * 0.8, height: 4))
        highlight.fillColor = SKColor(red: 1.0, green: 0.5, blue: 0.4, alpha: 0.6)
        highlight.strokeColor = .clear
        highlight.position = CGPoint(x: 0, y: h/4)
        highlight.zPosition = 1
        bodyNode.addChild(highlight)
        
        // Shadow under body
        let shadow = SKShapeNode(rectOf: CGSize(width: w * 0.9, height: 3))
        shadow.fillColor = SKColor(red: 0.5, green: 0.1, blue: 0.05, alpha: 0.8)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: 0, y: -h/3 + 2)
        shadow.zPosition = 1
        bodyNode.addChild(shadow)
        
        // Cabin/Window area
        let windowPath = CGMutablePath()
        windowPath.move(to: CGPoint(x: -w/6 + 3, y: h/3 + 2))
        windowPath.addLine(to: CGPoint(x: -w/7, y: h/2))
        windowPath.addLine(to: CGPoint(x: w/6, y: h/2))
        windowPath.addLine(to: CGPoint(x: w/5 - 3, y: h/3 + 2))
        windowPath.closeSubpath()
        
        let window = SKShapeNode(path: windowPath)
        window.fillColor = SKColor(red: 0.5, green: 0.75, blue: 0.95, alpha: 0.9)
        window.strokeColor = SKColor(red: 0.3, green: 0.3, blue: 0.35, alpha: 1.0)
        window.lineWidth = 2
        window.zPosition = 2
        bodyNode.addChild(window)
        
        // Window glare
        let glare = SKShapeNode(rectOf: CGSize(width: 8, height: h/4))
        glare.fillColor = SKColor(white: 1.0, alpha: 0.3)
        glare.strokeColor = .clear
        glare.position = CGPoint(x: -w/8, y: h/2 - 5)
        glare.zRotation = 0.2
        glare.zPosition = 3
        bodyNode.addChild(glare)
        
        // Front headlight
        let headlightOuter = SKShapeNode(circleOfRadius: 8)
        headlightOuter.fillColor = SKColor(red: 0.95, green: 0.95, blue: 0.8, alpha: 1.0)
        headlightOuter.strokeColor = SKColor(red: 0.7, green: 0.7, blue: 0.6, alpha: 1.0)
        headlightOuter.lineWidth = 2
        headlightOuter.position = CGPoint(x: w/2 - 12, y: 0)
        headlightOuter.zPosition = 2
        bodyNode.addChild(headlightOuter)
        
        let headlightInner = SKShapeNode(circleOfRadius: 5)
        headlightInner.fillColor = SKColor(red: 1.0, green: 1.0, blue: 0.7, alpha: 1.0)
        headlightInner.strokeColor = .clear
        headlightInner.zPosition = 1
        headlightOuter.addChild(headlightInner)
        
        // Rear taillight
        let taillight = SKShapeNode(rectOf: CGSize(width: 6, height: 12), cornerRadius: 2)
        taillight.fillColor = SKColor(red: 0.8, green: 0.1, blue: 0.1, alpha: 1.0)
        taillight.strokeColor = SKColor(red: 0.5, green: 0.05, blue: 0.05, alpha: 1.0)
        taillight.lineWidth = 1
        taillight.position = CGPoint(x: -w/2 + 5, y: 0)
        taillight.zPosition = 2
        bodyNode.addChild(taillight)
        
        // Wheel wells (darker areas)
        let frontWell = SKShapeNode(rectOf: CGSize(width: 35, height: 10), cornerRadius: 3)
        frontWell.fillColor = SKColor(red: 0.2, green: 0.2, blue: 0.2, alpha: 0.8)
        frontWell.strokeColor = .clear
        frontWell.position = CGPoint(x: w/2 - 30, y: -h/3 + 3)
        frontWell.zPosition = 2
        bodyNode.addChild(frontWell)
        
        let rearWell = SKShapeNode(rectOf: CGSize(width: 35, height: 10), cornerRadius: 3)
        rearWell.fillColor = SKColor(red: 0.2, green: 0.2, blue: 0.2, alpha: 0.8)
        rearWell.strokeColor = .clear
        rearWell.position = CGPoint(x: -w/2 + 30, y: -h/3 + 3)
        rearWell.zPosition = 2
        bodyNode.addChild(rearWell)
        
        // Grill
        for i in 0..<3 {
            let grillBar = SKShapeNode(rectOf: CGSize(width: 3, height: 12))
            grillBar.fillColor = SKColor(red: 0.3, green: 0.3, blue: 0.35, alpha: 1.0)
            grillBar.strokeColor = .clear
            grillBar.position = CGPoint(x: w/2 - 25 + CGFloat(i) * 6, y: -5)
            grillBar.zPosition = 2
            bodyNode.addChild(grillBar)
        }
        
        // Side stripe (racing detail)
        let stripe = SKShapeNode(rectOf: CGSize(width: w * 0.5, height: 4))
        stripe.fillColor = SKColor(red: 1.0, green: 0.85, blue: 0.2, alpha: 1.0)
        stripe.strokeColor = .clear
        stripe.position = CGPoint(x: -5, y: -5)
        stripe.zPosition = 2
        bodyNode.addChild(stripe)
    }
    
    private func setupPhysics() {
        physicsBody = SKPhysicsBody(rectangleOf: chassisSize)
        physicsBody?.categoryBitMask = PhysicsCategory.car
        physicsBody?.collisionBitMask = PhysicsCategory.ground | PhysicsCategory.bridge | PhysicsCategory.boundary
        physicsBody?.contactTestBitMask = PhysicsCategory.boundary | PhysicsCategory.ground  // Detect ground contact for crash
        physicsBody?.mass = 8.0  // Very heavy = much harder to flip
        physicsBody?.friction = 0.3
        physicsBody?.restitution = 0.05  // Less bouncy
        physicsBody?.allowsRotation = true
        physicsBody?.angularDamping = 15.0  // Very high = strongly resists rotation
    }
}

// MARK: - Physics Vehicle

class PhysicsVehicle: SKNode {
    let chassis: VehicleChassis
    let frontWheel: VehicleWheel
    let rearWheel: VehicleWheel
    
    private var joints: [SKPhysicsJoint] = []
    
    // Reduced power values for smoother, stable controls
    let enginePower: CGFloat = 80
    let maxSpeed: CGFloat = 350
    let tiltPower: CGFloat = 120  // Very low = car stays stable
    
    init(at position: CGPoint) {
        let chassisSize = CGSize(width: 120, height: 50)
        let wheelRadius: CGFloat = 25
        
        chassis = VehicleChassis(size: chassisSize, position: position)
        
        let frontWheelPos = CGPoint(x: position.x + chassisSize.width/2 - wheelRadius, y: position.y - chassisSize.height/2 - 5)
        let rearWheelPos = CGPoint(x: position.x - chassisSize.width/2 + wheelRadius, y: position.y - chassisSize.height/2 - 5)
        
        frontWheel = VehicleWheel(radius: wheelRadius, position: frontWheelPos)
        rearWheel = VehicleWheel(radius: wheelRadius, position: rearWheelPos)
        
        super.init()
        
        addChild(chassis)
        addChild(frontWheel)
        addChild(rearWheel)
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func setupJoints(in world: SKPhysicsWorld) {
        guard let chassisBody = chassis.physicsBody,
              let frontBody = frontWheel.physicsBody,
              let rearBody = rearWheel.physicsBody else { return }
        
        // Front wheel suspension
        let frontSpring = SKPhysicsJointSpring.joint(
            withBodyA: chassisBody,
            bodyB: frontBody,
            anchorA: CGPoint(x: chassis.position.x + chassis.chassisSize.width/2 - frontWheel.radius, y: chassis.position.y - chassis.chassisSize.height/2),
            anchorB: frontWheel.position
        )
        frontSpring.damping = 3.0
        frontSpring.frequency = 4.0
        
        let frontPin = SKPhysicsJointPin.joint(
            withBodyA: chassisBody,
            bodyB: frontBody,
            anchor: frontWheel.position
        )
        frontPin.shouldEnableLimits = false
        
        // Rear wheel suspension
        let rearSpring = SKPhysicsJointSpring.joint(
            withBodyA: chassisBody,
            bodyB: rearBody,
            anchorA: CGPoint(x: chassis.position.x - chassis.chassisSize.width/2 + rearWheel.radius, y: chassis.position.y - chassis.chassisSize.height/2),
            anchorB: rearWheel.position
        )
        rearSpring.damping = 3.0
        rearSpring.frequency = 4.0
        
        let rearPin = SKPhysicsJointPin.joint(
            withBodyA: chassisBody,
            bodyB: rearBody,
            anchor: rearWheel.position
        )
        rearPin.shouldEnableLimits = false
        
        world.add(frontSpring)
        world.add(frontPin)
        world.add(rearSpring)
        world.add(rearPin)
        
        joints = [frontSpring, frontPin, rearSpring, rearPin]
    }
    
    func accelerate() {
        let rotation = chassis.zRotation
        let forceVector = CGVector(dx: cos(rotation) * enginePower, dy: sin(rotation) * enginePower * 0.2)
        
        // Gentler angular impulse for smoother wheel spin
        frontWheel.physicsBody?.applyAngularImpulse(-0.15)
        rearWheel.physicsBody?.applyAngularImpulse(-0.2)
        
        if let velocity = rearWheel.physicsBody?.velocity {
            if velocity.dx < maxSpeed {
                rearWheel.physicsBody?.applyImpulse(forceVector)
                frontWheel.physicsBody?.applyImpulse(CGVector(dx: forceVector.dx * 0.2, dy: forceVector.dy * 0.2))
            }
        }
    }
    
    func brake() {
        let rotation = chassis.zRotation
        let forceVector = CGVector(dx: -cos(rotation) * enginePower * 0.5, dy: -sin(rotation) * enginePower * 0.1)
        
        // Gentler braking
        frontWheel.physicsBody?.applyAngularImpulse(0.1)
        rearWheel.physicsBody?.applyAngularImpulse(0.1)
        
        if let velocity = rearWheel.physicsBody?.velocity {
            if velocity.dx > -maxSpeed * 0.3 {
                rearWheel.physicsBody?.applyImpulse(forceVector)
            }
        }
    }
    
    func tiltBack() {
        chassis.physicsBody?.applyTorque(tiltPower)
    }
    
    func tiltForward() {
        chassis.physicsBody?.applyTorque(-tiltPower)
    }
    
    var currentPosition: CGPoint {
        return chassis.position
    }
    
    var isFlipped: Bool {
        let rotation = abs(chassis.zRotation.toDegrees)
        return rotation > 120
    }
}

// MARK: - Terrain Generator

class TerrainGenerator {
    static func generateTerrain(startX: CGFloat, length: CGFloat, baseY: CGFloat, scene: SKScene) -> [SKNode] {
        var nodes: [SKNode] = []
        let segmentWidth: CGFloat = 60  // Medium width segments
        var currentX = startX
        var currentY = baseY
        var points: [CGPoint] = [CGPoint(x: currentX, y: currentY)]
        
        // Generate terrain points
        while currentX < startX + length {
            currentX += segmentWidth
            
            // Moderate height variation
            let heightChange = CGFloat.random(in: -30...45)
            currentY = max(130, min(370, currentY + heightChange))
            
            // Occasionally create hills
            if Int.random(in: 0...12) == 0 {
                currentY += CGFloat.random(in: 30...70)
            }
            
            points.append(CGPoint(x: currentX, y: currentY))
        }
        
        // Create ground segments
        for i in 0..<points.count - 1 {
            let groundNode = createGroundSegment(from: points[i], to: points[i + 1])
            nodes.append(groundNode)
        }
        
        return nodes
    }
    
    static func createGroundSegment(from start: CGPoint, to end: CGPoint) -> SKNode {
        let container = SKNode()
        container.zPosition = 1
        
        // Main dirt layer
        let dirtPath = CGMutablePath()
        dirtPath.move(to: start)
        dirtPath.addLine(to: end)
        dirtPath.addLine(to: CGPoint(x: end.x, y: -100))
        dirtPath.addLine(to: CGPoint(x: start.x, y: -100))
        dirtPath.closeSubpath()
        
        let dirtLayer = SKShapeNode(path: dirtPath)
        dirtLayer.fillColor = SKColor(red: 0.45, green: 0.32, blue: 0.18, alpha: 1.0)
        dirtLayer.strokeColor = .clear
        dirtLayer.zPosition = 0
        container.addChild(dirtLayer)
        
        // Rock/stone underlayer
        let rockPath = CGMutablePath()
        let rockOffset: CGFloat = 30
        rockPath.move(to: CGPoint(x: start.x, y: start.y - rockOffset))
        rockPath.addLine(to: CGPoint(x: end.x, y: end.y - rockOffset))
        rockPath.addLine(to: CGPoint(x: end.x, y: -100))
        rockPath.addLine(to: CGPoint(x: start.x, y: -100))
        rockPath.closeSubpath()
        
        let rockLayer = SKShapeNode(path: rockPath)
        rockLayer.fillColor = SKColor(red: 0.35, green: 0.3, blue: 0.25, alpha: 1.0)
        rockLayer.strokeColor = .clear
        rockLayer.zPosition = -1
        container.addChild(rockLayer)
        
        // Grass top layer
        let grassPath = CGMutablePath()
        grassPath.move(to: start)
        grassPath.addLine(to: end)
        grassPath.addLine(to: CGPoint(x: end.x, y: end.y - 12))
        grassPath.addLine(to: CGPoint(x: start.x, y: start.y - 12))
        grassPath.closeSubpath()
        
        let grassLayer = SKShapeNode(path: grassPath)
        grassLayer.fillColor = SKColor(red: 0.35, green: 0.6, blue: 0.25, alpha: 1.0)
        grassLayer.strokeColor = .clear
        grassLayer.zPosition = 2
        container.addChild(grassLayer)
        
        // Grass highlight
        let highlightPath = CGMutablePath()
        highlightPath.move(to: start)
        highlightPath.addLine(to: end)
        highlightPath.addLine(to: CGPoint(x: end.x, y: end.y - 4))
        highlightPath.addLine(to: CGPoint(x: start.x, y: start.y - 4))
        highlightPath.closeSubpath()
        
        let grassHighlight = SKShapeNode(path: highlightPath)
        grassHighlight.fillColor = SKColor(red: 0.45, green: 0.75, blue: 0.35, alpha: 1.0)
        grassHighlight.strokeColor = .clear
        grassHighlight.zPosition = 3
        container.addChild(grassHighlight)
        
        // Add grass blade details randomly
        let segmentLength = hypot(end.x - start.x, end.y - start.y)
        let numBlades = Int(segmentLength / 15)
        let angle = atan2(end.y - start.y, end.x - start.x)
        
        for i in 0..<numBlades {
            let t = CGFloat(i) / CGFloat(numBlades) + CGFloat.random(in: 0...0.05)
            let bladeX = start.x + (end.x - start.x) * t
            let bladeY = start.y + (end.y - start.y) * t
            
            let blade = SKShapeNode(rectOf: CGSize(width: 2, height: CGFloat.random(in: 6...12)))
            blade.fillColor = SKColor(red: CGFloat.random(in: 0.3...0.5), green: CGFloat.random(in: 0.55...0.75), blue: CGFloat.random(in: 0.2...0.35), alpha: 1.0)
            blade.strokeColor = .clear
            blade.position = CGPoint(x: bladeX, y: bladeY + 4)
            blade.zRotation = angle + CGFloat.random(in: -0.3...0.3)
            blade.zPosition = 4
            container.addChild(blade)
        }
        
        // Physics body follows the surface line
        let edgePath = CGMutablePath()
        edgePath.move(to: start)
        edgePath.addLine(to: end)
        
        container.physicsBody = SKPhysicsBody(edgeChainFrom: edgePath)
        container.physicsBody?.categoryBitMask = PhysicsCategory.ground
        container.physicsBody?.collisionBitMask = PhysicsCategory.wheel | PhysicsCategory.car | PhysicsCategory.bridge
        container.physicsBody?.friction = 0.8
        container.physicsBody?.restitution = 0.1
        
        return container
    }
    
    static func createBridgeAnchors(at position: CGPoint, width: CGFloat, scene: SKScene) -> (start: SKNode, end: SKNode) {
        // Stone pillar for start
        let startAnchor = SKNode()
        startAnchor.position = position
        startAnchor.zPosition = 4
        
        let startPillar = SKShapeNode(rectOf: CGSize(width: 25, height: 40), cornerRadius: 3)
        startPillar.fillColor = SKColor(red: 0.5, green: 0.45, blue: 0.4, alpha: 1.0)
        startPillar.strokeColor = SKColor(red: 0.35, green: 0.3, blue: 0.25, alpha: 1.0)
        startPillar.lineWidth = 2
        startAnchor.addChild(startPillar)
        
        // Pillar detail
        let startDetail = SKShapeNode(rectOf: CGSize(width: 20, height: 5))
        startDetail.fillColor = SKColor(red: 0.6, green: 0.55, blue: 0.5, alpha: 1.0)
        startDetail.strokeColor = .clear
        startDetail.position = CGPoint(x: 0, y: 12)
        startAnchor.addChild(startDetail)
        
        startAnchor.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: 25, height: 40))
        startAnchor.physicsBody?.isDynamic = false
        startAnchor.physicsBody?.categoryBitMask = PhysicsCategory.ground
        
        // End pillar
        let endAnchor = SKNode()
        endAnchor.position = CGPoint(x: position.x + width, y: position.y - 20)
        endAnchor.zPosition = 4
        
        let endPillar = SKShapeNode(rectOf: CGSize(width: 25, height: 40), cornerRadius: 3)
        endPillar.fillColor = SKColor(red: 0.5, green: 0.45, blue: 0.4, alpha: 1.0)
        endPillar.strokeColor = SKColor(red: 0.35, green: 0.3, blue: 0.25, alpha: 1.0)
        endPillar.lineWidth = 2
        endAnchor.addChild(endPillar)
        
        let endDetail = SKShapeNode(rectOf: CGSize(width: 20, height: 5))
        endDetail.fillColor = SKColor(red: 0.6, green: 0.55, blue: 0.5, alpha: 1.0)
        endDetail.strokeColor = .clear
        endDetail.position = CGPoint(x: 0, y: 12)
        endAnchor.addChild(endDetail)
        
        endAnchor.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: 25, height: 40))
        endAnchor.physicsBody?.isDynamic = false
        endAnchor.physicsBody?.categoryBitMask = PhysicsCategory.ground
        
        return (startAnchor, endAnchor)
    }
}

// MARK: - Hill Climb Game Scene

class HillClimbGameScene: SKScene, SKPhysicsContactDelegate {
    
    // Game objects
    var vehicle: PhysicsVehicle!
    var cameraNode: SKCameraNode!
    
    // Game state
    var distance: Int = 0
    var maxDistanceTraveled: CGFloat = 0
    var startingX: CGFloat = 0
    var fuel: CGFloat = 100
    var isGameOver = false
    var gameOverCallback: ((Int) -> Void)?
    
    // Controls
    var isAccelerating = false
    var isBraking = false
    var isTiltingBack = false
    var isTiltingForward = false
    
    // Terrain
    var terrainNodes: [SKNode] = []
    var lastTerrainX: CGFloat = 0
    var bridgeCount = 0
    
    // UI
    var distanceLabel: SKLabelNode!
    var fuelBar: SKShapeNode!
    var fuelBarFill: SKShapeNode!
    
    override func didMove(to view: SKView) {
        backgroundColor = SKColor(red: 0.4, green: 0.7, blue: 0.9, alpha: 1.0)
        
        physicsWorld.gravity = CGVector(dx: 0, dy: -9.8)
        physicsWorld.contactDelegate = self
        
        setupCamera()
        setupTerrain()
        setupVehicle()
        setupUI()
        setupBackground()
    }
    
    func setupCamera() {
        cameraNode = SKCameraNode()
        cameraNode.position = CGPoint(x: size.width / 2, y: size.height / 2)
        addChild(cameraNode)
        camera = cameraNode
    }
    
    func setupBackground() {
        // Sky gradient background
        let skyGradient = SKSpriteNode(texture: GraphicsHelper.createGradientTexture(
            size: CGSize(width: 2000, height: 600),
            colors: [
                SKColor(red: 0.3, green: 0.6, blue: 0.9, alpha: 1.0),
                SKColor(red: 0.6, green: 0.8, blue: 0.95, alpha: 1.0),
                SKColor(red: 0.95, green: 0.9, blue: 0.8, alpha: 1.0)
            ]
        ))
        skyGradient.position = CGPoint(x: 500, y: 300)
        skyGradient.zPosition = -100
        skyGradient.name = "sky"
        addChild(skyGradient)
        
        // Sun with glow
        let sunGlow = SKShapeNode(circleOfRadius: 60)
        sunGlow.fillColor = SKColor(red: 1.0, green: 0.95, blue: 0.7, alpha: 0.3)
        sunGlow.strokeColor = .clear
        sunGlow.position = CGPoint(x: 600, y: 350)
        sunGlow.zPosition = -90
        sunGlow.name = "sun"
        addChild(sunGlow)
        
        let sun = SKShapeNode(circleOfRadius: 35)
        sun.fillColor = SKColor(red: 1.0, green: 0.92, blue: 0.5, alpha: 1.0)
        sun.strokeColor = SKColor(red: 1.0, green: 0.85, blue: 0.3, alpha: 0.5)
        sun.lineWidth = 4
        sun.position = CGPoint(x: 600, y: 350)
        sun.zPosition = -89
        sun.name = "sun"
        addChild(sun)
        
        // Far mountains (light blue, parallax layer)
        for i in 0..<10 {
            let mountain = createMountain(at: CGPoint(x: CGFloat(i) * 200 - 100, y: 120), isFar: true)
            mountain.zPosition = -50
            mountain.name = "mountain_far"
            addChild(mountain)
        }
        
        // Near mountains (darker, closer parallax)
        for i in 0..<8 {
            let mountain = createMountain(at: CGPoint(x: CGFloat(i) * 280 + 50, y: 140), isFar: false)
            mountain.zPosition = -30
            mountain.name = "mountain_near"
            addChild(mountain)
        }
        
        // Fluffy clouds
        for i in 0..<6 {
            let cloud = createCloud(at: CGPoint(x: CGFloat(i) * 350 + CGFloat.random(in: -50...50), y: size.height - CGFloat.random(in: 30...120)))
            cloud.zPosition = -20
            cloud.name = "cloud"
            addChild(cloud)
        }
    }
    
    func createCloud(at position: CGPoint) -> SKNode {
        let cloud = SKNode()
        cloud.position = position
        
        // Multiple overlapping ellipses for fluffy cloud
        let puffPositions: [(x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat)] = [
            (0, 0, 80, 45),
            (-35, -5, 55, 35),
            (40, -5, 60, 38),
            (-15, 15, 50, 30),
            (25, 12, 45, 28)
        ]
        
        for puff in puffPositions {
            let puffNode = SKShapeNode(ellipseOf: CGSize(width: puff.w, height: puff.h))
            puffNode.fillColor = SKColor(white: 1.0, alpha: 0.9)
            puffNode.strokeColor = .clear
            puffNode.position = CGPoint(x: puff.x, y: puff.y)
            cloud.addChild(puffNode)
        }
        
        // Subtle shadow under cloud
        let shadow = SKShapeNode(ellipseOf: CGSize(width: 90, height: 20))
        shadow.fillColor = SKColor(white: 0.8, alpha: 0.3)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: 0, y: -25)
        cloud.addChild(shadow)
        
        return cloud
    }
    
    func createMountain(at position: CGPoint, isFar: Bool) -> SKNode {
        let mountain = SKNode()
        mountain.position = position
        
        let width = isFar ? CGFloat.random(in: 180...280) : CGFloat.random(in: 140...220)
        let height = isFar ? CGFloat.random(in: 120...180) : CGFloat.random(in: 100...160)
        
        // Mountain body
        let path = CGMutablePath()
        path.move(to: CGPoint(x: -width/2, y: 0))
        path.addLine(to: CGPoint(x: -width/6, y: height * 0.7))
        path.addLine(to: CGPoint(x: 0, y: height))
        path.addLine(to: CGPoint(x: width/5, y: height * 0.75))
        path.addLine(to: CGPoint(x: width/2, y: 0))
        path.closeSubpath()
        
        let mountainShape = SKShapeNode(path: path)
        if isFar {
            mountainShape.fillColor = SKColor(red: 0.55, green: 0.6, blue: 0.7, alpha: 0.7)
        } else {
            mountainShape.fillColor = SKColor(red: 0.4, green: 0.5, blue: 0.45, alpha: 0.85)
        }
        mountainShape.strokeColor = .clear
        mountain.addChild(mountainShape)
        
        // Snow cap on taller mountains
        if height > 140 {
            let snowPath = CGMutablePath()
            snowPath.move(to: CGPoint(x: -width/8, y: height * 0.8))
            snowPath.addLine(to: CGPoint(x: 0, y: height))
            snowPath.addLine(to: CGPoint(x: width/10, y: height * 0.82))
            snowPath.closeSubpath()
            
            let snow = SKShapeNode(path: snowPath)
            snow.fillColor = SKColor(white: 1.0, alpha: isFar ? 0.6 : 0.8)
            snow.strokeColor = .clear
            mountain.addChild(snow)
        }
        
        return mountain
    }
    
    func setupTerrain() {
        // Initial flat area for starting
        let startingPlatform = TerrainGenerator.createGroundSegment(
            from: CGPoint(x: -200, y: 200),
            to: CGPoint(x: 400, y: 200)
        )
        addChild(startingPlatform)
        terrainNodes.append(startingPlatform)
        
        // Generate initial terrain
        lastTerrainX = 400
        generateMoreTerrain()
    }
    
    func generateMoreTerrain() {
        let newTerrain = TerrainGenerator.generateTerrain(
            startX: lastTerrainX,
            length: 2000,
            baseY: 200,
            scene: self
        )
        
        for node in newTerrain {
            addChild(node)
            terrainNodes.append(node)
        }
        
        // Add a rope bridge occasionally
        if bridgeCount < 3 && Int.random(in: 0...2) == 0 {
            let bridgeX = lastTerrainX + CGFloat.random(in: 500...1500)
            let bridgeY: CGFloat = 250
            let bridgeWidth: CGFloat = 200
            
            let anchors = TerrainGenerator.createBridgeAnchors(
                at: CGPoint(x: bridgeX, y: bridgeY),
                width: bridgeWidth,
                scene: self
            )
            addChild(anchors.start)
            addChild(anchors.end)
            
            let bridge = RopeBridge(
                from: anchors.start.position,
                to: anchors.end.position,
                segmentCount: 8
            )
            addChild(bridge)
            bridge.attachToWorld(physicsWorld, startAnchor: anchors.start, endAnchor: anchors.end)
            bridgeCount += 1
        }
        
        // Add coins - spawn high above terrain so they're always collectible
        for _ in 0..<5 {
            let coinX = lastTerrainX + CGFloat.random(in: 100...1800)
            let coinY = CGFloat.random(in: 380...480)  // Higher Y = above ground
            addCoin(at: CGPoint(x: coinX, y: coinY))
        }
        
        // Add fuel cans - spawn above terrain
        let fuelX = lastTerrainX + CGFloat.random(in: 500...1500)
        addFuelCan(at: CGPoint(x: fuelX, y: 420))  // Higher Y = above ground
        
        lastTerrainX += 2000
    }
    
    func addCoin(at position: CGPoint) {
        let coinContainer = SKNode()
        coinContainer.position = position
        coinContainer.zPosition = 8
        coinContainer.name = "coin"
        
        // Outer gold ring
        let outerRing = SKShapeNode(circleOfRadius: 18)
        outerRing.fillColor = SKColor(red: 0.85, green: 0.65, blue: 0.15, alpha: 1.0)
        outerRing.strokeColor = SKColor(red: 0.6, green: 0.45, blue: 0.1, alpha: 1.0)
        outerRing.lineWidth = 2
        coinContainer.addChild(outerRing)
        
        // Inner gold coin
        let innerCoin = SKShapeNode(circleOfRadius: 14)
        innerCoin.fillColor = SKColor(red: 1.0, green: 0.85, blue: 0.3, alpha: 1.0)
        innerCoin.strokeColor = .clear
        innerCoin.zPosition = 1
        coinContainer.addChild(innerCoin)
        
        // Dollar sign
        let dollarSign = SKLabelNode(text: "$")
        dollarSign.fontName = "AvenirNext-Bold"
        dollarSign.fontSize = 16
        dollarSign.fontColor = SKColor(red: 0.7, green: 0.5, blue: 0.1, alpha: 1.0)
        dollarSign.verticalAlignmentMode = .center
        dollarSign.horizontalAlignmentMode = .center
        dollarSign.zPosition = 2
        coinContainer.addChild(dollarSign)
        
        // Shine highlight
        let shine = SKShapeNode(ellipseOf: CGSize(width: 8, height: 12))
        shine.fillColor = SKColor(white: 1.0, alpha: 0.6)
        shine.strokeColor = .clear
        shine.position = CGPoint(x: -5, y: 5)
        shine.zRotation = 0.3
        shine.zPosition = 3
        coinContainer.addChild(shine)
        
        // Floating animation
        let floatUp = SKAction.moveBy(x: 0, y: 8, duration: 0.8)
        let floatDown = SKAction.moveBy(x: 0, y: -8, duration: 0.8)
        floatUp.timingMode = .easeInEaseOut
        floatDown.timingMode = .easeInEaseOut
        let floatSequence = SKAction.sequence([floatUp, floatDown])
        coinContainer.run(SKAction.repeatForever(floatSequence))
        
        // Sparkle effect
        let sparkle = SKAction.sequence([
            SKAction.fadeAlpha(to: 0.7, duration: 0.3),
            SKAction.fadeAlpha(to: 1.0, duration: 0.3)
        ])
        innerCoin.run(SKAction.repeatForever(sparkle))
        
        coinContainer.physicsBody = SKPhysicsBody(circleOfRadius: 18)
        coinContainer.physicsBody?.categoryBitMask = PhysicsCategory.coin
        coinContainer.physicsBody?.collisionBitMask = 0
        coinContainer.physicsBody?.contactTestBitMask = PhysicsCategory.wheel | PhysicsCategory.car
        coinContainer.physicsBody?.isDynamic = false
        
        addChild(coinContainer)
    }
    
    func addFuelCan(at position: CGPoint) {
        let fuelContainer = SKNode()
        fuelContainer.position = position
        fuelContainer.zPosition = 8
        fuelContainer.name = "fuel"
        
        // Can body
        let canBody = SKShapeNode(rectOf: CGSize(width: 28, height: 38), cornerRadius: 4)
        canBody.fillColor = SKColor(red: 0.85, green: 0.15, blue: 0.15, alpha: 1.0)
        canBody.strokeColor = SKColor(red: 0.5, green: 0.1, blue: 0.1, alpha: 1.0)
        canBody.lineWidth = 2
        fuelContainer.addChild(canBody)
        
        // Can highlight
        let highlight = SKShapeNode(rectOf: CGSize(width: 6, height: 30), cornerRadius: 2)
        highlight.fillColor = SKColor(red: 1.0, green: 0.4, blue: 0.4, alpha: 0.5)
        highlight.strokeColor = .clear
        highlight.position = CGPoint(x: -8, y: 0)
        fuelContainer.addChild(highlight)
        
        // Handle
        let handle = SKShapeNode(rectOf: CGSize(width: 8, height: 10), cornerRadius: 2)
        handle.fillColor = SKColor(red: 0.3, green: 0.3, blue: 0.35, alpha: 1.0)
        handle.strokeColor = SKColor(red: 0.2, green: 0.2, blue: 0.25, alpha: 1.0)
        handle.lineWidth = 1
        handle.position = CGPoint(x: 0, y: 22)
        fuelContainer.addChild(handle)
        
        // Spout
        let spout = SKShapeNode(rectOf: CGSize(width: 6, height: 12), cornerRadius: 1)
        spout.fillColor = SKColor(red: 0.4, green: 0.4, blue: 0.45, alpha: 1.0)
        spout.strokeColor = .clear
        spout.position = CGPoint(x: 10, y: 18)
        spout.zRotation = 0.3
        fuelContainer.addChild(spout)
        
        // Fuel icon
        let fuelIcon = SKLabelNode(text: "⛽")
        fuelIcon.fontSize = 14
        fuelIcon.verticalAlignmentMode = .center
        fuelIcon.horizontalAlignmentMode = .center
        fuelIcon.position = CGPoint(x: 0, y: -2)
        fuelIcon.zPosition = 1
        fuelContainer.addChild(fuelIcon)
        
        // Glow effect
        let glow = SKShapeNode(circleOfRadius: 25)
        glow.fillColor = SKColor(red: 0.0, green: 1.0, blue: 0.3, alpha: 0.2)
        glow.strokeColor = .clear
        glow.zPosition = -1
        fuelContainer.addChild(glow)
        
        // Pulsing animation
        let pulseOut = SKAction.scale(to: 1.15, duration: 0.5)
        let pulseIn = SKAction.scale(to: 1.0, duration: 0.5)
        pulseOut.timingMode = .easeInEaseOut
        pulseIn.timingMode = .easeInEaseOut
        let pulseSequence = SKAction.sequence([pulseOut, pulseIn])
        glow.run(SKAction.repeatForever(pulseSequence))
        
        fuelContainer.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: 28, height: 38))
        fuelContainer.physicsBody?.categoryBitMask = PhysicsCategory.fuel
        fuelContainer.physicsBody?.collisionBitMask = 0
        fuelContainer.physicsBody?.contactTestBitMask = PhysicsCategory.wheel | PhysicsCategory.car
        fuelContainer.physicsBody?.isDynamic = false
        
        addChild(fuelContainer)
    }
    
    func setupVehicle() {
        let startPos = CGPoint(x: 100, y: 300)
        startingX = startPos.x
        vehicle = PhysicsVehicle(at: startPos)
        addChild(vehicle)
        vehicle.setupJoints(in: physicsWorld)
    }
    
    func setupUI() {
        // Distance panel background
        let distancePanel = SKShapeNode(rectOf: CGSize(width: 140, height: 45), cornerRadius: 10)
        distancePanel.fillColor = SKColor(white: 0.0, alpha: 0.6)
        distancePanel.strokeColor = SKColor(white: 1.0, alpha: 0.3)
        distancePanel.lineWidth = 2
        distancePanel.position = CGPoint(x: size.width/2 - 90, y: size.height/2 - 45)
        distancePanel.zPosition = 99
        cameraNode.addChild(distancePanel)
        
        // Distance icon
        let distanceIcon = SKLabelNode(text: "📍")
        distanceIcon.fontSize = 18
        distanceIcon.position = CGPoint(x: size.width/2 - 140, y: size.height/2 - 52)
        distanceIcon.zPosition = 100
        cameraNode.addChild(distanceIcon)
        
        // Distance label with shadow
        let distanceShadow = SKLabelNode(text: "0 m")
        distanceShadow.fontName = "AvenirNext-Heavy"
        distanceShadow.fontSize = 26
        distanceShadow.fontColor = SKColor(white: 0.0, alpha: 0.5)
        distanceShadow.position = CGPoint(x: size.width/2 - 88, y: size.height/2 - 56)
        distanceShadow.zPosition = 99.5
        distanceShadow.name = "distanceShadow"
        cameraNode.addChild(distanceShadow)
        
        distanceLabel = SKLabelNode(text: "0 m")
        distanceLabel.fontName = "AvenirNext-Heavy"
        distanceLabel.fontSize = 26
        distanceLabel.fontColor = .white
        distanceLabel.position = CGPoint(x: size.width/2 - 90, y: size.height/2 - 54)
        distanceLabel.zPosition = 100
        cameraNode.addChild(distanceLabel)
        
        // Fuel panel background
        let fuelPanel = SKShapeNode(rectOf: CGSize(width: 180, height: 35), cornerRadius: 8)
        fuelPanel.fillColor = SKColor(white: 0.0, alpha: 0.6)
        fuelPanel.strokeColor = SKColor(white: 1.0, alpha: 0.3)
        fuelPanel.lineWidth = 2
        fuelPanel.position = CGPoint(x: -size.width/2 + 110, y: size.height/2 - 45)
        fuelPanel.zPosition = 99
        cameraNode.addChild(fuelPanel)
        
        // Fuel icon
        let fuelIcon = SKLabelNode(text: "⛽")
        fuelIcon.fontSize = 18
        fuelIcon.position = CGPoint(x: -size.width/2 + 35, y: size.height/2 - 52)
        fuelIcon.zPosition = 100
        cameraNode.addChild(fuelIcon)
        
        // Fuel bar background
        fuelBar = SKShapeNode(rectOf: CGSize(width: 130, height: 18), cornerRadius: 6)
        fuelBar.fillColor = SKColor(white: 0.2, alpha: 0.9)
        fuelBar.strokeColor = SKColor(white: 0.5, alpha: 0.8)
        fuelBar.lineWidth = 2
        fuelBar.position = CGPoint(x: -size.width/2 + 125, y: size.height/2 - 45)
        fuelBar.zPosition = 100
        cameraNode.addChild(fuelBar)
        
        // Fuel bar fill with gradient effect
        fuelBarFill = SKShapeNode(rectOf: CGSize(width: 122, height: 12), cornerRadius: 4)
        fuelBarFill.fillColor = SKColor(red: 0.2, green: 0.9, blue: 0.3, alpha: 1.0)
        fuelBarFill.strokeColor = .clear
        fuelBarFill.position = CGPoint(x: -size.width/2 + 125, y: size.height/2 - 45)
        fuelBarFill.zPosition = 101
        cameraNode.addChild(fuelBarFill)
        
        // Fuel bar shine
        let fuelShine = SKShapeNode(rectOf: CGSize(width: 118, height: 4), cornerRadius: 2)
        fuelShine.fillColor = SKColor(white: 1.0, alpha: 0.3)
        fuelShine.strokeColor = .clear
        fuelShine.position = CGPoint(x: -size.width/2 + 125, y: size.height/2 - 42)
        fuelShine.zPosition = 102
        cameraNode.addChild(fuelShine)
    }
    
    override func update(_ currentTime: TimeInterval) {
        guard !isGameOver else { return }
        
        // Handle controls
        if isAccelerating && fuel > 0 {
            vehicle.accelerate()
            fuel -= 0.1
        }
        if isBraking {
            vehicle.brake()
        }
        if isTiltingBack {
            vehicle.tiltBack()
        }
        if isTiltingForward {
            vehicle.tiltForward()
        }
        
        // Update camera to follow vehicle
        let targetX = vehicle.currentPosition.x + 150
        let targetY = max(vehicle.currentPosition.y + 50, size.height / 2)
        cameraNode.position = CGPoint(x: targetX, y: targetY)
        
        // Update distance - track furthest point reached from start
        let currentDistance = vehicle.currentPosition.x - startingX
        if currentDistance > maxDistanceTraveled {
            maxDistanceTraveled = currentDistance
        }
        let newDistance = max(0, Int(maxDistanceTraveled / 10))
        if newDistance != distance {
            distance = newDistance
            distanceLabel.text = "\(distance) m"
            // Update shadow too
            if let shadow = cameraNode.childNode(withName: "distanceShadow") as? SKLabelNode {
                shadow.text = "\(distance) m"
            }
        }
        
        // Update fuel bar
        let fuelPercent = fuel / 100
        fuelBarFill.xScale = max(0.01, fuelPercent)
        if fuel < 30 {
            fuelBarFill.fillColor = .red
        } else if fuel < 60 {
            fuelBarFill.fillColor = .yellow
        } else {
            fuelBarFill.fillColor = .green
        }
        
        // Generate more terrain as needed
        if vehicle.currentPosition.x > lastTerrainX - 1000 {
            generateMoreTerrain()
        }
        
        // Check game over conditions
        if fuel <= 0 || vehicle.isFlipped || vehicle.currentPosition.y < -50 {
            triggerGameOver()
        }
        
        // Move background elements with parallax
        enumerateChildNodes(withName: "cloud") { node, _ in
            if node.position.x < self.cameraNode.position.x - self.size.width {
                node.position.x += self.size.width * 2
            }
        }
    }
    
    func triggerGameOver() {
        guard !isGameOver else { return }
        isGameOver = true
        HapticManager.shared.hillClimbCrash()
        
        // Stop vehicle
        vehicle.chassis.physicsBody?.velocity = .zero
        vehicle.frontWheel.physicsBody?.velocity = .zero
        vehicle.rearWheel.physicsBody?.velocity = .zero
        
        // Show game over
        let gameOverLabel = SKLabelNode(text: "GAME OVER")
        gameOverLabel.fontName = "AvenirNext-Bold"
        gameOverLabel.fontSize = 48
        gameOverLabel.fontColor = .red
        gameOverLabel.position = CGPoint(x: 0, y: 50)
        gameOverLabel.zPosition = 200
        cameraNode.addChild(gameOverLabel)
        
        let finalScore = SKLabelNode(text: "Distance: \(distance) m")
        finalScore.fontName = "AvenirNext-Bold"
        finalScore.fontSize = 32
        finalScore.fontColor = .white
        finalScore.position = CGPoint(x: 0, y: -20)
        finalScore.zPosition = 200
        cameraNode.addChild(finalScore)
        
        // Call callback after delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            self?.gameOverCallback?(self?.distance ?? 0)
        }
    }
    
    func didBegin(_ contact: SKPhysicsContact) {
        guard !isGameOver else { return }
        
        let nodeA = contact.bodyA.node
        let nodeB = contact.bodyB.node
        
        let categoryA = contact.bodyA.categoryBitMask
        let categoryB = contact.bodyB.categoryBitMask
        
        // Check if chassis (car body) hit the ground - CRASH!
        let carHitGround = (categoryA == PhysicsCategory.car && categoryB == PhysicsCategory.ground) ||
                          (categoryA == PhysicsCategory.ground && categoryB == PhysicsCategory.car)
        
        if carHitGround {
            // Car body touched ground - game over!
            triggerGameOver()
            return
        }
        
        // Coin collection
        if nodeA?.name == "coin" {
            collectCoin(nodeA!)
        } else if nodeB?.name == "coin" {
            collectCoin(nodeB!)
        }
        
        // Fuel collection
        if nodeA?.name == "fuel" {
            collectFuel(nodeA!)
        } else if nodeB?.name == "fuel" {
            collectFuel(nodeB!)
        }
    }
    
    func collectCoin(_ coin: SKNode) {
        // Bonus distance (add 500 to the raw distance, which equals 50m)
        maxDistanceTraveled += 500
        distance = Int(maxDistanceTraveled / 10)
        distanceLabel.text = "\(distance) m"
        if let shadow = cameraNode.childNode(withName: "distanceShadow") as? SKLabelNode {
            shadow.text = "\(distance) m"
        }
        coin.removeFromParent()
        HapticManager.shared.hillClimbCollect()
        
        // Visual feedback
        let popup = SKLabelNode(text: "+50")
        popup.fontName = "AvenirNext-Bold"
        popup.fontSize = 20
        popup.fontColor = .yellow
        popup.position = coin.position
        popup.zPosition = 150
        addChild(popup)
        
        let moveUp = SKAction.moveBy(x: 0, y: 50, duration: 0.5)
        let fadeOut = SKAction.fadeOut(withDuration: 0.5)
        popup.run(SKAction.sequence([SKAction.group([moveUp, fadeOut]), SKAction.removeFromParent()]))
    }
    
    func collectFuel(_ fuelCan: SKNode) {
        fuel = min(100, fuel + 30)
        fuelCan.removeFromParent()
        HapticManager.shared.hillClimbCollect()
        
        // Visual feedback
        let popup = SKLabelNode(text: "+FUEL")
        popup.fontName = "AvenirNext-Bold"
        popup.fontSize = 20
        popup.fontColor = .green
        popup.position = fuelCan.position
        popup.zPosition = 150
        addChild(popup)
        
        let moveUp = SKAction.moveBy(x: 0, y: 50, duration: 0.5)
        let fadeOut = SKAction.fadeOut(withDuration: 0.5)
        popup.run(SKAction.sequence([SKAction.group([moveUp, fadeOut]), SKAction.removeFromParent()]))
    }
    
    // Touch handling
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let location = touch.location(in: cameraNode)
            
            // Left side = brake/reverse, Right side = accelerate
            // Top = tilt back, Bottom = tilt forward
            if location.x < 0 {
                if location.y > 0 {
                    isTiltingBack = true
                } else {
                    isBraking = true
                }
            } else {
                if location.y > 0 {
                    isTiltingForward = true
                } else {
                    isAccelerating = true
                }
            }
        }
    }
    
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let location = touch.location(in: cameraNode)
            
            if location.x < 0 {
                isTiltingBack = false
                isBraking = false
            } else {
                isTiltingForward = false
                isAccelerating = false
            }
        }
    }
    
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        isAccelerating = false
        isBraking = false
        isTiltingBack = false
        isTiltingForward = false
    }
}

// MARK: - SpriteKit View Representable

struct HillClimbSpriteView: UIViewRepresentable {
    let onGameFinished: (Int) -> Void
    
    func makeUIView(context: Context) -> SKView {
        let view = SKView()
        view.ignoresSiblingOrder = true
        view.showsFPS = false
        view.showsNodeCount = false
        
        let scene = HillClimbGameScene(size: CGSize(width: 800, height: 400))
        scene.scaleMode = .aspectFill
        scene.gameOverCallback = onGameFinished
        view.presentScene(scene)
        
        return view
    }
    
    func updateUIView(_ uiView: SKView, context: Context) {}
}

// MARK: - Landscape Forcing View Controller

class LandscapeHostingController<Content: View>: UIHostingController<Content> {
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return .landscape
    }
    
    override var preferredInterfaceOrientationForPresentation: UIInterfaceOrientation {
        return .landscapeRight
    }
    
    override var shouldAutorotate: Bool {
        return true
    }
}

struct LandscapeWrapper<Content: View>: UIViewControllerRepresentable {
    let content: Content
    
    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }
    
    func makeUIViewController(context: Context) -> LandscapeHostingController<Content> {
        let controller = LandscapeHostingController(rootView: content)
        controller.view.backgroundColor = .clear
        return controller
    }
    
    func updateUIViewController(_ uiViewController: LandscapeHostingController<Content>, context: Context) {
        uiViewController.rootView = content
    }
}

// MARK: - Orientation Helper

class OrientationHelper {
    static func forceLandscape() {
        AppDelegate.allowLandscape = true
        
        // Use iOS 16+ API for orientation change
        if #available(iOS 16.0, *) {
            guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return }
            
            windowScene.requestGeometryUpdate(.iOS(interfaceOrientations: .landscapeRight)) { error in
                print("Landscape orientation request error: \(error.localizedDescription)")
            }
            
            // Also tell the root view controller to update
            windowScene.windows.first?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
        }
        
        // Trigger rotation update
        UIViewController.attemptRotationToDeviceOrientation()
    }
    
    static func restorePortrait() {
        AppDelegate.allowLandscape = false
        
        // Use iOS 16+ API for orientation change
        if #available(iOS 16.0, *) {
            guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return }
            
            windowScene.requestGeometryUpdate(.iOS(interfaceOrientations: .portrait)) { error in
                print("Portrait orientation request error: \(error.localizedDescription)")
            }
            
            // Also tell the root view controller to update
            windowScene.windows.first?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
        }
        
        // Trigger rotation update
        UIViewController.attemptRotationToDeviceOrientation()
    }
}

// MARK: - Landscape Game Container

struct HillClimbLandscapeContainer: View {
    let gameMode: GameMode?
    let onGameFinished: ((Int) -> Void)?
    @Environment(\.dismiss) var dismiss
    
    init(gameMode: GameMode?, onGameFinished: ((Int) -> Void)?) {
        self.gameMode = gameMode
        self.onGameFinished = onGameFinished
        
        // Force landscape immediately on init
        OrientationHelper.forceLandscape()
    }
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            HillClimbGameContent(gameMode: gameMode, onGameFinished: onGameFinished, dismiss: dismiss)
        }
        .onAppear {
            // Ensure landscape is enforced
            OrientationHelper.forceLandscape()
        }
        .onDisappear {
            // Restore portrait when leaving
            OrientationHelper.restorePortrait()
        }
    }
}

struct HillClimbGameContent: View {
    let gameMode: GameMode?
    let onGameFinished: ((Int) -> Void)?
    let dismiss: DismissAction
    
    @State private var score: Int = 0
    @State private var isGameOver = false
    
    var body: some View {
        ZStack {
            // Game View - always landscape
            HillClimbSpriteView { finalScore in
                score = finalScore
                isGameOver = true
                onGameFinished?(finalScore)
            }
            .ignoresSafeArea()
            
            // HUD Overlay
            VStack {
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 32))
                            .foregroundColor(.white.opacity(0.8))
                            .shadow(radius: 3)
                    }
                    .padding()
                    
                    Spacer()
                }
                
                Spacer()
                
                // Control hints - always visible in landscape
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Image(systemName: "arrow.up.left")
                            Text("Tilt Back")
                        }
                        HStack {
                            Image(systemName: "arrow.down.left")
                            Text("Brake")
                        }
                    }
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.7))
                    .padding()
                    
                    Spacer()
                    
                    VStack(alignment: .trailing, spacing: 4) {
                        HStack {
                            Text("Tilt Forward")
                            Image(systemName: "arrow.up.right")
                        }
                        HStack {
                            Text("Gas")
                            Image(systemName: "arrow.down.right")
                        }
                    }
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.7))
                    .padding()
                }
            }
            
            // Game Over Overlay (offline mode only)
            if isGameOver && onGameFinished == nil {
                ZStack {
                    Color.black.opacity(0.8)
                        .ignoresSafeArea()
                    
                    VStack(spacing: 20) {
                        Text("GAME OVER")
                            .font(.system(size: 42, weight: .black))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.red, .orange],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                        
                        Text("Distance: \(score) m")
                            .font(.system(size: 32, weight: .bold))
                            .foregroundColor(.white)
                        
                        Button(action: { dismiss() }) {
                            Text("EXIT")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 150, height: 50)
                                .background(
                                    Capsule()
                                        .fill(Color.blue)
                                )
                        }
                        .padding(.top, 20)
                    }
                }
            }
        }
        .statusBarHidden(true)
    }
}

// MARK: - Online Entry Point

struct HillClimbOnlineView: View {
    let gameMode: GameMode
    @EnvironmentObject var userManager: UserManager
    
    init(gameMode: GameMode) {
        self.gameMode = gameMode
        // Force landscape immediately before view is even shown
        AppDelegate.allowLandscape = true
    }
    
    var body: some View {
        AsyncGameWrapper(gameType: "hill_climb", gameMode: gameMode) { onFinished in
            HillClimbLandscapeContainer(gameMode: gameMode, onGameFinished: onFinished)
        }
        .onAppear {
            // Ensure landscape when game view appears
            OrientationHelper.forceLandscape()
        }
        .onDisappear {
            // Restore portrait when leaving entirely
            OrientationHelper.restorePortrait()
        }
    }
}

// MARK: - Preview

#Preview {
    HillClimbLandscapeContainer(gameMode: nil, onGameFinished: nil)
}
