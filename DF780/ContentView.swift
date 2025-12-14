//
//  ContentView.swift
//  DF780
//
//  Created by IGOR on 13/12/2025.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var appState = AppStateManager.shared
    
    var body: some View {
        Group {
            if appState.hasCompletedOnboarding {
                MainHubView(appState: appState)
            } else {
                OnboardingView(appState: appState)
            }
        }
        .preferredColorScheme(.dark)
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)) { _ in
            appState.endSession()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            appState.startSession()
        }
    }
}

#Preview {
    ContentView()
}
