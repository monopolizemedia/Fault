//
//  NebulaBackground.swift
//  FAULT
//
//  Space nebula background effect
//

import SwiftUI

struct NebulaBackground: View {
    @State private var animateGradient = false
    
    var body: some View {
        ZStack {
            // Deep space base
            Color.black
            
            // Nebula layers
            GeometryReader { geometry in
                if geometry.size.width > 0 && geometry.size.height > 0 {
                    ZStack {
                        // Primary nebula cloud - blue/purple
                        NebulaCloud(
                            colors: [
                                Color(red: 0.1, green: 0.0, blue: 0.3).opacity(0.8),
                                Color(red: 0.0, green: 0.2, blue: 0.5).opacity(0.6),
                                Color(red: 0.1, green: 0.1, blue: 0.4).opacity(0.4),
                                Color.clear
                            ],
                            position: CGPoint(x: geometry.size.width * 0.3, y: geometry.size.height * 0.2),
                            size: geometry.size.width * 1.2
                        )
                        
                        // Secondary nebula cloud - cyan/teal
                        NebulaCloud(
                            colors: [
                                Color(red: 0.0, green: 0.3, blue: 0.4).opacity(0.5),
                                Color(red: 0.0, green: 0.4, blue: 0.5).opacity(0.3),
                                Color.clear
                            ],
                            position: CGPoint(x: geometry.size.width * 0.8, y: geometry.size.height * 0.6),
                            size: geometry.size.width * 0.9
                        )
                        
                        // Accent nebula - deep blue
                        NebulaCloud(
                            colors: [
                                AppTheme.primaryBlue.opacity(0.3),
                                AppTheme.secondaryBlue.opacity(0.2),
                                Color.clear
                            ],
                            position: CGPoint(x: geometry.size.width * 0.5, y: geometry.size.height * 0.8),
                            size: geometry.size.width * 0.8
                        )
                        
                        // Subtle purple accent
                        NebulaCloud(
                            colors: [
                                Color(red: 0.2, green: 0.0, blue: 0.3).opacity(0.4),
                                Color(red: 0.15, green: 0.0, blue: 0.25).opacity(0.2),
                                Color.clear
                            ],
                            position: CGPoint(x: geometry.size.width * 0.1, y: geometry.size.height * 0.5),
                            size: geometry.size.width * 0.7
                        )
                        
                        // Stars layer
                        StarsView(starCount: 100)
                        
                        // Distant galaxies / bright stars
                        BrightStarsView(count: 15)
                    }
                }
            }
            
            // Subtle vignette overlay
            RadialGradient(
                colors: [
                    Color.clear,
                    Color.black.opacity(0.3),
                    Color.black.opacity(0.6)
                ],
                center: .center,
                startRadius: 100,
                endRadius: 500
            )
        }
        .ignoresSafeArea()
    }
}

// MARK: - Nebula Cloud

struct NebulaCloud: View {
    let colors: [Color]
    let position: CGPoint
    let size: CGFloat
    
    @State private var scale: CGFloat = 1.0
    @State private var opacity: Double = 1.0
    
    private var safeSize: CGFloat {
        max(size, 1)
    }
    
    var body: some View {
        RadialGradient(
            colors: colors,
            center: .center,
            startRadius: 0,
            endRadius: safeSize * 0.5
        )
        .frame(width: safeSize, height: safeSize)
        .scaleEffect(scale)
        .opacity(opacity)
        .position(position)
        .blur(radius: 40)
        .onAppear {
            withAnimation(
                .easeInOut(duration: Double.random(in: 8...12))
                .repeatForever(autoreverses: true)
            ) {
                scale = CGFloat.random(in: 0.95...1.05)
                opacity = Double.random(in: 0.8...1.0)
            }
        }
    }
}

// MARK: - Stars View

struct StarsView: View {
    let starCount: Int
    
    var body: some View {
        GeometryReader { geometry in
            if geometry.size.width > 0 && geometry.size.height > 0 {
                ForEach(0..<starCount, id: \.self) { index in
                    StarView(
                        position: CGPoint(
                            x: CGFloat.random(in: 0...geometry.size.width),
                            y: CGFloat.random(in: 0...geometry.size.height)
                        ),
                        size: CGFloat.random(in: 1...2),
                        twinkleDelay: Double.random(in: 0...3)
                    )
                }
            }
        }
    }
}

