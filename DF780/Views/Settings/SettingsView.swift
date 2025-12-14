//
//  SettingsView.swift
//  DF780
//

import SwiftUI

struct SettingsView: View {
    @ObservedObject var appState: AppStateManager
    @Environment(\.presentationMode) private var presentationMode
    @State private var showResetConfirmation = false
    @State private var appearAnimation = false
    
    var body: some View {
        ZStack {
            AnimatedBackground()
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 28) {
                    // Stats header
                    statsHeader
                        .opacity(appearAnimation ? 1 : 0)
                        .offset(y: appearAnimation ? 0 : -20)
                    
                    // Main stats grid
                    mainStatsGrid
                        .opacity(appearAnimation ? 1 : 0)
                        .offset(y: appearAnimation ? 0 : 20)
                    
                    // Game breakdown
                    gameBreakdown
                        .opacity(appearAnimation ? 1 : 0)
                        .offset(y: appearAnimation ? 0 : 30)
                    
                    // Reset section
                    resetSection
                        .opacity(appearAnimation ? 1 : 0)
                        .offset(y: appearAnimation ? 0 : 40)
                    
                    Spacer(minLength: 60)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
            }
            
            // Reset confirmation
            if showResetConfirmation {
                ResetConfirmationOverlay(
                    onConfirm: {
                        appState.resetProgress()
                        withAnimation {
                            showResetConfirmation = false
                        }
                    },
                    onCancel: {
                        withAnimation {
                            showResetConfirmation = false
                        }
                    }
                )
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
    
    private var statsHeader: some View {
        VStack(spacing: 8) {
            Text("Your Statistics")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            Text("Track your progress and achievements")
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
    }
    
    private var mainStatsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
            StatCard(
                title: "Total Sessions",
                value: "\(appState.statistics.totalSessions)",
                iconName: "play.circle.fill",
                color: Color("PrimaryAccent")
            )
            
            StatCard(
                title: "Best Streak",
                value: "\(appState.statistics.bestStreak)",
                iconName: "flame.fill",
                color: Color("SecondaryAccent")
            )
            
            StatCard(
                title: "Levels Completed",
                value: "\(appState.totalCompletedLevels())",
                iconName: "checkmark.circle.fill",
                color: Color("PrimaryAccent")
            )
            
            StatCard(
                title: "Time Spent",
                value: appState.statistics.formattedTimeSpent,
                iconName: "clock.fill",
                color: Color("PrimaryAccent").opacity(0.8)
            )
        }
    }
    
    private var gameBreakdown: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("GAME BREAKDOWN")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.5))
                .tracking(1)
            
            VStack(spacing: 12) {
                ForEach(GameType.allCases) { game in
                    GameStatRow(
                        game: game,
                        progress: appState.progress(for: game)
                    )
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
    
    private var resetSection: some View {
        VStack(spacing: 16) {
            Text("DANGER ZONE")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(Color("SecondaryAccent").opacity(0.7))
                .tracking(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            Button(action: {
                withAnimation(.spring(response: 0.3)) {
                    showResetConfirmation = true
                }
            }) {
                HStack(spacing: 12) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 18, weight: .medium))
                    
                    Text("Reset All Progress")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                }
                .foregroundColor(Color("SecondaryAccent"))
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color("SecondaryAccent").opacity(0.1))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color("SecondaryAccent").opacity(0.25), lineWidth: 1)
                        )
                )
            }
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let iconName: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.15))
                    .frame(width: 48, height: 48)
                
                Image(systemName: iconName)
                    .font(.system(size: 22, weight: .medium))
                    .foregroundColor(color)
            }
            
            VStack(spacing: 6) {
                Text(value)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Text(title)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.5))
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )
        )
    }
}

struct GameStatRow: View {
    let game: GameType
    let progress: GameProgress
    
    private var totalLevels: Int {
        Difficulty.allCases.reduce(0) { $0 + $1.levelCount }
    }
    
    private var completedLevels: Int {
        progress.totalCompleted
    }
    
    private var completionPercentage: CGFloat {
        totalLevels > 0 ? CGFloat(completedLevels) / CGFloat(totalLevels) : 0
    }
    
    var body: some View {
        HStack(spacing: 14) {
            // Icon
            ZStack {
                Circle()
                    .fill(Color("PrimaryAccent").opacity(0.15))
                    .frame(width: 44, height: 44)
                
                Image(systemName: game.iconName)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(Color("PrimaryAccent"))
            }
            
            // Info
            VStack(alignment: .leading, spacing: 4) {
                Text(game.rawValue)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                
                Text("\(completedLevels) of \(totalLevels) levels")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.5))
            }
            
            Spacer()
            
            // Progress ring
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.1), lineWidth: 4)
                    .frame(width: 40, height: 40)
                
                Circle()
                    .trim(from: 0, to: completionPercentage)
                    .stroke(Color("PrimaryAccent"), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .frame(width: 40, height: 40)
                    .rotationEffect(.degrees(-90))
                
                Text("\(Int(completionPercentage * 100))%")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color.white.opacity(0.03))
        )
    }
}

struct ResetConfirmationOverlay: View {
    let onConfirm: () -> Void
    let onCancel: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.75)
                .ignoresSafeArea()
                .onTapGesture(perform: onCancel)
            
            VStack(spacing: 24) {
                // Icon
                ZStack {
                    Circle()
                        .fill(Color("SecondaryAccent").opacity(0.2))
                        .frame(width: 80, height: 80)
                    
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 36, weight: .medium))
                        .foregroundColor(Color("SecondaryAccent"))
                }
                
                // Text
                VStack(spacing: 12) {
                    Text("Reset Progress?")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    
                    Text("This will erase all your progress, statistics, and achievements. This action cannot be undone.")
                        .font(.system(size: 15, weight: .regular, design: .rounded))
                        .foregroundColor(.white.opacity(0.6))
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                }
                
                // Buttons
                VStack(spacing: 12) {
                    Button(action: onConfirm) {
                        Text("Reset Everything")
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(Color("SecondaryAccent"))
                            )
                    }
                    
                    SecondaryButton(title: "Cancel") {
                        onCancel()
                    }
                }
            }
            .padding(28)
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color("PrimaryBackground"))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )
            )
            .padding(.horizontal, 28)
        }
    }
}

#Preview {
    NavigationView {
        SettingsView(appState: AppStateManager.shared)
    }
    .navigationViewStyle(.stack)
}

