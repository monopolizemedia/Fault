//
//  BlockBlastGame.swift
//  ArenaStake
//
//  Blocks puzzle game - place blocks, clear rows & columns
//

import SwiftUI

// MARK: - Block Shape Definitions

struct BlockShape: Identifiable, Equatable {
    let id = UUID()
    let pattern: [[Bool]]
    let color: Color
    
    var width: Int { pattern[0].count }
    var height: Int { pattern.count }
    
    static func == (lhs: BlockShape, rhs: BlockShape) -> Bool {
        lhs.id == rhs.id
    }
}

// All possible block shapes
struct BlockShapes {
    static let colors: [Color] = [
        Color(red: 0.98, green: 0.34, blue: 0.40),  // Red
        Color(red: 0.30, green: 0.69, blue: 0.98),  // Blue
        Color(red: 0.56, green: 0.93, blue: 0.56),  // Green
        Color(red: 0.98, green: 0.85, blue: 0.37),  // Yellow
        Color(red: 0.73, green: 0.49, blue: 0.93),  // Purple
        Color(red: 1.00, green: 0.60, blue: 0.20),  // Orange
        Color(red: 0.26, green: 0.83, blue: 0.96),  // Cyan
    ]
    
    static func random() -> BlockShape {
        let allPatterns: [[[Bool]]] = [
            // Single block
            [[true]],
            
            // Line 2
            [[true, true]],
            [[true], [true]],
            
            // Line 3
            [[true, true, true]],
            [[true], [true], [true]],
            
            // Line 4
            [[true, true, true, true]],
            [[true], [true], [true], [true]],
            
            // Line 5
            [[true, true, true, true, true]],
            [[true], [true], [true], [true], [true]],
            
            // Square 2x2
            [[true, true], [true, true]],
            
            // Square 3x3
            [[true, true, true], [true, true, true], [true, true, true]],
            
            // L shapes
            [[true, false], [true, false], [true, true]],
            [[true, true, true], [true, false, false]],
            [[true, true], [false, true], [false, true]],
            [[false, false, true], [true, true, true]],
            
            // Reverse L
            [[false, true], [false, true], [true, true]],
            [[true, false, false], [true, true, true]],
            [[true, true], [true, false], [true, false]],
            [[true, true, true], [false, false, true]],
            
            // T shapes
            [[true, true, true], [false, true, false]],
            [[true, false], [true, true], [true, false]],
            [[false, true, false], [true, true, true]],
            [[false, true], [true, true], [false, true]],
            
            // S shapes
            [[false, true, true], [true, true, false]],
            [[true, false], [true, true], [false, true]],
            
            // Z shapes
            [[true, true, false], [false, true, true]],
            [[false, true], [true, true], [true, false]],
            
            // Small L 2x2
            [[true, true], [true, false]],
            [[true, true], [false, true]],
            [[true, false], [true, true]],
            [[false, true], [true, true]],
        ]
        
        let pattern = allPatterns.randomElement()!
        let color = colors.randomElement()!
        return BlockShape(pattern: pattern, color: color)
    }
}

// MARK: - Grid Cell

struct GridCell: Identifiable {
    let id = UUID()
    var isFilled: Bool = false
    var color: Color = .clear
    var isClearing: Bool = false
}

// MARK: - Game Controller

class BlockBlastController: ObservableObject {
    static let gridSize = 8
    static let cellSize: CGFloat = 40
    
    @Published var grid: [[GridCell]]
    @Published var availableBlocks: [BlockShape?]
    @Published var score: Int = 0
    @Published var highScore: Int = 0
    @Published var combo: Int = 0
    @Published var isGameOver: Bool = false
    @Published var showComboText: Bool = false
    @Published var lastClearedCount: Int = 0
    @Published var draggedBlockIndex: Int? = nil
    @Published var dragOffset: CGSize = .zero
    @Published var previewPosition: (row: Int, col: Int)? = nil
    @Published var canPlace: Bool = false
    
