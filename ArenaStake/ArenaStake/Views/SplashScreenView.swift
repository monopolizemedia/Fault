//
//  SplashScreenView.swift
//  FAULT
//
//  Hyperspace launch screen animation
//

import SwiftUI

struct SplashScreenView: View {
    @State private var isAnimating = false
    @State private var logoScale: CGFloat = 0.5
    @State private var logoOpacity: Double = 0
    @State private var showMainContent = false
    
    var body: some View {
        ZStack {
            // Nebula background
            Color.black.edgesIgnoringSafeArea(.all)
            
            // Subtle nebula in background
            GeometryReader { geometry in
                ZStack {
                    // Deep space nebula
                    RadialGradient(
                        colors: [
                            Color(red: 0.1, green: 0.0, blue: 0.3).opacity(0.6),
                            Color(red: 0.0, green: 0.1, blue: 0.3).opacity(0.4),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: geometry.size.width * 0.8
                    )
                    .blur(radius: 30)
                }
            }
            
            // Hyperspace stars
            HyperspaceView(isAnimating: isAnimating)
            
            // Center glow effect
            RadialGradient(
                colors: [
                    AppTheme.primaryBlue.opacity(0.5),
                    AppTheme.primaryBlue.opacity(0.2),
                    Color.clear
                ],
                center: .center,
                startRadius: 0,
                endRadius: 180
            )
            .scaleEffect(isAnimating ? 1.8 : 0.5)
            .opacity(logoOpacity)
            .blur(radius: 20)
            
            // FAULT Logo
            VStack(spacing: 20) {
                Text("FAULT")
                    .font(.system(size: 60, weight: .black, design: .default))
                    .tracking(16)
                    .foregroundColor(.white)
                    .shadow(color: AppTheme.primaryBlue, radius: 30)
                    .shadow(color: AppTheme.primaryBlue.opacity(0.8), radius: 50)
                    .shadow(color: AppTheme.primaryBlue.opacity(0.5), radius: 80)
                
                // Animated underline
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [Color.clear, AppTheme.primaryBlue, Color.clear],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 200, height: 2)
                    .opacity(logoOpacity)
                
                Text("COMPETE • WIN • EARN")
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(6)
                    .foregroundColor(AppTheme.textSecondary)
            }
            .scaleEffect(logoScale)
            .opacity(logoOpacity)
        }
        .onAppear {
            startAnimation()
        }
    }
    
    private func startAnimation() {
        // Start hyperspace animation immediately
        withAnimation(.linear(duration: 0.1)) {
            isAnimating = true
        }
        
        // Fade in and scale up logo
        withAnimation(.easeOut(duration: 0.8).delay(0.3)) {
            logoScale = 1.0
            logoOpacity = 1.0
        }
        
        // Transition to main content after delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            withAnimation(.easeInOut(duration: 0.5)) {
                showMainContent = true
            }
        }
    }
}

// MARK: - Hyperspace Effect

struct HyperspaceView: View {
    let isAnimating: Bool
    let starCount = 150
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                ForEach(0..<starCount, id: \.self) { index in
                    HyperspaceStarView(
                        index: index,
                        isAnimating: isAnimating,
                        screenSize: geometry.size
                    )
                }
            }
        }
    }
}

struct HyperspaceStarView: View {
    let index: Int
    let isAnimating: Bool
    let screenSize: CGSize
    
    @State private var position: CGFloat = 0
    @State private var opacity: Double = 0
    
    // Random properties for this star
    private var angle: Double {
        Double(index) * (360.0 / 150.0) + Double.random(in: -5...5)
    }
    
    private var speed: Double {
        Double.random(in: 0.8...2.0)
    }
    
    private var delay: Double {
        Double.random(in: 0...0.5)
    }
    
    private var starLength: CGFloat {
        CGFloat.random(in: 50...200)
    }
    
    private var starWidth: CGFloat {
        CGFloat.random(in: 1...3)
    }
    
    private var starColor: Color {
        let colors: [Color] = [
            .white,
            AppTheme.primaryBlue,
            AppTheme.accentBlue,
            AppTheme.lightBlue,
            Color(white: 0.8)
        ]
        return colors[index % colors.count]
    }
    
    var body: some View {
        // Star streak
        Capsule()
            .fill(
                LinearGradient(
                    colors: [starColor.opacity(0), starColor, starColor.opacity(0.5)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .frame(width: starLength * (0.5 + position * 0.5), height: starWidth)
            .offset(x: screenSize.width * 0.5 * position)
            .rotationEffect(.degrees(angle))
            .opacity(opacity)
            .position(x: screenSize.width / 2, y: screenSize.height / 2)
            .onAppear {
                startStreakAnimation()
            }
    }
    
    private func startStreakAnimation() {
        // Initial state
        position = 0.1
        opacity = 0
        
        // Animate outward continuously
        withAnimation(
            .linear(duration: speed)
            .repeatForever(autoreverses: false)
            .delay(delay)
        ) {
            position = 1.5
        }
        
        // Fade in quickly, then fade out at the end
        withAnimation(.easeIn(duration: 0.2).delay(delay)) {
            opacity = 1.0
        }
    }
}

// MARK: - Alternative Star Particle System

struct StarParticle: Identifiable {
    let id = UUID()
    var angle: Double
    var distance: CGFloat
    var speed: CGFloat
    var length: CGFloat
    var width: CGFloat
    var color: Color
    var opacity: Double
}

struct HyperspaceParticleView: View {
    @State private var particles: [StarParticle] = []
    @State private var timer: Timer?
    let isAnimating: Bool
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                ForEach(particles) { particle in
                    StarStreakView(particle: particle, screenSize: geometry.size)
                }
            }
            .onAppear {
                startParticleSystem(screenSize: geometry.size)
            }
            .onDisappear {
                timer?.invalidate()
            }
        }
    }
    
    private func startParticleSystem(screenSize: CGSize) {
        // Create initial particles
        for _ in 0..<100 {
            particles.append(createParticle())
        }
        
        // Continuously add new particles
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
            // Add new particles
            if particles.count < 200 {
                particles.append(createParticle())
            }
            
            // Remove old particles that have moved off screen
            particles.removeAll { $0.distance > 2.0 }
            
            // Update particle positions
            for i in particles.indices {
                particles[i].distance += particles[i].speed * 0.02
                particles[i].length = min(particles[i].length + 2, 200)
            }
        }
    }
    
    private func createParticle() -> StarParticle {
        let colors: [Color] = [.white, AppTheme.primaryBlue, AppTheme.accentBlue, .white]
        return StarParticle(
            angle: Double.random(in: 0...360),
            distance: CGFloat.random(in: 0.05...0.3),
            speed: CGFloat.random(in: 0.5...1.5),
            length: CGFloat.random(in: 20...60),
            width: CGFloat.random(in: 1...3),
            color: colors.randomElement() ?? .white,
            opacity: Double.random(in: 0.5...1.0)
        )
    }
}

struct StarStreakView: View {
    let particle: StarParticle
    let screenSize: CGSize
    
    var body: some View {
        Capsule()
            .fill(
                LinearGradient(
                    colors: [particle.color.opacity(0), particle.color],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .frame(width: particle.length, height: particle.width)
            .offset(x: screenSize.width * 0.5 * particle.distance)
            .rotationEffect(.degrees(particle.angle))
            .opacity(particle.opacity * (1 - Double(particle.distance - 0.3)))
            .position(x: screenSize.width / 2, y: screenSize.height / 2)
    }
}

#Preview {
    SplashScreenView()
}
