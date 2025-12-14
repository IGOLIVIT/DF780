//
//  GameState.swift
//  DF780
//

import SwiftUI
import Combine

// MARK: - Difficulty Enum
enum Difficulty: String, CaseIterable, Identifiable {
    case easy = "Easy"
    case medium = "Medium"
    case hard = "Hard"
    
    var id: String { rawValue }
    
    var levelCount: Int {
        switch self {
        case .easy: return 15
        case .medium: return 12
        case .hard: return 10
        }
    }
    
    var baseSpeed: Double {
        switch self {
        case .easy: return 1.0
        case .medium: return 1.5
        case .hard: return 2.0
        }
    }
    
    var marginMultiplier: Double {
        switch self {
        case .easy: return 1.0
        case .medium: return 0.7
        case .hard: return 0.5
        }
    }
}

// MARK: - Game Type Enum
enum GameType: String, CaseIterable, Identifiable {
    case risingThreshold = "Rising Threshold"
    case stepSequence = "Step Sequence"
    case signalDrift = "Signal Drift"
    
    var id: String { rawValue }
    
    var iconName: String {
        switch self {
        case .risingThreshold: return "chart.bar.fill"
        case .stepSequence: return "stairs"
        case .signalDrift: return "waveform.path"
        }
    }
    
    var description: String {
        switch self {
        case .risingThreshold:
            return "Stop the rising bar inside the shrinking safe zone"
        case .stepSequence:
            return "Advance carefully through unstable steps"
        case .signalDrift:
            return "Lock the drifting signal at the perfect moment"
        }
    }
    
    var rules: [String] {
        switch self {
        case .risingThreshold:
            return [
                "A bar fills continuously over time",
                "Stop it inside the highlighted safe zone",
                "Each level increases speed and shrinks the zone",
                "Perfect timing leads to mastery"
            ]
        case .stepSequence:
            return [
                "Tap to advance one step at a time",
                "Each step increases instability",
                "Wait for the right moment to proceed",
                "One wrong tap ends the level"
            ]
        case .signalDrift:
            return [
                "A signal moves unpredictably",
                "Lock it when it enters the target zone",
                "Higher levels add decoys and speed",
                "Trust your instincts"
            ]
        }
    }
}

// MARK: - Level Progress
struct LevelProgress: Codable {
    var completed: Bool = false
    var bestScore: Int = 0
    var attempts: Int = 0
}

// MARK: - Game Progress
struct GameProgress: Codable {
    var easyLevels: [Int: LevelProgress] = [:]
    var mediumLevels: [Int: LevelProgress] = [:]
    var hardLevels: [Int: LevelProgress] = [:]
    
    func levels(for difficulty: Difficulty) -> [Int: LevelProgress] {
        switch difficulty {
        case .easy: return easyLevels
        case .medium: return mediumLevels
        case .hard: return hardLevels
        }
    }
    
    mutating func setLevel(_ level: Int, progress: LevelProgress, for difficulty: Difficulty) {
        switch difficulty {
        case .easy: easyLevels[level] = progress
        case .medium: mediumLevels[level] = progress
        case .hard: hardLevels[level] = progress
        }
    }
    
    func completedCount(for difficulty: Difficulty) -> Int {
        levels(for: difficulty).values.filter { $0.completed }.count
    }
    
    var totalCompleted: Int {
        Difficulty.allCases.reduce(0) { $0 + completedCount(for: $1) }
    }
}

// MARK: - Statistics
struct GameStatistics: Codable {
    var totalSessions: Int = 0
    var bestStreak: Int = 0
    var currentStreak: Int = 0
    var totalLevelsCompleted: Int = 0
    var totalTimeSpent: TimeInterval = 0
    var lastPlayedDate: Date?
    
    var formattedTimeSpent: String {
        let hours = Int(totalTimeSpent) / 3600
        let minutes = (Int(totalTimeSpent) % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }
}

// MARK: - App State Manager
class AppStateManager: ObservableObject {
    static let shared = AppStateManager()
    
    @Published var hasCompletedOnboarding: Bool {
        didSet {
            UserDefaults.standard.set(hasCompletedOnboarding, forKey: "hasCompletedOnboarding")
        }
    }
    
