//
//  GameSelectionView.swift
//  DF780
//

import SwiftUI

struct GameSelectionView: View {
    @ObservedObject var appState: AppStateManager
    let gameType: GameType
    
    @Environment(\.presentationMode) private var presentationMode
    @State private var selectedDifficulty: Difficulty = .easy
    @State private var showRules = false
    @State private var selectedLevel: Int?
    @State private var navigateToGame = false
    @State private var appearAnimation = false
    
    private var progress: GameProgress {
        appState.progress(for: gameType)
    }
    
    var body: some View {
        ZStack {
            AnimatedBackground()
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    // Game header
                    gameHeader
                        .opacity(appearAnimation ? 1 : 0)
                        .offset(y: appearAnimation ? 0 : -20)
                    
                    // Rules button
                    rulesButton
                        .opacity(appearAnimation ? 1 : 0)
                    
                    // Difficulty selector
                    difficultySelector
                        .opacity(appearAnimation ? 1 : 0)
                        .offset(y: appearAnimation ? 0 : 20)
                    
                    // Level grid
                    levelGrid
                        .opacity(appearAnimation ? 1 : 0)
                        .offset(y: appearAnimation ? 0 : 30)
                    
                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
            }
            
            // Hidden navigation link for game
            NavigationLink(
                destination: gameDestination,
                isActive: $navigateToGame
            ) {
                EmptyView()
            }
            .hidden()
            
            // Rules overlay
            if showRules {
                RulesOverlay(game: gameType) {
                    withAnimation(.easeOut(duration: 0.3)) {
                        showRules = false
                    }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.95)))
            }
        }
        .navigationBarBackButtonHidden(true)
        .navigationBarItems(leading: BackButton {
            presentationMode.wrappedValue.dismiss()
        })
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                appearAnimation = true
            }
        }
    }
    
    @ViewBuilder
    private var gameDestination: some View {
        if let level = selectedLevel {
            switch gameType {
            case .risingThreshold:
                RisingThresholdGame(
                    appState: appState,
                    difficulty: selectedDifficulty,
                    level: level
                )
            case .stepSequence:
                StepSequenceGame(
                    appState: appState,
                    difficulty: selectedDifficulty,
                    level: level
                )
            case .signalDrift:
                SignalDriftGame(
                    appState: appState,
                    difficulty: selectedDifficulty,
                    level: level
                )
            }
        } else {
            EmptyView()
        }
    }
    
    private var gameHeader: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color("PrimaryAccent").opacity(0.15))
                    .frame(width: 100, height: 100)
                    .blur(radius: 15)
                
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color("PrimaryAccent").opacity(0.3),
                                Color("PrimaryAccent").opacity(0.1)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 80, height: 80)
                
                Image(systemName: gameType.iconName)
                    .font(.system(size: 36, weight: .medium))
                    .foregroundColor(Color("PrimaryAccent"))
            }
            
            Text(gameType.rawValue)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            Text(gameType.description)
                .font(.system(size: 15, weight: .regular, design: .rounded))
                .foregroundColor(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
        }
    }
    
    private var rulesButton: some View {
        Button(action: {
            withAnimation(.spring(response: 0.3)) {
                showRules = true
            }
        }) {
            HStack(spacing: 8) {
                Image(systemName: "book.fill")
                    .font(.system(size: 14, weight: .medium))
                Text("How to Play")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
            }
            .foregroundColor(Color("PrimaryAccent"))
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(
                Capsule()
                    .fill(Color("PrimaryAccent").opacity(0.12))
                    .overlay(
                        Capsule()
                            .stroke(Color("PrimaryAccent").opacity(0.2), lineWidth: 1)
                    )
            )
        }
    }
    
    private var difficultySelector: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("DIFFICULTY")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.5))
                .tracking(1)
            
            HStack(spacing: 12) {
                ForEach(Difficulty.allCases) { difficulty in
                    DifficultyButton(
                        difficulty: difficulty,
                        isSelected: selectedDifficulty == difficulty,
                        completedCount: progress.completedCount(for: difficulty)
                    ) {
                        withAnimation(.spring(response: 0.3)) {
                            selectedDifficulty = difficulty
                        }
                    }
                }
            }
        }
    }
    
    private var levelGrid: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("LEVELS")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.5))
                    .tracking(1)
                
                Spacer()
                
                Text("\(progress.completedCount(for: selectedDifficulty))/\(selectedDifficulty.levelCount)")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundColor(Color("PrimaryAccent"))
            }
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 5), spacing: 12) {
                ForEach(1...selectedDifficulty.levelCount, id: \.self) { level in
                    LevelButton(
                        level: level,
                        isCompleted: progress.levels(for: selectedDifficulty)[level]?.completed ?? false,
                        isUnlocked: isLevelUnlocked(level)
                    ) {
                        selectedLevel = level
                        navigateToGame = true
                    }
                }
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )
        )
    }
    
    private func isLevelUnlocked(_ level: Int) -> Bool {
        if level == 1 { return true }
        return progress.levels(for: selectedDifficulty)[level - 1]?.completed ?? false
    }
}

