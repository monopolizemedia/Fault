//
//  HapticManager.swift
//  ArenaStake
//
//  Centralized haptic feedback manager for all games
//

import UIKit
import CoreHaptics

class HapticManager {
    static let shared = HapticManager()
    
    private var engine: CHHapticEngine?
    private let impactLight = UIImpactFeedbackGenerator(style: .light)
    private let impactMedium = UIImpactFeedbackGenerator(style: .medium)
    private let impactHeavy = UIImpactFeedbackGenerator(style: .heavy)
    private let impactSoft = UIImpactFeedbackGenerator(style: .soft)
    private let impactRigid = UIImpactFeedbackGenerator(style: .rigid)
    private let selectionFeedback = UISelectionFeedbackGenerator()
    private let notificationFeedback = UINotificationFeedbackGenerator()
    
    private init() {
        prepareHaptics()
    }
    
    private func prepareHaptics() {
        impactLight.prepare()
        impactMedium.prepare()
        impactHeavy.prepare()
        impactSoft.prepare()
        impactRigid.prepare()
        selectionFeedback.prepare()
        notificationFeedback.prepare()
        
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        
        do {
            engine = try CHHapticEngine()
            try engine?.start()
        } catch {
            print("Haptic engine error: \(error)")
        }
    }
    
    // MARK: - Basic Haptics
    
    func lightImpact() {
        impactLight.impactOccurred()
    }
    
    func mediumImpact() {
        impactMedium.impactOccurred()
    }
    
    func heavyImpact() {
        impactHeavy.impactOccurred()
    }
    
    func softImpact() {
        impactSoft.impactOccurred()
    }
    
    func rigidImpact() {
        impactRigid.impactOccurred()
    }
    
    func selection() {
        selectionFeedback.selectionChanged()
    }
    
    func success() {
        notificationFeedback.notificationOccurred(.success)
    }
    
    func warning() {
        notificationFeedback.notificationOccurred(.warning)
    }
    
    func error() {
        notificationFeedback.notificationOccurred(.error)
    }
    
    // MARK: - Dino Dash Haptics
    
    /// Light tap for jumping
    func dinoJump() {
        impactMedium.impactOccurred(intensity: 0.7)
    }
    
    /// Heavy impact when landing
    func dinoLand() {
        impactHeavy.impactOccurred(intensity: 0.5)
    }
    
