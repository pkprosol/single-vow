//
//  VowModels.swift
//  Single Vow
//
//  Created by Piotr Prosol on 12/28/25.
//

import Foundation
import SwiftData

// MARK: - Enums

enum VowStatus: String, Codable {
    case draft
    case active
    case broken
    case completed
}

// MARK: - Reward Model

@Model
final class IntervalReward {
    var id: UUID
    var intervalSeconds: Int // e.g., 3600 = 1 hour, 86400 = 24 hours
    var rewardText: String
    var claimed: Bool
    var claimedAt: Date?

    @Relationship(inverse: \Vow.rewards) var vow: Vow?

    init(intervalSeconds: Int, rewardText: String) {
        self.id = UUID()
        self.intervalSeconds = intervalSeconds
        self.rewardText = rewardText
        self.claimed = false
        self.claimedAt = nil
    }

    var intervalDescription: String {
        let hours = intervalSeconds / 3600
        let minutes = (intervalSeconds % 3600) / 60

        if hours >= 24 {
            let days = hours / 24
            return days == 1 ? "1 day" : "\(days) days"
        } else if hours > 0 {
            if minutes > 0 {
                return "\(hours)h \(minutes)m"
            }
            return hours == 1 ? "1 hour" : "\(hours) hours"
        } else {
            return minutes == 1 ? "1 minute" : "\(minutes) minutes"
        }
    }
}

// MARK: - Main Vow Model

@Model
final class Vow {
    var id: UUID
    var createdAt: Date
    var startedAt: Date?
    var status: String

    // Core fields
    var goal: String
    var rules: String?
    var recoveryPlan: String?

    // Tracking
    var lastBrokenAt: Date?
    var breakCount: Int

    @Relationship(deleteRule: .cascade) var rewards: [IntervalReward]

    init() {
        self.id = UUID()
        self.createdAt = Date()
        self.startedAt = nil
        self.status = VowStatus.draft.rawValue
        self.goal = ""
        self.rules = nil
        self.recoveryPlan = nil
        self.lastBrokenAt = nil
        self.breakCount = 0
        self.rewards = []
    }

    var statusEnum: VowStatus {
        get { VowStatus(rawValue: status) ?? .draft }
        set { status = newValue.rawValue }
    }

    var isActive: Bool {
        statusEnum == .active
    }

    var currentStreakStart: Date {
        lastBrokenAt ?? startedAt ?? createdAt
    }

    var currentStreakSeconds: Int {
        guard isActive else { return 0 }
        return Int(Date().timeIntervalSince(currentStreakStart))
    }

    func markBroken() {
        lastBrokenAt = Date()
        breakCount += 1
    }

    func activate() {
        statusEnum = .active
        startedAt = Date()
    }
}
