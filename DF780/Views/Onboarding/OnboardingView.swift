//
//  OnboardingView.swift
//  DF780
//

import SwiftUI

struct OnboardingView: View {
    @ObservedObject var appState: AppStateManager
    @State private var currentPage = 0
    @State private var backgroundOffset: CGFloat = 0
    
    private let pages: [OnboardingPage] = [
        OnboardingPage(
            iconName: "scope",
            title: "Focus & Timing",
            description: "Every moment matters. Train your instincts to recognize the perfect time to act.",
            buttonTitle: "Continue"
        ),
        OnboardingPage(
            iconName: "arrow.up.forward.circle.fill",
            title: "Progress Through Levels",
            description: "Each challenge builds upon the last. Master easy levels to unlock greater tests of skill.",
            buttonTitle: "Continue"
        ),
        OnboardingPage(
            iconName: "hand.raised.fill",
            title: "Know When to Stop",
            description: "The wisest choice is knowing when to hold. Balance risk with reward on your journey.",
            buttonTitle: "Begin"
        )
    ]
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Parallax background
                ParallaxBackground(offset: backgroundOffset)
                
                VStack(spacing: 0) {
                    Spacer()
                    
                    // Page content
                    TabView(selection: $currentPage) {
                        ForEach(0..<pages.count, id: \.self) { index in
                            OnboardingPageView(page: pages[index])
                                .tag(index)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    .frame(height: geometry.size.height * 0.6)
                    .onChange(of: currentPage) { newValue in
                        withAnimation(.easeInOut(duration: 0.5)) {
                            backgroundOffset = CGFloat(newValue) * 50
                        }
                    }
                    
                    // Page indicator
                    HStack(spacing: 12) {
                        ForEach(0..<pages.count, id: \.self) { index in
                            Capsule()
                                .fill(index == currentPage ? Color("PrimaryAccent") : Color.white.opacity(0.3))
                                .frame(width: index == currentPage ? 24 : 8, height: 8)
                                .animation(.spring(response: 0.3), value: currentPage)
                        }
                    }
                    .padding(.top, 32)
                    
                    Spacer()
                    
                    // Button
                    PrimaryButton(title: pages[currentPage].buttonTitle) {
                        if currentPage < pages.count - 1 {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                currentPage += 1
                            }
                        } else {
                            withAnimation(.easeOut(duration: 0.3)) {
                                appState.hasCompletedOnboarding = true
                            }
                        }
                    }
                    .padding(.horizontal, 32)
                    .padding(.bottom, 48)
                }
            }
        }
    }
}

struct OnboardingPage {
    let iconName: String
    let title: String
    let description: String
    let buttonTitle: String
}

struct OnboardingPageView: View {
    let page: OnboardingPage
    @State private var isVisible = false
    
    var body: some View {
        VStack(spacing: 32) {
            // Icon with glow
            ZStack {
                Circle()
                    .fill(Color("PrimaryAccent").opacity(0.15))
                    .frame(width: 140, height: 140)
                    .blur(radius: 20)
                
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color("PrimaryAccent").opacity(0.2),
                                Color("PrimaryAccent").opacity(0.05)
                            ],
                            center: .center,
                            startRadius: 20,
                            endRadius: 70
                        )
                    )
                    .frame(width: 120, height: 120)
                
                Image(systemName: page.iconName)
                    .font(.system(size: 48, weight: .light))
                    .foregroundColor(Color("PrimaryAccent"))
            }
            .scaleEffect(isVisible ? 1.0 : 0.8)
            .opacity(isVisible ? 1.0 : 0.0)
            
            VStack(spacing: 16) {
                Text(page.title)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                
                Text(page.description)
                    .font(.system(size: 17, weight: .regular, design: .rounded))
                    .foregroundColor(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 32)
            }
            .offset(y: isVisible ? 0 : 20)
            .opacity(isVisible ? 1.0 : 0.0)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) {
                isVisible = true
            }
        }
        .onDisappear {
            isVisible = false
        }
    }
}

struct ParallaxBackground: View {
    let offset: CGFloat
    @State private var floatPhase: CGFloat = 0
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Base
                Color("PrimaryBackground")
                
                // Gradient orbs with parallax
                ForEach(0..<4, id: \.self) { index in
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    index % 2 == 0 ? Color("PrimaryAccent").opacity(0.12) : Color("SecondaryAccent").opacity(0.1),
                                    Color.clear
                                ],
                                center: .center,
                                startRadius: 0,
                                endRadius: 200
                            )
                        )
                        .frame(width: 400, height: 400)
                        .offset(
                            x: CGFloat(index % 2 == 0 ? -100 : 100) - offset * CGFloat(index + 1) * 0.3,
                            y: CGFloat(index < 2 ? -150 : 200) + sin(floatPhase + Double(index)) * 20
                        )
                }
                
                // Floating particles
                ForEach(0..<8, id: \.self) { index in
                    Circle()
                        .fill(Color("PrimaryAccent").opacity(0.4))
                        .frame(width: CGFloat(3 + index % 3), height: CGFloat(3 + index % 3))
                        .offset(
                            x: CGFloat(-150 + index * 40) - offset * CGFloat(index % 3 + 1) * 0.5,
                            y: sin(floatPhase + Double(index) * 0.8) * 30 + CGFloat(index * 50 - 200)
                        )
                }
            }
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.linear(duration: 8).repeatForever(autoreverses: true)) {
                floatPhase = .pi * 2
            }
        }
    }
}

#Preview {
    OnboardingView(appState: AppStateManager.shared)
}

