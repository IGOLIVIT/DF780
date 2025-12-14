//
//  SignalDriftGame.swift
//  DF780
//

import SwiftUI

struct SignalDriftGame: View {
    @ObservedObject var appState: AppStateManager
    let difficulty: Difficulty
    let level: Int
    
    @Environment(\.presentationMode) private var presentationMode
    @State private var gameState: GamePlayState = .ready
    @State private var signalPosition: CGFloat = 0.5
    @State private var targetPosition: CGFloat = 0.5
    @State private var decoyPositions: [CGFloat] = []
    @State private var showResult = false
    @State private var isSuccess = false
    @State private var timer: Timer?
    @State private var timeRemaining: Double = 10
    @State private var lockedPosition: CGFloat?
    @State private var appearAnimation = false
    
    private var targetWidth: CGFloat {
        let base: CGFloat = 0.18
        let difficultyReduction = (1.0 - difficulty.marginMultiplier) * 0.06
        let levelReduction = CGFloat(level - 1) * 0.008
        return max(0.06, base - difficultyReduction - levelReduction)
    }
    
    private var signalSpeed: Double {
        let base = difficulty.baseSpeed * 0.008
        let levelMultiplier = 1.0 + Double(level - 1) * 0.12
        return base * levelMultiplier
    }
    
    private var decoyCount: Int {
        switch difficulty {
        case .easy: return max(0, level / 5)
        case .medium: return max(1, level / 3)
        case .hard: return max(2, level / 2)
        }
    }
    
    private var gameDuration: Double {
        let base: Double = 12
        let reduction = Double(level - 1) * 0.3
        return max(5, base - reduction)
    }
    
    var body: some View {
        ZStack {
            AnimatedBackground()
            
            VStack(spacing: 24) {
                // Header
                gameHeader
                    .opacity(appearAnimation ? 1 : 0)
                
                // Timer
                if gameState == .playing {
                    timerView
                        .transition(.opacity.combined(with: .scale(scale: 0.9)))
                }
                
                Spacer()
                
                // Signal area
                signalArea
                    .opacity(appearAnimation ? 1 : 0)
                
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
            
            Text("Lock the signal in the target zone")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.6))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    
    private var timerView: some View {
        VStack(spacing: 8) {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.white.opacity(0.1))
                    
                    RoundedRectangle(cornerRadius: 6)
                        .fill(timerColor)
                        .frame(width: geometry.size.width * CGFloat(timeRemaining / gameDuration))
                        .animation(.linear(duration: 0.1), value: timeRemaining)
                }
            }
            .frame(height: 8)
            