struct StarView: View {
    let position: CGPoint
    let size: CGFloat
    let twinkleDelay: Double
    
    @State private var opacity: Double = 0.5
    
    var body: some View {
        Circle()
            .fill(Color.white)
            .frame(width: size, height: size)
            .opacity(opacity)
            .position(position)
            .onAppear {
                withAnimation(
                    .easeInOut(duration: Double.random(in: 1.5...3))
                    .repeatForever(autoreverses: true)
                    .delay(twinkleDelay)
                ) {
                    opacity = Double.random(in: 0.3...1.0)
                }
            }
    }
}

// MARK: - Bright Stars View

struct BrightStarsView: View {
    let count: Int
    
    var body: some View {
        GeometryReader { geometry in
            if geometry.size.width > 0 && geometry.size.height > 0 {
                ForEach(0..<count, id: \.self) { index in
                    BrightStarView(
                        position: CGPoint(
                            x: CGFloat.random(in: 0...geometry.size.width),
                            y: CGFloat.random(in: 0...geometry.size.height)
                        ),
                        size: CGFloat.random(in: 2...4),
                        color: [Color.white, AppTheme.lightBlue, Color(white: 0.9)].randomElement() ?? .white
                    )
                }
            }
        }
    }
}

struct BrightStarView: View {
    let position: CGPoint
    let size: CGFloat
    let color: Color
    
    @State private var glowRadius: CGFloat = 3
    @State private var opacity: Double = 0.8
    
    var body: some View {
        ZStack {
            // Glow
            Circle()
                .fill(color.opacity(0.3))
                .frame(width: size * 4, height: size * 4)
                .blur(radius: glowRadius)
            
            // Core
            Circle()
                .fill(color)
                .frame(width: size, height: size)
            
            // Cross flare
            CrossFlare(size: size * 3, color: color.opacity(0.5))
        }
        .opacity(opacity)
        .position(position)
        .onAppear {
            withAnimation(
                .easeInOut(duration: Double.random(in: 2...4))
                .repeatForever(autoreverses: true)
            ) {
                glowRadius = CGFloat.random(in: 2...5)
                opacity = Double.random(in: 0.6...1.0)
            }
        }
    }
}

struct CrossFlare: View {
    let size: CGFloat
    let color: Color
    
    var body: some View {
        ZStack {
            // Horizontal flare
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [Color.clear, color, Color.clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: size, height: 1)
            
            // Vertical flare
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [Color.clear, color, Color.clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 1, height: size)
        }
    }
}

// MARK: - Animated Nebula (for special screens)

struct AnimatedNebulaBackground: View {
    @State private var offset1: CGSize = .zero
    @State private var offset2: CGSize = .zero
    
    var body: some View {
        ZStack {
            Color.black
            
            GeometryReader { geometry in
                if geometry.size.width > 0 && geometry.size.height > 0 {
                    ZStack {
                        // Moving nebula layer 1
                        NebulaCloud(
                            colors: [
                                Color(red: 0.0, green: 0.2, blue: 0.4).opacity(0.6),
                                Color(red: 0.1, green: 0.1, blue: 0.3).opacity(0.4),
                                Color.clear
                            ],
                            position: CGPoint(
                                x: geometry.size.width * 0.3 + offset1.width,
                                y: geometry.size.height * 0.3 + offset1.height
                            ),
                            size: geometry.size.width * 1.5
                        )
                        
                        // Moving nebula layer 2
                        NebulaCloud(
                            colors: [
                                AppTheme.primaryBlue.opacity(0.4),
                                Color(red: 0.0, green: 0.3, blue: 0.5).opacity(0.3),
                                Color.clear
                            ],
                            position: CGPoint(
                                x: geometry.size.width * 0.7 + offset2.width,
                                y: geometry.size.height * 0.6 + offset2.height
                            ),
                            size: geometry.size.width * 1.2
                        )
                        
                        StarsView(starCount: 80)
                        BrightStarsView(count: 10)
                    }
                }
            }
            
            // Vignette
            RadialGradient(
                colors: [Color.clear, Color.black.opacity(0.5)],
                center: .center,
                startRadius: 150,
                endRadius: 400
            )
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(
                .easeInOut(duration: 20)
                .repeatForever(autoreverses: true)
            ) {
                offset1 = CGSize(width: 30, height: 20)
                offset2 = CGSize(width: -20, height: -30)
            }
        }
    }
}

#Preview {
    NebulaBackground()
}
