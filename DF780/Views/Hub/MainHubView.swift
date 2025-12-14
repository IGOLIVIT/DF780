//
//  MainHubView.swift
//  DF780
//

import SwiftUI

struct MainHubView: View {
    @ObservedObject var appState: AppStateManager
    @State private var selectedGame: GameType?
    @State private var showSettings = false
    @State private var appearAnimation = false
    
    var body: some View {
        NavigationView {
            ZStack {
                AnimatedBackground()
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 28) {
                        // Header
                        headerSection
                            .opacity(appearAnimation ? 1 : 0)
                            .offset(y: appearAnimation ? 0 : -20)
                        
                        // Progress overview
                        progressSection
                            .opacity(appearAnimation ? 1 : 0)
                            .offset(y: appearAnimation ? 0 : 20)
                        
                        // Game cards
                        VStack(spacing: 16) {
                            ForEach(Array(GameType.allCases.enumerated()), id: \.element.id) { index, game in
                                NavigationLink(
                                    destination: GameSelectionView(appState: appState, gameType: game),
                                    tag: game,
                                    selection: $selectedGame
                                ) {
                                    GameCardContent(
                                        game: game,
                                        progress: appState.progress(for: game)
                                    )
                                }
                                .buttonStyle(PlainButtonStyle())
                                .opacity(appearAnimation ? 1 : 0)
                                .offset(y: appearAnimation ? 0 : 30)
                                .animation(.easeOut(duration: 0.5).delay(Double(index) * 0.1), value: appearAnimation)
                            }
                        }
                        
                        Spacer(minLength: 100)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                }
                
                // Hidden NavigationLink for settings
                NavigationLink(
                    destination: SettingsView(appState: appState),
                    isActive: $showSettings
                ) {
                    EmptyView()
                }
                .hidden()
            }
            .navigationBarHidden(true)
            .onAppear {
                withAnimation(.easeOut(duration: 0.6)) {
                    appearAnimation = true
                }
            }
        }
        .navigationViewStyle(.stack)
    }
    
    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Your Journey")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Text("Choose your path")
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.6))
            }
            
            Spacer()
            
            Button(action: { showSettings = true }) {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.1))
                        .frame(width: 44, height: 44)
                    
                    Image(systemName: "chart.bar.fill")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(Color("PrimaryAccent"))
                }
            }
        }
    }
    
    private var progressSection: some View {
        HStack(spacing: 16) {
            ProgressStatCard(
                title: "Completed",
                value: "\(appState.totalCompletedLevels())",
                iconName: "checkmark.circle.fill",
                color: Color("PrimaryAccent")
            )
            
            ProgressStatCard(
                title: "Best Streak",
                value: "\(appState.statistics.bestStreak)",
                iconName: "flame.fill",
                color: Color("SecondaryAccent")
            )
            
            ProgressStatCard(
                title: "Sessions",
                value: "\(appState.statistics.totalSessions)",
                iconName: "play.circle.fill",
                color: Color("PrimaryAccent").opacity(0.8)
            )
        }
    }
}

struct ProgressStatCard: View {
    let title: String
    let value: String
    let iconName: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: iconName)
                .font(.system(size: 20, weight: .medium))
                .foregroundColor(color)
            
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            Text(title)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.5))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )
        )
    }
}

struct GameCardContent: View {
    let game: GameType
    let progress: GameProgress
    
    @State private var isPressed = false
    
    private var completionPercentage: Int {
        let total = Difficulty.allCases.reduce(0) { $0 + $1.levelCount }
        let completed = progress.totalCompleted
        return total > 0 ? Int((Double(completed) / Double(total)) * 100) : 0
    }
    
    var body: some View {
        HStack(spacing: 16) {
            // Icon
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color("PrimaryAccent").opacity(0.25),
                                Color("PrimaryAccent").opacity(0.1)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 56, height: 56)
                
                Image(systemName: game.iconName)
                    .font(.system(size: 24, weight: .medium))
                    .foregroundColor(Color("PrimaryAccent"))
            }
            
            // Text
            VStack(alignment: .leading, spacing: 4) {
                Text(game.rawValue)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                
                Text(game.description)
                    .font(.system(size: 13, weight: .regular, design: .rounded))
                    .foregroundColor(.white.opacity(0.6))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            
            Spacer()
            
            // Progress indicator
            VStack(spacing: 4) {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.1), lineWidth: 3)
                        .frame(width: 44, height: 44)
                    
                    Circle()
                        .trim(from: 0, to: CGFloat(completionPercentage) / 100)
                        .stroke(Color("PrimaryAccent"), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .frame(width: 44, height: 44)
                        .rotationEffect(.degrees(-90))
                    
                    Text("\(completionPercentage)%")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                }
            }
        }
        .padding(20)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 20)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.08),
                                Color.white.opacity(0.03)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            }
        )
        .shadow(color: Color.black.opacity(0.2), radius: 10, y: 5)
    }
}

#Preview {
    MainHubView(appState: AppStateManager.shared)
}