    @Published var risingThresholdProgress: GameProgress {
        didSet { saveProgress() }
    }
    
    @Published var stepSequenceProgress: GameProgress {
        didSet { saveProgress() }
    }
    
    @Published var signalDriftProgress: GameProgress {
        didSet { saveProgress() }
    }
    
    @Published var statistics: GameStatistics {
        didSet { saveStatistics() }
    }
    
    private var sessionStartTime: Date?
    
    init() {
        self.hasCompletedOnboarding = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
        self.risingThresholdProgress = GameProgress()
        self.stepSequenceProgress = GameProgress()
        self.signalDriftProgress = GameProgress()
        self.statistics = GameStatistics()
        
        loadProgress()
        loadStatistics()
        startSession()
    }
    
    func progress(for gameType: GameType) -> GameProgress {
        switch gameType {
        case .risingThreshold: return risingThresholdProgress
        case .stepSequence: return stepSequenceProgress
        case .signalDrift: return signalDriftProgress
        }
    }
    
    func updateProgress(for gameType: GameType, difficulty: Difficulty, level: Int, completed: Bool, score: Int) {
        var progress = progress(for: gameType)
        var levelProgress = progress.levels(for: difficulty)[level] ?? LevelProgress()
        
        levelProgress.attempts += 1
        if completed {
            levelProgress.completed = true
            levelProgress.bestScore = max(levelProgress.bestScore, score)
            statistics.currentStreak += 1
            statistics.bestStreak = max(statistics.bestStreak, statistics.currentStreak)
            statistics.totalLevelsCompleted += 1
        } else {
            statistics.currentStreak = 0
        }
        
        progress.setLevel(level, progress: levelProgress, for: difficulty)
        
        switch gameType {
        case .risingThreshold: risingThresholdProgress = progress
        case .stepSequence: stepSequenceProgress = progress
        case .signalDrift: signalDriftProgress = progress
        }
    }
    
    func totalCompletedLevels() -> Int {
        risingThresholdProgress.totalCompleted +
        stepSequenceProgress.totalCompleted +
        signalDriftProgress.totalCompleted
    }
    
    func startSession() {
        sessionStartTime = Date()
        statistics.totalSessions += 1
        statistics.lastPlayedDate = Date()
    }
    
    func endSession() {
        if let start = sessionStartTime {
            statistics.totalTimeSpent += Date().timeIntervalSince(start)
        }
    }
    
    func resetProgress() {
        risingThresholdProgress = GameProgress()
        stepSequenceProgress = GameProgress()
        signalDriftProgress = GameProgress()
        statistics = GameStatistics()
        saveProgress()
        saveStatistics()
        startSession()
    }
    
    private func saveProgress() {
        if let data = try? JSONEncoder().encode(risingThresholdProgress) {
            UserDefaults.standard.set(data, forKey: "risingThresholdProgress")
        }
        if let data = try? JSONEncoder().encode(stepSequenceProgress) {
            UserDefaults.standard.set(data, forKey: "stepSequenceProgress")
        }
        if let data = try? JSONEncoder().encode(signalDriftProgress) {
            UserDefaults.standard.set(data, forKey: "signalDriftProgress")
        }
    }
    
    private func loadProgress() {
        if let data = UserDefaults.standard.data(forKey: "risingThresholdProgress"),
           let progress = try? JSONDecoder().decode(GameProgress.self, from: data) {
            risingThresholdProgress = progress
        }
        if let data = UserDefaults.standard.data(forKey: "stepSequenceProgress"),
           let progress = try? JSONDecoder().decode(GameProgress.self, from: data) {
            stepSequenceProgress = progress
        }
        if let data = UserDefaults.standard.data(forKey: "signalDriftProgress"),
           let progress = try? JSONDecoder().decode(GameProgress.self, from: data) {
            signalDriftProgress = progress
        }
    }
    
    private func saveStatistics() {
        if let data = try? JSONEncoder().encode(statistics) {
            UserDefaults.standard.set(data, forKey: "gameStatistics")
        }
    }
    
    private func loadStatistics() {
        if let data = UserDefaults.standard.data(forKey: "gameStatistics"),
           let stats = try? JSONDecoder().decode(GameStatistics.self, from: data) {
            statistics = stats
        }
    }
}