            Text(String(format: "%.1f", timeRemaining))
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundColor(timerColor)
        }
    }
    
    private var timerColor: Color {
        if timeRemaining > gameDuration * 0.5 {
            return Color("PrimaryAccent")
        } else if timeRemaining > gameDuration * 0.25 {
            return Color("PrimaryAccent").opacity(0.7)
        }
        return Color("SecondaryAccent")
    }
    
    private var signalArea: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height: CGFloat = 200
            
            ZStack {
                // Background
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.white.opacity(0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )
                
                // Grid lines
                ForEach(0..<5, id: \.self) { i in
                    Rectangle()
                        .fill(Color.white.opacity(0.05))
                        .frame(width: 1)
                        .position(x: width * CGFloat(i + 1) / 6, y: height / 2)
                }
                
                // Target zone
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color("PrimaryAccent").opacity(0.2))
                    .frame(width: width * targetWidth, height: height - 40)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color("PrimaryAccent").opacity(0.5), lineWidth: 2)
                    )
                    .position(x: width * targetPosition, y: height / 2)
                
                // Decoys (if any)
                ForEach(0..<decoyPositions.count, id: \.self) { index in
                    DecoySignal(position: decoyPositions[index], width: width, height: height)
                }
                
                // Main signal
                ZStack {
                    // Glow
                    Circle()
                        .fill(Color("PrimaryAccent").opacity(0.3))
                        .frame(width: 40, height: 40)
                        .blur(radius: 10)
                    
                    // Signal dot
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color("PrimaryAccent"),
                                    Color("PrimaryAccent").opacity(0.7)
                                ],
                                center: .center,
                                startRadius: 0,
                                endRadius: 12
                            )
                        )
                        .frame(width: 24, height: 24)
                        .overlay(
                            Circle()
                                .stroke(Color.white.opacity(0.5), lineWidth: 2)
                        )
                }
                .position(x: width * (lockedPosition ?? signalPosition), y: height / 2)
                .animation(lockedPosition != nil ? .none : .linear(duration: 0.05), value: signalPosition)
                
                // Lock indicator
                if lockedPosition != nil {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .position(x: width * lockedPosition!, y: height / 2 - 30)
                }
            }
            .frame(height: height)
        }
        .frame(height: 200)
    }
    
    private var actionArea: some View {
        Group {
            switch gameState {
            case .ready:
                PrimaryButton(title: "Start", action: {
                    startGame()
                })
            case .playing:
                GameActionButton(title: "LOCK", action: {
                    lockSignal()
                }, size: 100)
            case .finished:
                EmptyView()
            }
        }
    }
    
    private func setupGame() {
        signalPosition = 0.5
        targetPosition = CGFloat.random(in: 0.2...0.8)
        lockedPosition = nil
        gameState = .ready
        showResult = false
        timeRemaining = gameDuration
        
        // Generate decoy positions
        decoyPositions = (0..<decoyCount).map { _ in
            CGFloat.random(in: 0.15...0.85)
        }
    }
    
    private func resetGame() {
        withAnimation(.easeOut(duration: 0.3)) {
            showResult = false
        }
        setupGame()
    }
    
    private func startGame() {
        gameState = .playing
        
        var time: Double = 0
        var driftDirection: CGFloat = CGFloat.random(in: -1...1) > 0 ? 1 : -1
        var nextDirectionChange = Double.random(in: 0.5...2.0)
        
        timer = Timer.scheduledTimer(withTimeInterval: 0.016, repeats: true) { _ in
            time += 0.016
            timeRemaining = max(0, gameDuration - time)
            
            // Change direction randomly
            if time > nextDirectionChange {
                driftDirection = -driftDirection
                nextDirectionChange = time + Double.random(in: 0.3...1.5)
            }
            
            // Add drift with noise
            let noise = CGFloat.random(in: -0.005...0.005)
            let drift = driftDirection * signalSpeed + noise
            
            signalPosition += drift
            
            // Bounce off edges
            if signalPosition <= 0.08 {
                signalPosition = 0.08
                driftDirection = abs(driftDirection)
            } else if signalPosition >= 0.92 {
                signalPosition = 0.92
                driftDirection = -abs(driftDirection)
            }
            
            // Update decoys
            for i in 0..<decoyPositions.count {
                let decoyDrift = CGFloat.random(in: -0.01...0.01)
                decoyPositions[i] += decoyDrift
                decoyPositions[i] = max(0.1, min(0.9, decoyPositions[i]))
            }
            
            // Time up
            if timeRemaining <= 0 {
                endGame(success: false)
            }
        }
    }
    
    private func lockSignal() {
        guard lockedPosition == nil else { return }
        
        lockedPosition = signalPosition
        
        // Check if in target zone
        let targetStart = targetPosition - targetWidth / 2
        let targetEnd = targetPosition + targetWidth / 2
        let isInTarget = signalPosition >= targetStart && signalPosition <= targetEnd
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            endGame(success: isInTarget)
        }
    }
    
    private func endGame(success: Bool) {
        stopTimer()
        gameState = .finished
        isSuccess = success
        
        let accuracy = 1.0 - abs(signalPosition - targetPosition)
        let score = success ? Int(accuracy * 100) + level * 5 : 0
        appState.updateProgress(for: .signalDrift, difficulty: difficulty, level: level, completed: success, score: score)
        
        withAnimation(.spring(response: 0.4)) {
            showResult = true
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}

struct DecoySignal: View {
    let position: CGFloat
    let width: CGFloat
    let height: CGFloat
    
    @State private var opacity: Double = 0.5
    
    var body: some View {
        Circle()
            .fill(Color("SecondaryAccent").opacity(opacity))
            .frame(width: 16, height: 16)
            .position(x: width * position, y: height / 2)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                    opacity = 0.3
                }
            }
    }
}

#Preview {
    NavigationView {
        SignalDriftGame(
            appState: AppStateManager.shared,
            difficulty: .easy,
            level: 1
        )
    }
    .navigationViewStyle(.stack)
}