struct DifficultyButton: View {
    let difficulty: Difficulty
    let isSelected: Bool
    let completedCount: Int
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Text(difficulty.rawValue)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(isSelected ? Color("PrimaryBackground") : .white)
                
                Text("\(completedCount)/\(difficulty.levelCount)")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(isSelected ? Color("PrimaryBackground").opacity(0.7) : .white.opacity(0.5))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(isSelected ? Color("PrimaryAccent") : Color.white.opacity(0.08))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(isSelected ? Color.clear : Color.white.opacity(0.1), lineWidth: 1)
                    )
            )
        }
    }
}

struct LevelButton: View {
    let level: Int
    let isCompleted: Bool
    let isUnlocked: Bool
    let action: () -> Void
    
    @State private var isPressed = false
    
    var body: some View {
        Button(action: {
            guard isUnlocked else { return }
            withAnimation(.spring(response: 0.2)) {
                isPressed = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                withAnimation(.spring(response: 0.2)) {
                    isPressed = false
                }
                action()
            }
        }) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(backgroundColor)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(borderColor, lineWidth: 1)
                    )
                
                if isCompleted {
                    Image(systemName: "checkmark")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(Color("PrimaryBackground"))
                } else if isUnlocked {
                    Text("\(level)")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                } else {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.3))
                }
            }
            .frame(height: 56)
            .scaleEffect(isPressed ? 0.92 : 1.0)
        }
        .disabled(!isUnlocked)
    }
    
    private var backgroundColor: Color {
        if isCompleted {
            return Color("PrimaryAccent")
        } else if isUnlocked {
            return Color.white.opacity(0.1)
        } else {
            return Color.white.opacity(0.03)
        }
    }
    
    private var borderColor: Color {
        if isCompleted {
            return Color.clear
        } else if isUnlocked {
            return Color.white.opacity(0.15)
        } else {
            return Color.white.opacity(0.05)
        }
    }
}

struct RulesOverlay: View {
    let game: GameType
    let onDismiss: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()
                .onTapGesture(perform: onDismiss)
            
            VStack(spacing: 24) {
                // Header
                HStack {
                    Text("How to Play")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    Button(action: onDismiss) {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white.opacity(0.6))
                            .frame(width: 32, height: 32)
                            .background(Circle().fill(Color.white.opacity(0.1)))
                    }
                }
                
                // Rules
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(Array(game.rules.enumerated()), id: \.offset) { index, rule in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(index + 1)")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundColor(Color("PrimaryBackground"))
                                .frame(width: 28, height: 28)
                                .background(Circle().fill(Color("PrimaryAccent")))
                            
                            Text(rule)
                                .font(.system(size: 15, weight: .regular, design: .rounded))
                                .foregroundColor(.white.opacity(0.8))
                                .lineSpacing(4)
                        }
                    }
                }
                
                PrimaryButton(title: "Got it!") {
                    onDismiss()
                }
            }
            .padding(24)
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color("PrimaryBackground"))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )
            )
            .padding(.horizontal, 24)
        }
    }
}

#Preview {
    NavigationView {
        GameSelectionView(appState: AppStateManager.shared, gameType: .risingThreshold)
    }
    .navigationViewStyle(.stack)
}