    init() {
        // Initialize empty grid
        grid = (0..<Self.gridSize).map { _ in
            (0..<Self.gridSize).map { _ in GridCell() }
        }
        
        // Load high score
        highScore = UserDefaults.standard.integer(forKey: "BlockBlastHighScore")
        
        // Generate initial blocks
        availableBlocks = [BlockShapes.random(), BlockShapes.random(), BlockShapes.random()]
    }
    
    func resetGame() {
        grid = (0..<Self.gridSize).map { _ in
            (0..<Self.gridSize).map { _ in GridCell() }
        }
        availableBlocks = [BlockShapes.random(), BlockShapes.random(), BlockShapes.random()]
        score = 0
        combo = 0
        isGameOver = false
    }
    
    // MARK: - Placement Logic
    
    func canPlaceBlock(_ block: BlockShape, at row: Int, col: Int) -> Bool {
        for r in 0..<block.height {
            for c in 0..<block.width {
                if block.pattern[r][c] {
                    let gridRow = row + r
                    let gridCol = col + c
                    
                    // Check bounds
                    if gridRow < 0 || gridRow >= Self.gridSize || 
                       gridCol < 0 || gridCol >= Self.gridSize {
                        return false
                    }
                    
                    // Check if cell is already filled
                    if grid[gridRow][gridCol].isFilled {
                        return false
                    }
                }
            }
        }
        return true
    }
    
    func placeBlock(_ block: BlockShape, at row: Int, col: Int, blockIndex: Int) {
        guard canPlaceBlock(block, at: row, col: col) else { return }
        
        // Place the block
        for r in 0..<block.height {
            for c in 0..<block.width {
                if block.pattern[r][c] {
                    let gridRow = row + r
                    let gridCol = col + c
                    grid[gridRow][gridCol].isFilled = true
                    grid[gridRow][gridCol].color = block.color
                }
            }
        }
        
        // Add score for placing block
        let blockCells = block.pattern.flatMap { $0 }.filter { $0 }.count
        score += blockCells * 10
        HapticManager.shared.blocksPlace()
        
        // Remove placed block and generate new one
        availableBlocks[blockIndex] = nil
        
        // Check for completed rows/columns
        checkAndClearLines()
        
        // Check if all blocks are used
        if availableBlocks.allSatisfy({ $0 == nil }) {
            // Generate new blocks
            availableBlocks = [BlockShapes.random(), BlockShapes.random(), BlockShapes.random()]
        }
        
        // Check for game over
        checkGameOver()
    }
    
    // MARK: - Line Clearing
    
    func checkAndClearLines() {
        var rowsToClear: [Int] = []
        var colsToClear: [Int] = []
        
        // Check rows
        for r in 0..<Self.gridSize {
            if grid[r].allSatisfy({ $0.isFilled }) {
                rowsToClear.append(r)
            }
        }
        
        // Check columns
        for c in 0..<Self.gridSize {
            var columnFilled = true
            for r in 0..<Self.gridSize {
                if !grid[r][c].isFilled {
                    columnFilled = false
                    break
                }
            }
            if columnFilled {
                colsToClear.append(c)
            }
        }
        
        let totalCleared = rowsToClear.count + colsToClear.count
        
        if totalCleared > 0 {
            lastClearedCount = totalCleared
            
            // Mark cells as clearing for animation
            for r in rowsToClear {
                for c in 0..<Self.gridSize {
                    grid[r][c].isClearing = true
                }
            }
            for c in colsToClear {
                for r in 0..<Self.gridSize {
                    grid[r][c].isClearing = true
                }
            }
            
            // Increment combo
            combo += 1
            
            // Calculate score with combo multiplier
            let baseScore = totalCleared * Self.gridSize * 100
            let comboMultiplier = min(combo, 5)
            score += baseScore * comboMultiplier
            
            // Show combo text
            if combo > 1 {
                showComboText = true
                HapticManager.shared.blocksCombo()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
                    self?.showComboText = false
                }
            } else {
                HapticManager.shared.blocksClear()
            }
            
            // Clear after animation
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                guard let self = self else { return }
                
                for r in rowsToClear {
                    for c in 0..<Self.gridSize {
                        self.grid[r][c].isFilled = false
                        self.grid[r][c].color = .clear
                        self.grid[r][c].isClearing = false
                    }
                }
                for c in colsToClear {
                    for r in 0..<Self.gridSize {
                        self.grid[r][c].isFilled = false
                        self.grid[r][c].color = .clear
                        self.grid[r][c].isClearing = false
                    }
                }
            }
            
