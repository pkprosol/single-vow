//
//  ActiveVowView.swift
//  Single Vow
//
//  Created by Piotr Prosol on 12/28/25.
//

import SwiftUI
import SwiftData

struct ActiveVowView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var vow: Vow

    @State private var currentTime = Date()
    @State private var showingSlipAlert = false
    @State private var showingDetails = false

    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Goal card
                    goalCard

                    // Timer display
                    timerDisplay

                    // Next reward progress
                    if let nextReward = nextUnclaimedReward {
                        nextRewardCard(reward: nextReward)
                    }

                    // Rewards list
                    rewardsList

                    // Slip button
                    slipButton
                }
                .padding()
            }
            .navigationTitle("Single Vow")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingDetails = true
                    } label: {
                        Image(systemName: "info.circle")
                    }
                }
            }
            .sheet(isPresented: $showingDetails) {
                VowDetailsSheet(vow: vow)
            }
            .alert("Did you slip?", isPresented: $showingSlipAlert) {
                Button("Yes, reset timer", role: .destructive) {
                    handleSlip()
                }
                Button("No, cancel", role: .cancel) { }
            } message: {
                if let recovery = vow.recoveryPlan {
                    Text("Remember: \(recovery)")
                } else {
                    Text("Your timer will reset but you can keep going!")
                }
            }
            .onReceive(timer) { _ in
                currentTime = Date()
            }
        }
    }

    // MARK: - Components

    private var goalCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(vow.goal)
                .font(.title2)
                .fontWeight(.semibold)

            if vow.breakCount > 0 {
                Text("Resets: \(vow.breakCount)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }

    private var timerDisplay: some View {
        VStack(spacing: 8) {
            Text(formattedTime)
                .font(.system(size: 56, weight: .bold, design: .monospaced))
                .contentTransition(.numericText())

            Text("and counting...")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 24)
    }

    private var streakSeconds: Int {
        Int(currentTime.timeIntervalSince(vow.currentStreakStart))
    }

    private var formattedTime: String {
        let total = max(0, streakSeconds)
        let days = total / 86400
        let hours = (total % 86400) / 3600
        let minutes = (total % 3600) / 60
        let seconds = total % 60

        if days > 0 {
            return String(format: "%dd %02d:%02d:%02d", days, hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        }
    }

    private var nextUnclaimedReward: IntervalReward? {
        vow.rewards
            .filter { !$0.claimed && $0.intervalSeconds > streakSeconds }
            .sorted { $0.intervalSeconds < $1.intervalSeconds }
            .first
    }

    private func nextRewardCard(reward: IntervalReward) -> some View {
        let progress = Double(streakSeconds) / Double(reward.intervalSeconds)
        let remaining = reward.intervalSeconds - streakSeconds

        return VStack(spacing: 12) {
            HStack {
                Text("Next reward")
                    .font(.headline)
                Spacer()
                Text(formatSeconds(remaining) + " to go")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            ProgressView(value: progress)
                .tint(.green)

            HStack {
                Image(systemName: "gift.fill")
                    .foregroundStyle(.orange)
                Text(reward.rewardText)
                    .font(.subheadline)
                Spacer()
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }

    private var rewardsList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Milestones")
                .font(.headline)

            ForEach(vow.rewards.sorted { $0.intervalSeconds < $1.intervalSeconds }) { reward in
                rewardRow(reward: reward)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func rewardRow(reward: IntervalReward) -> some View {
        let isEarned = streakSeconds >= reward.intervalSeconds

        return HStack {
            Image(systemName: reward.claimed ? "checkmark.circle.fill" : (isEarned ? "gift.fill" : "circle"))
                .foregroundStyle(reward.claimed ? .green : (isEarned ? .orange : .secondary))

            VStack(alignment: .leading) {
                Text(reward.intervalDescription)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Text(reward.rewardText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if isEarned && !reward.claimed {
                Button("Claim") {
                    reward.claimed = true
                    reward.claimedAt = Date()
                    try? modelContext.save()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            } else if reward.claimed {
                Text("Claimed")
                    .font(.caption)
                    .foregroundStyle(.green)
            }
        }
        .padding()
        .background(Color(.tertiarySystemBackground))
        .cornerRadius(8)
    }

    private var slipButton: some View {
        Button {
            showingSlipAlert = true
        } label: {
            Label("I slipped up", systemImage: "arrow.counterclockwise")
        }
        .buttonStyle(.bordered)
        .tint(.red)
        .padding(.top, 16)
    }

    // MARK: - Helpers

    private func formatSeconds(_ seconds: Int) -> String {
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60

        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else if minutes > 0 {
            return "\(minutes)m"
        } else {
            return "\(seconds)s"
        }
    }

    private func handleSlip() {
        vow.markBroken()
        // Reset unclaimed rewards
        for reward in vow.rewards where !reward.claimed {
            reward.claimed = false
        }
        try? modelContext.save()
    }
}

// MARK: - Details Sheet

struct VowDetailsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Bindable var vow: Vow

    @State private var showingAbandonAlert = false

    var body: some View {
        NavigationStack {
            List {
                Section("Goal") {
                    Text(vow.goal)
                }

                if let rules = vow.rules, !rules.isEmpty {
                    Section("Rules") {
                        Text(rules)
                    }
                }

                if let recovery = vow.recoveryPlan, !recovery.isEmpty {
                    Section("Recovery Plan") {
                        Text(recovery)
                    }
                }

                Section("Stats") {
                    LabeledContent("Started", value: vow.startedAt?.formatted(date: .abbreviated, time: .shortened) ?? "N/A")
                    LabeledContent("Resets", value: "\(vow.breakCount)")
                    LabeledContent("Rewards Claimed", value: "\(vow.rewards.filter { $0.claimed }.count) / \(vow.rewards.count)")
                }

                Section {
                    Button("Abandon Vow", role: .destructive) {
                        showingAbandonAlert = true
                    }
                }
            }
            .navigationTitle("Vow Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .alert("Abandon this vow?", isPresented: $showingAbandonAlert) {
                Button("Abandon", role: .destructive) {
                    modelContext.delete(vow)
                    try? modelContext.save()
                    dismiss()
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("This will delete your vow and all progress. This cannot be undone.")
            }
        }
    }
}

#Preview {
    let container = try! ModelContainer(for: Vow.self, IntervalReward.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    let vow = Vow()
    vow.goal = "Don't vape"
    vow.rules = "No nicotine products at all"
    vow.recoveryPlan = "Reset and start fresh, no beating myself up"
    vow.activate()

    let reward1 = IntervalReward(intervalSeconds: 3600, rewardText: "Get a coffee")
    let reward2 = IntervalReward(intervalSeconds: 10800, rewardText: "Get a Coke")
    let reward3 = IntervalReward(intervalSeconds: 86400, rewardText: "Nice dinner out")
    vow.rewards = [reward1, reward2, reward3]

    container.mainContext.insert(vow)

    return ActiveVowView(vow: vow)
        .modelContainer(container)
}
