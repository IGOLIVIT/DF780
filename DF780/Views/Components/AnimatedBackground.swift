//
//  AnimatedBackground.swift
//  DF780
//

import SwiftUI

struct AnimatedBackground: View {
    @State private var phase: CGFloat = 0
    @State private var particlePhase: CGFloat = 0
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Base gradient
                baseGradient
                
                // Animated orbs
                orbsView(geometry: geometry)
                
                // Subtle particles
                particlesView(geometry: geometry)
                
                // Top gradient overlay
                topOverlay(geometry: geometry)
                
                // Bottom gradient overlay
                bottomOverlay(geometry: geometry)
            }
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.linear(duration: 20).repeatForever(autoreverses: false)) {
                phase = .pi * 2
            }
            withAnimation(.linear(duration: 15).repeatForever(autoreverses: false)) {
                particlePhase = .pi * 2
            }
        }
    }
    
    private var baseGradient: some View {
        LinearGradient(
            colors: [
                Color("PrimaryBackground"),
                Color("PrimaryBackground").opacity(0.95),
                Color("SecondaryAccent").opacity(0.15)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
    
    private func orbsView(geometry: GeometryProxy) -> some View {
        ForEach(0..<5, id: \.self) { index in
            let xOffset = sin(phase + Double(index) * 1.2) * geometry.size.width * 0.3
            let yOffset = cos(phase + Double(index) * 0.8) * geometry.size.height * 0.2
            let xBase = geometry.size.width * CGFloat(index % 3 - 1) * 0.3
            let yBase = geometry.size.height * CGFloat(index / 2) * 0.3
            
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color("PrimaryAccent").opacity(0.15),
                            Color("PrimaryAccent").opacity(0.0)
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: 150
                    )
                )
                .frame(width: 300, height: 300)
                .offset(x: xOffset + xBase, y: yOffset + yBase)
        }
    }
    
    private func particlesView(geometry: GeometryProxy) -> some View {
        ForEach(0..<10, id: \.self) { index in
            let xOffset = sin(particlePhase * 0.5 + Double(index) * 0.7) * geometry.size.width * 0.3
            let yOffset = cos(particlePhase * 0.3 + Double(index) * 0.5) * geometry.size.height * 0.3
            let opacity = 0.5 + sin(particlePhase + Double(index)) * 0.3
            
            Circle()
                .fill(Color("PrimaryAccent").opacity(0.3))
                .frame(width: 3, height: 3)
                .offset(x: xOffset, y: yOffset)
                .opacity(opacity)
        }
    }
    
    private func topOverlay(geometry: GeometryProxy) -> some View {
        VStack {
            LinearGradient(
                colors: [
                    Color("PrimaryBackground"),
                    Color("PrimaryBackground").opacity(0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: geometry.size.height * 0.3)
            Spacer()
        }
    }
    
    private func bottomOverlay(geometry: GeometryProxy) -> some View {
        VStack {
            Spacer()
            LinearGradient(
                colors: [
                    Color("PrimaryBackground").opacity(0),
                    Color("PrimaryBackground").opacity(0.8)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: geometry.size.height * 0.2)
        }
    }
}

struct PulsingCircle: View {
    let color: Color
    let size: CGFloat
    @State private var isAnimating = false
    
    var body: some View {
        Circle()
            .fill(color.opacity(0.3))
            .frame(width: size, height: size)
            .scaleEffect(isAnimating ? 1.2 : 1.0)
            .opacity(isAnimating ? 0.5 : 0.8)
            .onAppear {
                withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                    isAnimating = true
                }
            }
    }
}

#Preview {
    AnimatedBackground()
}