            // Update high score
            if score > highScore {
                highScore = score
                UserDefaults.standard.set(highScore, forKey: "BlockBlastHighScore")
            }
        } else {
            // Reset combo if no lines cleared
            combo = 0
        }
    }
    
    // MARK: - Game Over Check
    
    func checkGameOver() {
        // Check if any available block can be placed anywhere
        for block in availableBlocks.compactMap({ $0 }) {
            for row in 0..<Self.gridSize {
                for col in 0..<Self.gridSize {
                    if canPlaceBlock(block, at: row, col: col) {
                        return // Game can continue
                    }
                }
            }
        }
        
        // No valid moves - game over
        isGameOver = true
        HapticManager.shared.blocksGameOver()
    }
    
    // MARK: - Drag Handling
    
    func updatePreview(block: BlockShape, at location: CGPoint, gridOrigin: CGPoint) {
        let cellSize = Self.cellSize
        
        // Calculate grid position from drag location
        let relativeX = location.x - gridOrigin.x
        let relativeY = location.y - gridOrigin.y
        
        // Center the block on the finger
        let offsetX = CGFloat(block.width) * cellSize / 2
        let offsetY = CGFloat(block.height) * cellSize / 2
        
        let col = Int((relativeX - offsetX + cellSize / 2) / cellSize)
        let row = Int((relativeY - offsetY + cellSize / 2) / cellSize)
        
        previewPosition = (row: row, col: col)
        canPlace = canPlaceBlock(block, at: row, col: col)
    }
    
    func clearPreview() {
        previewPosition = nil
        canPlace = false
    }
}

// MARK: - Main Game View

struct BlockBlastGameView: View {
    let gameMode: GameMode?
    let onGameFinished: ((Int) -> Void)?
    
    @Environment(\.dismiss) var dismiss
    @StateObject private var controller = BlockBlastController()
    @State private var gridOrigin: CGPoint = .zero
    