    /// Sharp impact when hitting obstacle
    func dinoCrash() {
        impactRigid.impactOccurred(intensity: 1.0)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.notificationFeedback.notificationOccurred(.error)
        }
    }
    
    /// Light feedback for scoring
    func dinoScore() {
        impactLight.impactOccurred(intensity: 0.4)
    }
    
    // MARK: - Flappy Frenzy Haptics
    
    /// Quick light tap for each flap
    func flappyFlap() {
        impactSoft.impactOccurred(intensity: 0.6)
    }
    
    /// Pass through pipe successfully
    func flappyScore() {
        impactLight.impactOccurred(intensity: 0.5)
    }
    
    /// Hit pipe or ground
    func flappyCrash() {
        impactRigid.impactOccurred(intensity: 1.0)
        notificationFeedback.notificationOccurred(.error)
    }
    
    // MARK: - Hooping (Basketball) Haptics
    
    /// Drag/aim the ball
    func hoopingAim() {
        selectionFeedback.selectionChanged()
    }
    
    /// Release/shoot the ball
    func hoopingShoot() {
        impactMedium.impactOccurred(intensity: 0.8)
    }
    
    /// Ball hits rim
    func hoopingRimHit() {
        impactRigid.impactOccurred(intensity: 0.6)
    }
    
    /// Score! Ball goes in
    func hoopingScore() {
        notificationFeedback.notificationOccurred(.success)
    }
    
    /// Miss the hoop
    func hoopingMiss() {
        impactSoft.impactOccurred(intensity: 0.3)
    }
    
    // MARK: - Blocks Haptics
    
    /// Pick up a block piece
    func blocksPickup() {
        impactLight.impactOccurred(intensity: 0.4)
    }
    
    /// Drag block piece
    func blocksDrag() {
        selectionFeedback.selectionChanged()
    }
    
    /// Place block piece
    func blocksPlace() {
        impactMedium.impactOccurred(intensity: 0.6)
    }
    
    /// Clear a row or column
    func blocksClear() {
        impactHeavy.impactOccurred(intensity: 0.8)
    }
    
    /// Multiple rows/columns cleared (combo)
    func blocksCombo() {
        playPattern([
            (0.0, 0.6),
            (0.08, 0.8),
            (0.16, 1.0)
        ])
    }
    
    /// Invalid placement
    func blocksInvalid() {
        notificationFeedback.notificationOccurred(.warning)
    }
    
    /// Game over
    func blocksGameOver() {
        notificationFeedback.notificationOccurred(.error)
    }
    
    // MARK: - Trivia Duel Haptics
    
    /// Select an answer
    func triviaSelect() {
        impactMedium.impactOccurred(intensity: 0.5)
    }
    
    /// Correct answer
    func triviaCorrect() {
        notificationFeedback.notificationOccurred(.success)
    }
    
    /// Wrong answer
    func triviaWrong() {
        notificationFeedback.notificationOccurred(.error)
    }
    
    /// Timer running low
    func triviaTimerWarning() {
        impactLight.impactOccurred(intensity: 0.3)
    }
    
    /// Time's up
    func triviaTimeUp() {
        impactRigid.impactOccurred(intensity: 0.8)
    }
    
    // MARK: - Hill Climb Haptics
    
    /// Engine rumble (continuous)
    func hillClimbEngine(intensity: CGFloat) {
        impactSoft.impactOccurred(intensity: min(1.0, intensity))
    }
    
    /// Wheels hit bump
    func hillClimbBump() {
        impactMedium.impactOccurred(intensity: 0.7)
    }
    
    /// Land after air time
    func hillClimbLand(velocity: CGFloat) {
        let intensity = min(1.0, velocity / 500)
        impactHeavy.impactOccurred(intensity: intensity)
    }
    
    /// Flip in air
    func hillClimbFlip() {
        notificationFeedback.notificationOccurred(.success)
    }
    
    /// Crash/flip over
    func hillClimbCrash() {
        impactRigid.impactOccurred(intensity: 1.0)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.notificationFeedback.notificationOccurred(.error)
        }
    }
    
    /// Collect fuel/coin
    func hillClimbCollect() {
        impactLight.impactOccurred(intensity: 0.5)
    }
    
    // MARK: - Balls Haptics
    
    /// Tap to jump
    func ballsJump() {
        impactMedium.impactOccurred(intensity: 0.6)
    }
    
    /// Land on platform
    func ballsLand() {
        impactSoft.impactOccurred(intensity: 0.4)
    }
    
    /// Fall through platform
    func ballsFallThrough() {
        impactLight.impactOccurred(intensity: 0.3)
    }
    
    /// Hit spiky/danger platform
    func ballsDanger() {
        impactRigid.impactOccurred(intensity: 0.9)
        notificationFeedback.notificationOccurred(.warning)
    }
    
    /// Hit wall
    func ballsWallHit() {
        impactMedium.impactOccurred(intensity: 0.5)
    }
    
    /// Game over
    func ballsGameOver() {
        notificationFeedback.notificationOccurred(.error)
    }
    
    // MARK: - Snakes Multiplayer Haptics
    
    /// Eat food/grow
    func snakesEat() {
        impactLight.impactOccurred(intensity: 0.5)
    }
    
    /// Eat big food
    func snakesEatBig() {
        impactMedium.impactOccurred(intensity: 0.7)
    }
    
    /// Boost/speed up
    func snakesBoost() {
        impactSoft.impactOccurred(intensity: 0.4)
    }
    
    /// Kill another player
    func snakesKill() {
        playPattern([
            (0.0, 0.5),
            (0.05, 0.8),
            (0.1, 1.0)
        ])
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            self.notificationFeedback.notificationOccurred(.success)
        }
    }
    
    /// Get killed
    func snakesDeath() {
        impactRigid.impactOccurred(intensity: 1.0)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.notificationFeedback.notificationOccurred(.error)
        }
    }
    
    /// Near miss with another snake
    func snakesNearMiss() {
        impactLight.impactOccurred(intensity: 0.3)
    }
    
    // MARK: - General Game Haptics
    
    /// Game starts
    func gameStart() {
        playPattern([
            (0.0, 0.4),
            (0.1, 0.6),
            (0.2, 0.8)
        ])
    }
    
    /// Win game
    func gameWin() {
        playPattern([
            (0.0, 0.5),
            (0.1, 0.7),
            (0.2, 1.0),
            (0.35, 0.6),
            (0.45, 0.8)
        ])
    }
    
    /// Lose game
    func gameLose() {
        impactHeavy.impactOccurred(intensity: 0.8)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            self.notificationFeedback.notificationOccurred(.error)
        }
    }
    
    /// Button tap
    func buttonTap() {
        impactLight.impactOccurred(intensity: 0.5)
    }
    
    // MARK: - Custom Pattern
    
    private func playPattern(_ pattern: [(delay: Double, intensity: Double)]) {
        for (index, item) in pattern.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + item.delay) {
                self.impactMedium.impactOccurred(intensity: item.intensity)
            }
        }
    }
}
