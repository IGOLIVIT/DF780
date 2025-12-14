//
//  StepSequenceGame.swift
//  DF780
//

import SwiftUI

struct StepSequenceGame: View {
    @ObservedObject var appState: AppStateManager
    let difficulty: Difficulty
    let level: Int
    
    @Environment(\.presentationMode) private var presentationMode
    @State private var gameState: GamePlayState = .ready
    @State private var currentStep = 0
    @State private var totalSteps = 8
    @State private var instability: CGFloat = 0
    @State private var targetZone: CGFloat = 0.5
    @State private var showResult = false
    @State private var isSuccess = false
    @State private var stepStates: [StepState] = []
    @State private var timer: Timer?
    @State private var canTap = true
    @State private var appearAnimation = false
    
    private var maxInstability: CGFloat {
        let base: CGFloat = 0.4
        let difficultyBonus = (1.0 - difficulty.marginMultiplier) * 0.3
        let levelBonus = CGFloat(level - 1) * 0.02
        return min(0.85, base + difficultyBonus + levelBonus)
    }
    
    private var instabilitySpeed: Double {
        let base = difficulty.baseSpeed * 0.02
        let levelMultiplier = 1.0 + Double(level - 1) * 0.08
        return base * levelMultiplier
    }
    
    private var safeWindow: CGFloat {
        let base: CGFloat = 0.35
        let difficultyReduction = (1.0 - difficulty.marginMultiplier) * 0.15
        let levelReduction = CGFloat(level - 1) * 0.015
        return max(0.12, base - difficultyReduction - levelReduction)
    }
    