    init(gameMode: GameMode?, onGameFinished: ((Int) -> Void)? = nil) {
        self.gameMode = gameMode
        self.onGameFinished = onGameFinished
    }
    
    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                colors: [
                    Color(red: 0.08, green: 0.08, blue: 0.15),
                    Color(red: 0.12, green: 0.10, blue: 0.22),
                    Color(red: 0.08, green: 0.08, blue: 0.15)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            VStack(spacing: 16) {
                // Header
                headerView
                
                Spacer()
                
                // Score display
                scoreView
                
                // Game grid
                gridView
                    .background(
                        GeometryReader { geo in
                            Color.clear.onAppear {
                                gridOrigin = CGPoint(
                                    x: geo.frame(in: .global).minX,
                                    y: geo.frame(in: .global).minY
                                )
                            }
                        }
                    )
                
                Spacer()
                
                // Available blocks
                blocksView
                
                Spacer().frame(height: 20)
            }
            
            // Combo overlay
            if controller.showComboText {
                comboOverlay
            }
            
            // Game over overlay
            if controller.isGameOver {
                gameOverOverlay
            }
        }
    }
    
    // MARK: - Header View
    
    var headerView: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(.white.opacity(0.8))
            }
            
            Spacer()
            
            Text("BLOCK BLAST")
                .font(.system(size: 22, weight: .black))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.purple, .pink, .orange],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
            
            Spacer()
            
            Button(action: { controller.resetGame() }) {
                Image(systemName: "arrow.counterclockwise.circle.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 50)
    }
    
    // MARK: - Score View
    
    var scoreView: some View {
        HStack(spacing: 30) {
            VStack(spacing: 4) {
                Text("SCORE")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.gray)
                Text("\(controller.score)")
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .foregroundColor(.white)
            }
            
            VStack(spacing: 4) {
                Text("BEST")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.gray)
                Text("\(controller.highScore)")
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .foregroundColor(.yellow)
            }
        }
        .padding(.horizontal, 30)
        .padding(.vertical, 15)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                )
        )
    }
    
    // MARK: - Grid View
    
    var gridView: some View {
        let cellSize = BlockBlastController.cellSize
        let gridSize = BlockBlastController.gridSize
        
        return ZStack {
            // Grid background
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(red: 0.12, green: 0.12, blue: 0.18))
                .frame(
                    width: CGFloat(gridSize) * cellSize + 16,
                    height: CGFloat(gridSize) * cellSize + 16
                )
            
            // Grid cells
            VStack(spacing: 2) {
                ForEach(0..<gridSize, id: \.self) { row in
                    HStack(spacing: 2) {
                        ForEach(0..<gridSize, id: \.self) { col in
                            cellView(row: row, col: col)
                        }
                    }
                }
            }
            
            // Preview overlay
            if let preview = controller.previewPosition,
               let dragIndex = controller.draggedBlockIndex,
               let block = controller.availableBlocks[dragIndex] {
                previewOverlay(block: block, row: preview.row, col: preview.col)
            }
        }
    }
    
    func cellView(row: Int, col: Int) -> some View {
        let cell = controller.grid[row][col]
        let cellSize = BlockBlastController.cellSize
        
        return ZStack {
            RoundedRectangle(cornerRadius: 6)
                .fill(cell.isFilled ? cell.color : Color(red: 0.18, green: 0.18, blue: 0.25))
                .frame(width: cellSize - 2, height: cellSize - 2)
            
            if cell.isFilled {
                // Inner highlight
                RoundedRectangle(cornerRadius: 4)
                    .fill(
                        LinearGradient(
                            colors: [.white.opacity(0.3), .clear],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: cellSize - 8, height: cellSize - 8)
                    .offset(x: -2, y: -2)
            }
        }
        .scaleEffect(cell.isClearing ? 0.1 : 1.0)
        .opacity(cell.isClearing ? 0 : 1)
        .animation(.easeOut(duration: 0.25), value: cell.isClearing)
    }
    
    func previewOverlay(block: BlockShape, row: Int, col: Int) -> some View {
        let cellSize = BlockBlastController.cellSize
        let gridSize = BlockBlastController.gridSize
        let canPlace = controller.canPlace
        
        return VStack(spacing: 2) {
            ForEach(0..<block.height, id: \.self) { r in
                HStack(spacing: 2) {
                    ForEach(0..<block.width, id: \.self) { c in
                        if block.pattern[r][c] {
                            RoundedRectangle(cornerRadius: 6)
                                .fill(canPlace ? block.color.opacity(0.6) : Color.red.opacity(0.4))
                                .frame(width: cellSize - 2, height: cellSize - 2)
                        } else {
                            Color.clear
                                .frame(width: cellSize - 2, height: cellSize - 2)
                        }
                    }
                }
            }
        }
        .offset(
            x: CGFloat(col - gridSize / 2) * cellSize + CGFloat(block.width - 1) * cellSize / 2 + 1,
            y: CGFloat(row - gridSize / 2) * cellSize + CGFloat(block.height - 1) * cellSize / 2 + 1
        )
    }
    
    // MARK: - Available Blocks View
    
    var blocksView: some View {
        HStack(spacing: 20) {
            ForEach(0..<3, id: \.self) { index in
                if let block = controller.availableBlocks[index] {
                    draggableBlock(block: block, index: index)
                } else {
                    // Empty slot
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.white.opacity(0.05))
                        .frame(width: 90, height: 90)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 15)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.white.opacity(0.05))
        )
    }
    
    func draggableBlock(block: BlockShape, index: Int) -> some View {
        let isDragging = controller.draggedBlockIndex == index
        let scale: CGFloat = min(80 / CGFloat(max(block.width, block.height) * 20), 1.0)
        
        return BlockView(block: block, cellSize: 18)
            .scaleEffect(isDragging ? 1.2 : scale)
            .opacity(isDragging ? 0.8 : 1.0)
            .offset(isDragging ? controller.dragOffset : .zero)
            .frame(width: 90, height: 90)
            .gesture(
                DragGesture(coordinateSpace: .global)
                    .onChanged { value in
                        if controller.draggedBlockIndex == nil {
                            controller.draggedBlockIndex = index
                            HapticManager.shared.blocksPickup()
                        }
                        controller.dragOffset = value.translation
                        
                        // Update preview position
                        controller.updatePreview(
                            block: block,
                            at: value.location,
                            gridOrigin: gridOrigin
                        )
                    }
                    .onEnded { value in
                        // Try to place block
                        if let preview = controller.previewPosition,
                           controller.canPlace {
                            controller.placeBlock(block, at: preview.row, col: preview.col, blockIndex: index)
                        }
                        
                        controller.draggedBlockIndex = nil
                        controller.dragOffset = .zero
                        controller.clearPreview()
                    }
            )
            .zIndex(isDragging ? 100 : 0)
    }
    
    // MARK: - Combo Overlay
    
    var comboOverlay: some View {
        VStack {
            Text("COMBO x\(controller.combo)!")
                .font(.system(size: 48, weight: .black))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.yellow, .orange, .red],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow(color: .orange.opacity(0.8), radius: 20)
            
            if controller.lastClearedCount > 1 {
                Text("+\(controller.lastClearedCount) LINES!")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(.white)
            }
        }
        .transition(.scale.combined(with: .opacity))
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: controller.showComboText)
    }
    
    // MARK: - Game Over Overlay
    
    var gameOverOverlay: some View {
        ZStack {
            Color.black.opacity(0.85)
                .ignoresSafeArea()
            
            VStack(spacing: 25) {
                Text("GAME OVER")
                    .font(.system(size: 42, weight: .black))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.red, .orange],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                
                VStack(spacing: 8) {
                    Text("FINAL SCORE")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.gray)
                    Text("\(controller.score)")
                        .font(.system(size: 56, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                }
                
                if controller.score >= controller.highScore && controller.score > 0 {
                    HStack(spacing: 8) {
                        Image(systemName: "crown.fill")
                            .foregroundColor(.yellow)
                        Text("NEW HIGH SCORE!")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.yellow)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(
                        Capsule()
                            .fill(Color.yellow.opacity(0.2))
                    )
                }
                
                // Show different buttons for online vs offline mode
                if onGameFinished != nil {
                    Text("Your score will be matched against another player")
                        .font(.caption)
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                } else {
                    VStack(spacing: 12) {
                        Button(action: { controller.resetGame() }) {
                            HStack {
                                Image(systemName: "arrow.counterclockwise")
                                Text("PLAY AGAIN")
                            }
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.black)
                            .frame(width: 200, height: 50)
                            .background(
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [.yellow, .orange],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                            )
                        }
                        
                        Button(action: { dismiss() }) {
                            Text("EXIT")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.white.opacity(0.7))
                        }
                        .padding(.top, 10)
                    }
                }
            }
        }
        .transition(.opacity)
        .onAppear {
            // Submit score for async matchmaking
            onGameFinished?(controller.score)
        }
    }
}

// MARK: - Block View

struct BlockView: View {
    let block: BlockShape
    let cellSize: CGFloat
    
    var body: some View {
        VStack(spacing: 2) {
            ForEach(0..<block.height, id: \.self) { row in
                HStack(spacing: 2) {
                    ForEach(0..<block.width, id: \.self) { col in
                        if block.pattern[row][col] {
                            ZStack {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(block.color)
                                    .frame(width: cellSize, height: cellSize)
                                
                                // Inner highlight
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(
                                        LinearGradient(
                                            colors: [.white.opacity(0.4), .clear],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .frame(width: cellSize - 4, height: cellSize - 4)
                                    .offset(x: -1, y: -1)
                            }
                        } else {
                            Color.clear
                                .frame(width: cellSize, height: cellSize)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Online Entry Point (Async - Play First, Match Later)

struct BlockBlastOnlineView: View {
    let gameMode: GameMode
    @EnvironmentObject var userManager: UserManager
    
    var body: some View {
        AsyncGameWrapper(gameType: "block_blast", gameMode: gameMode) { onFinished in
            BlockBlastGameView(gameMode: gameMode, onGameFinished: onFinished)
        }
    }
}

// MARK: - Preview

#Preview {
    BlockBlastGameView(gameMode: nil)
}
