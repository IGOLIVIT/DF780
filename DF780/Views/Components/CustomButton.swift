//
//  CustomButton.swift
//  DF780
//

import SwiftUI

struct PrimaryButton: View {
    let title: String
    let action: () -> Void
    var isEnabled: Bool = true
    
    @State private var isPressed = false
    
    var body: some View {
        Button(action: {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                isPressed = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                    isPressed = false
                }
                action()
            }
        }) {
            Text(title)
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundColor(Color("PrimaryBackground"))
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color("PrimaryAccent"),
                                        Color("PrimaryAccent").opacity(0.85)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.white.opacity(0.2), lineWidth: 1)
                    }
                )
                .scaleEffect(isPressed ? 0.96 : 1.0)
                .shadow(color: Color("PrimaryAccent").opacity(0.4), radius: isPressed ? 4 : 8, y: isPressed ? 2 : 4)
        }
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1.0 : 0.5)
    }
}

struct SecondaryButton: View {
    let title: String
    let action: () -> Void
    var iconName: String? = nil
    
    @State private var isPressed = false
    
    var body: some View {
        Button(action: {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                isPressed = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                    isPressed = false
                }
                action()
            }
        }) {
            HStack(spacing: 8) {
                if let iconName = iconName {
                    Image(systemName: iconName)
                        .font(.system(size: 16, weight: .medium))
                }
                Text(title)
                    .font(.system(size: 16, weight: .medium, design: .rounded))
            }
            .foregroundColor(Color("PrimaryAccent"))
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color("PrimaryAccent").opacity(0.12))
                    
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(Color("PrimaryAccent").opacity(0.3), lineWidth: 1)
                }
            )
            .scaleEffect(isPressed ? 0.97 : 1.0)
        }
    }
}

struct GameActionButton: View {
    let title: String
    let action: () -> Void
    var size: CGFloat = 80
    
    @State private var isPressed = false
    @State private var pulseScale: CGFloat = 1.0
    
    var body: some View {
        Button(action: {
            withAnimation(.spring(response: 0.2, dampingFraction: 0.5)) {
                isPressed = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                withAnimation(.spring(response: 0.2, dampingFraction: 0.5)) {
                    isPressed = false
                }
                action()
            }
        }) {
            ZStack {
                // Pulse ring
                Circle()
                    .stroke(Color("PrimaryAccent").opacity(0.3), lineWidth: 2)
                    .frame(width: size + 20, height: size + 20)
                    .scaleEffect(pulseScale)
                    .opacity(2 - pulseScale)
                
                // Main button
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color("PrimaryAccent"),
                                Color("PrimaryAccent").opacity(0.8)
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: size / 2
                        )
                    )
                    .frame(width: size, height: size)
                    .shadow(color: Color("PrimaryAccent").opacity(0.5), radius: 12, y: 4)
                
                Text(title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(Color("PrimaryBackground"))
            }
            .scaleEffect(isPressed ? 0.9 : 1.0)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: false)) {
                pulseScale = 1.5
            }
        }
    }
}

struct BackButton: View {
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                Text("Back")
                    .font(.system(size: 16, weight: .medium, design: .rounded))
            }
            .foregroundColor(Color("PrimaryAccent"))
        }
    }
}

#Preview {
    ZStack {
        Color("PrimaryBackground").ignoresSafeArea()
        
        VStack(spacing: 24) {
            PrimaryButton(title: "Continue", action: {})
            SecondaryButton(title: "Settings", action: {}, iconName: "gear")
            GameActionButton(title: "STOP", action: {})
        }
        .padding()
    }
}

