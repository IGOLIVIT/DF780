//
//  RisingThresholdGame.swift
//  DF780
//

import SwiftUI

struct RisingThresholdGame: View {
    @ObservedObject var appState: AppStateManager
    let difficulty: Difficulty
    let level: Int
    
    @Environment(\.presentationMode) private var presentationMode
    @State private var gameState: GamePlayState = .ready
    @State private var barValue: CGFloat = 0
    @State private var safeZoneStart: CGFloat = 0
    @State private var safeZoneEnd: CGFloat = 0
    @State private var showResult = false
    @State private var isSuccess = false
    @State private var timer: Timer?
    @State private var appearAnimation = false
    
    private var speed: Double {
        let baseSpeed = difficulty.baseSpeed
        let levelMultiplier = 1.0 + Double(level - 1) * 0.1
        return baseSpeed * levelMultiplier * 0.015
    }
    
    private var safeZoneWidth: CGFloat {
        let baseWidth: CGFloat = 0.3
        let difficultyMultiplier = difficulty.marginMultiplier
        let levelReduction = CGFloat(level - 1) * 0.015
        return max(0.08, baseWidth * difficultyMultiplier - levelReduction)
    }
    
    var body: some View {
        ZStack {
            AnimatedBackground()
            
            VStack(spacing: 32) {
                // Header
                gameHeader
                    .opacity(appearAnimation ? 1 : 0)
                
                Spacer()
                
                // Game area
                gameArea
                    .opacity(appearAnimation ? 1 : 0)
                    .scaleEffect(appearAnimation ? 1 : 0.9)
                
                Spacer()
                
                // Action button
                actionButton
                    .opacity(appearAnimation ? 1 : 0)
                    .offset(y: appearAnimation ? 0 : 30)
                
                Spacer(minLength: 40)
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)
            
            // Result overlay
            if showResult {
                ResultOverlay(
                    isSuccess: isSuccess,
                    level: level,
                    hasNextLevel: level < difficulty.levelCount,
                    onContinue: {
                        if isSuccess && level < difficulty.levelCount {
                            presentationMode.wrappedValue.dismiss()
                        } else {
                            resetGame()
                        }
                    },
                    onExit: { presentationMode.wrappedValue.dismiss() }
                )
                .transition(.opacity.combined(with: .scale(scale: 0.9)))
            }
        }
        .navigationBarBackButtonHidden(true)
        .navigationBarItems(leading: BackButton {
            stopTimer()
            presentationMode.wrappedValue.dismiss()
        })
        .onAppear {
            setupGame()
            withAnimation(.easeOut(duration: 0.5)) {
                appearAnimation = true
            }
        }
        .onDisappear {
            stopTimer()
        }
    }
    