    var body: some View {
        ZStack {
            AnimatedBackground()
            
            VStack(spacing: 24) {
                // Header
                gameHeader
                    .opacity(appearAnimation ? 1 : 0)
                
                // Progress indicator
                progressIndicator
                    .opacity(appearAnimation ? 1 : 0)
                
                Spacer()
                
                // Step visualization
                stepVisualization
                    .opacity(appearAnimation ? 1 : 0)
                
                // Instability meter
                if gameState == .playing {
                    instabilityMeter
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }
                
                Spacer()
                
                // Action area
                actionArea
                    .opacity(appearAnimation ? 1 : 0)
                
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
            
            Text("Tap when stable to advance")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.6))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    
    private var progressIndicator: some View {
        HStack(spacing: 6) {
            ForEach(0..<totalSteps, id: \.self) { index in
                RoundedRectangle(cornerRadius: 4)
                    .fill(stepColor(for: index))
                    .frame(height: 6)
                    .animation(.spring(response: 0.3), value: currentStep)
            }
        }
    }
    
    private func stepColor(for index: Int) -> Color {
        if index < stepStates.count {
            switch stepStates[index] {
            case .completed:
                return Color("PrimaryAccent")
            case .failed:
                return Color("SecondaryAccent")
            case .pending:
                return index == currentStep ? Color("PrimaryAccent").opacity(0.5) : Color.white.opacity(0.15)
            }
        }
        return Color.white.opacity(0.15)
    }
    
    private var stepVisualization: some View {
        VStack(spacing: 24) {
            // Current step display
            ZStack {
                // Outer glow
                Circle()
                    .fill(Color("PrimaryAccent").opacity(0.1))
                    .frame(width: 200, height: 200)
                    .blur(radius: 30)
                
                // Step circle
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.white.opacity(0.12),
                                Color.white.opacity(0.05)
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: 80
                        )
                    )
                    .frame(width: 160, height: 160)
                    .overlay(
                        Circle()
                            .stroke(strokeColor, lineWidth: 3)
                    )
                
                // Step number
                VStack(spacing: 8) {
                    Text("Step")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.5))
                    
                    Text("\(currentStep + 1)")
                        .font(.system(size: 48, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    
                    Text("of \(totalSteps)")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.5))
                }
            }
            .scaleEffect(canTap ? 1 : 0.95)
            .animation(.spring(response: 0.2), value: canTap)
        }
    }
    
    private var strokeColor: Color {
        if gameState != .playing { return Color.white.opacity(0.2) }
        
        let normalizedInstability = abs(instability - 0.5) * 2
        if normalizedInstability < safeWindow {
            return Color("PrimaryAccent")
        } else if normalizedInstability < safeWindow * 1.5 {
            return Color("PrimaryAccent").opacity(0.5)
        } else {
            return Color("SecondaryAccent")
        }
    }
    
    private var instabilityMeter: some View {
        VStack(spacing: 12) {
            Text("STABILITY")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.4))
                .tracking(1)
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Track
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.white.opacity(0.1))
                    
                    // Safe zone (center)
                    let safeWidth = geometry.size.width * safeWindow
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color("PrimaryAccent").opacity(0.25))
                        .frame(width: safeWidth)
                        .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
                    
                    // Instability indicator
                    Circle()
                        .fill(indicatorColor)
                        .frame(width: 20, height: 20)
                        .shadow(color: indicatorColor.opacity(0.5), radius: 8)
                        .position(x: geometry.size.width * instability, y: geometry.size.height / 2)
                        .animation(.linear(duration: 0.05), value: instability)
                }
            }
            .frame(height: 24)
        }
        .padding(.horizontal, 20)
    }
    
    private var indicatorColor: Color {
        let normalizedInstability = abs(instability - 0.5) * 2
        if normalizedInstability < safeWindow {
            return Color("PrimaryAccent")
        }
        return Color("SecondaryAccent")
    }
    
    private var actionArea: some View {
        Group {
            switch gameState {
            case .ready:
                PrimaryButton(title: "Begin", action: {
                    startGame()
                })
            case .playing:
                GameActionButton(title: "STEP", action: {
                    attemptStep()
                }, size: 100)
                .opacity(canTap ? 1 : 0.5)
            case .finished:
                EmptyView()
            }
        }
    }
    
    private func setupGame() {
        totalSteps = 6 + level
        currentStep = 0
        instability = 0.5
        gameState = .ready
        showResult = false
        canTap = true
        stepStates = Array(repeating: .pending, count: totalSteps)
    }
    
    private func resetGame() {
        withAnimation(.easeOut(duration: 0.3)) {
            showResult = false
        }
        setupGame()
    }
    
    private func startGame() {
        gameState = .playing
        startInstabilityTimer()
    }
    
    private func startInstabilityTimer() {
        var phase: CGFloat = 0
        
        timer = Timer.scheduledTimer(withTimeInterval: 0.016, repeats: true) { _ in
            phase += 0.05
            
            // Add randomness based on step progress
            let progressFactor = CGFloat(currentStep) / CGFloat(totalSteps)
            let randomness = CGFloat.random(in: -0.02...0.02) * (1 + progressFactor)
            
            // Oscillate with increasing intensity
            let oscillation = sin(phase * (1 + progressFactor * 0.5)) * maxInstability * (0.5 + progressFactor * 0.5)
            
            instability = 0.5 + oscillation + randomness
            instability = max(0.05, min(0.95, instability))
        }
    }
    
    private func attemptStep() {
        guard canTap else { return }
        canTap = false
        
        let normalizedInstability = abs(instability - 0.5) * 2
        let isStable = normalizedInstability < safeWindow
        
        if isStable {
            // Success
            stepStates[currentStep] = .completed
            currentStep += 1
            
            if currentStep >= totalSteps {
                // Level complete
                endGame(success: true)
            } else {
                // Continue
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    canTap = true
                }
            }
        } else {
            // Failure
            stepStates[currentStep] = .failed
            endGame(success: false)
        }
    }
    
    private func endGame(success: Bool) {
        stopTimer()
        gameState = .finished
        isSuccess = success
        
        let score = success ? (currentStep * 10 + level * 5) : 0
        appState.updateProgress(for: .stepSequence, difficulty: difficulty, level: level, completed: success, score: score)
        
        withAnimation(.spring(response: 0.4)) {
            showResult = true
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}

enum StepState {
    case pending
    case completed
    case failed
}

#Preview {
    NavigationView {
        StepSequenceGame(
            appState: AppStateManager.shared,
            difficulty: .easy,
            level: 1
        )
    }
    .navigationViewStyle(.stack)
}