    private var gameHeader: some View {
        VStack(spacing: 8) {
            HStack {
                Text("Level \(level)")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Spacer()
                
                Text(difficulty.rawValue)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(Color("PrimaryAccent"))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(Color("PrimaryAccent").opacity(0.15))
                    )
            }
            
            Text("Stop the bar inside the safe zone")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.6))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    
    private var gameArea: some View {
        GeometryReader { geometry in
            let barHeight = geometry.size.height
            
            ZStack(alignment: .bottom) {
                // Background track
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.white.opacity(0.08))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )
                
                // Safe zone
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color("PrimaryAccent").opacity(0.25))
                    .frame(height: barHeight * safeZoneWidth)
                    .offset(y: -barHeight * safeZoneStart)
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .stroke(Color("PrimaryAccent").opacity(0.5), lineWidth: 2)
                            .frame(height: barHeight * safeZoneWidth)
                            .offset(y: -barHeight * safeZoneStart)
                    )
                
                // Rising bar
                RoundedRectangle(cornerRadius: 16)
                    .fill(
                        LinearGradient(
                            colors: [
                                barColor.opacity(0.9),
                                barColor
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(height: barHeight * barValue)
                    .shadow(color: barColor.opacity(0.5), radius: 10, y: -5)
                
                // Target indicator lines
                HStack {
                    Spacer()
                    VStack(spacing: 4) {
                        ForEach(0..<10, id: \.self) { i in
                            Rectangle()
                                .fill(Color.white.opacity(0.15))
                                .frame(width: 8, height: 1)
                        }
                    }
                    .padding(.trailing, 8)
                }
            }
            .frame(width: min(geometry.size.width, 120))
            .frame(maxWidth: .infinity)
        }
        .frame(height: 350)
    }
    
    private var barColor: Color {
        if barValue >= safeZoneStart && barValue <= safeZoneStart + safeZoneWidth {
            return Color("PrimaryAccent")
        } else if barValue > safeZoneStart + safeZoneWidth {
            return Color("SecondaryAccent")
        }
        return Color("PrimaryAccent").opacity(0.7)
    }
    
    private var actionButton: some View {
        Group {
            switch gameState {
            case .ready:
                PrimaryButton(title: "Start", action: {
                    startGame()
                })
            case .playing:
                GameActionButton(title: "STOP", action: {
                    stopGame()
                }, size: 100)
            case .finished:
                EmptyView()
            }
        }
    }
    
    private func setupGame() {
        barValue = 0
        gameState = .ready
        showResult = false
        
        // Position safe zone randomly in upper half
        let minStart: CGFloat = 0.4
        let maxStart: CGFloat = 0.85 - safeZoneWidth
        safeZoneStart = CGFloat.random(in: minStart...maxStart)
        safeZoneEnd = safeZoneStart + safeZoneWidth
    }
    
    private func resetGame() {
        withAnimation(.easeOut(duration: 0.3)) {
            showResult = false
        }
        setupGame()
    }
    
    private func startGame() {
        gameState = .playing
        barValue = 0
        
        timer = Timer.scheduledTimer(withTimeInterval: 0.016, repeats: true) { _ in
            withAnimation(.linear(duration: 0.016)) {
                barValue += speed
            }
            
            if barValue >= 1.0 {
                stopTimer()
                endGame(success: false)
            }
        }
    }
    
    private func stopGame() {
        stopTimer()
        
        let isInSafeZone = barValue >= safeZoneStart && barValue <= safeZoneEnd
        endGame(success: isInSafeZone)
    }
    
    private func endGame(success: Bool) {
        gameState = .finished
        isSuccess = success
        
        let score = success ? Int((1.0 - abs(barValue - (safeZoneStart + safeZoneWidth / 2))) * 100) : 0
        appState.updateProgress(for: .risingThreshold, difficulty: difficulty, level: level, completed: success, score: score)
        
        withAnimation(.spring(response: 0.4)) {
            showResult = true
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}

enum GamePlayState {
    case ready
    case playing
    case finished
}

struct ResultOverlay: View {
    let isSuccess: Bool
    let level: Int
    let hasNextLevel: Bool
    let onContinue: () -> Void
    let onExit: () -> Void
    
    @State private var animateIn = false
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.75)
                .ignoresSafeArea()
            
            VStack(spacing: 32) {
                // Result icon
                ZStack {
                    Circle()
                        .fill(resultColor.opacity(0.2))
                        .frame(width: 120, height: 120)
                        .scaleEffect(animateIn ? 1 : 0)
                    
                    Circle()
                        .fill(resultColor.opacity(0.3))
                        .frame(width: 90, height: 90)
                        .scaleEffect(animateIn ? 1 : 0)
                    
                    Image(systemName: isSuccess ? "checkmark" : "xmark")
                        .font(.system(size: 40, weight: .bold))
                        .foregroundColor(resultColor)
                        .scaleEffect(animateIn ? 1 : 0)
                }
                
                VStack(spacing: 12) {
                    Text(isSuccess ? "Well Done!" : "Try Again")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    
                    Text(isSuccess ? "Level \(level) completed" : "You can do better")
                        .font(.system(size: 16, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.6))
                }
                .opacity(animateIn ? 1 : 0)
                .offset(y: animateIn ? 0 : 20)
                
                VStack(spacing: 12) {
                    if isSuccess && hasNextLevel {
                        PrimaryButton(title: "Next Level") {
                            onContinue()
                        }
                    } else if !isSuccess {
                        PrimaryButton(title: "Try Again") {
                            onContinue()
                        }
                    }
                    
                    SecondaryButton(title: "Back to Levels") {
                        onExit()
                    }
                }
                .padding(.horizontal, 32)
                .opacity(animateIn ? 1 : 0)
                .offset(y: animateIn ? 0 : 30)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                animateIn = true
            }
        }
    }
    
    private var resultColor: Color {
        isSuccess ? Color("PrimaryAccent") : Color("SecondaryAccent")
    }
}

#Preview {
    NavigationView {
        RisingThresholdGame(
            appState: AppStateManager.shared,
            difficulty: .easy,
            level: 1
        )
    }
    .navigationViewStyle(.stack)
}

