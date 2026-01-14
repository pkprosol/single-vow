//
//  CreateVowView.swift
//  Single Vow
//
//  Created by Piotr Prosol on 12/28/25.
//

import SwiftUI
import SwiftData

enum CreateStep: Int, CaseIterable {
    case goal = 0
    case rules = 1
    case rewards = 2
}

struct CreateVowView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var step: CreateStep = .goal
    @State private var vow: Vow

    init() {
        _vow = State(initialValue: Vow())
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Progress indicator
                ProgressView(value: Double(step.rawValue + 1), total: 3)
                    .tint(.primary)
                    .padding(.horizontal)
                    .padding(.top, 8)

                // Content
                Group {
                    switch step {
                    case .goal:
                        GoalStepView(goal: $vow.goal)
                    case .rules:
                        RulesStepView(rules: $vow.rules, recovery: $vow.recoveryPlan)
                    case .rewards:
                        RewardsStepView(vow: vow, modelContext: modelContext)
                    }
                }
                .padding()

                Spacer()

                // Navigation buttons
                HStack {
                    if step != .goal {
                        Button("Back") {
                            withAnimation {
                                step = CreateStep(rawValue: step.rawValue - 1) ?? .goal
                            }
                        }
                        .buttonStyle(.bordered)
                    }

                    Spacer()

                    if step == .rewards {
                        Button("Start Vow") {
                            startVow()
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(vow.goal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    } else {
                        Button("Next") {
                            withAnimation {
                                step = CreateStep(rawValue: step.rawValue + 1) ?? .rewards
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(step == .goal && vow.goal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
                .padding()
            }
            .navigationTitle(stepTitle)
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var stepTitle: String {
        switch step {
        case .goal: return "Your Goal"
        case .rules: return "Rules & Recovery"
        case .rewards: return "Rewards"
        }
    }

    private func startVow() {
        vow.activate()
        modelContext.insert(vow)
        try? modelContext.save()
    }
}

// MARK: - Step 1: Goal

struct GoalStepView: View {
    @Binding var goal: String

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("What's your goal?")
                .font(.headline)

            Text("Example: \"Don't vape\", \"Exercise daily\", \"No social media\"")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            TextField("Enter your goal...", text: $goal, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(3...6)
        }
    }
}

// MARK: - Step 2: Rules & Recovery

struct RulesStepView: View {
    @Binding var rules: String?
    @Binding var recovery: String?

    @State private var rulesText: String = ""
    @State private var recoveryText: String = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Rules section
                VStack(alignment: .leading, spacing: 8) {
                    Text("Rules / Guidelines")
                        .font(.headline)

                    Text("Optional: Any specific criteria or conditions")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    TextField("e.g., \"No nicotine products of any kind\"", text: $rulesText, axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                        .lineLimit(2...4)
                        .onChange(of: rulesText) { _, newValue in
                            rules = newValue.isEmpty ? nil : newValue
                        }
                }

                Divider()

                // Recovery section
                VStack(alignment: .leading, spacing: 8) {
                    Text("Recovery Plan")
                        .font(.headline)

                    Text("What happens if you slip up? How do you get back on track?")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    TextField("e.g., \"Reset timer and start fresh, no punishment\"", text: $recoveryText, axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                        .lineLimit(2...4)
                        .onChange(of: recoveryText) { _, newValue in
                            recovery = newValue.isEmpty ? nil : newValue
                        }
                }
            }
        }
        .onAppear {
            rulesText = rules ?? ""
            recoveryText = recovery ?? ""
        }
    }
}

// MARK: - Step 3: Rewards

struct RewardsStepView: View {
    var vow: Vow
    var modelContext: ModelContext

    @State private var showingAddReward = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Set milestone rewards")
                .font(.headline)

            Text("Reward yourself at intervals to stay motivated")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            // Rewards list
            if vow.rewards.isEmpty {
                ContentUnavailableView {
                    Label("No Rewards Yet", systemImage: "gift")
                } description: {
                    Text("Add rewards to celebrate your progress")
                }
            } else {
                List {
                    ForEach(vow.rewards.sorted(by: { $0.intervalSeconds < $1.intervalSeconds })) { reward in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(reward.intervalDescription)
                                    .font(.headline)
                                Text(reward.rewardText)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                    }
                    .onDelete(perform: deleteReward)
                }
                .listStyle(.plain)
            }

            Button {
                showingAddReward = true
            } label: {
                Label("Add Reward", systemImage: "plus.circle.fill")
            }
            .buttonStyle(.bordered)
        }
        .sheet(isPresented: $showingAddReward) {
            AddRewardSheet(vow: vow, modelContext: modelContext)
        }
    }

    private func deleteReward(at offsets: IndexSet) {
        let sorted = vow.rewards.sorted(by: { $0.intervalSeconds < $1.intervalSeconds })
        for index in offsets {
            let reward = sorted[index]
            modelContext.delete(reward)
        }
    }
}

// MARK: - Add Reward Sheet

struct AddRewardSheet: View {
    @Environment(\.dismiss) private var dismiss
    var vow: Vow
    var modelContext: ModelContext

    @State private var hours: Int = 1
    @State private var minutes: Int = 0
    @State private var rewardText: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Time Interval") {
                    Stepper("\(hours) hour\(hours == 1 ? "" : "s")", value: $hours, in: 0...168)
                    Stepper("\(minutes) minute\(minutes == 1 ? "" : "s")", value: $minutes, in: 0...59, step: 15)

                    Text("After \(formattedInterval)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Reward") {
                    TextField("What's your reward?", text: $rewardText, axis: .vertical)
                        .lineLimit(2...4)

                    Text("e.g., \"Get a coffee\", \"Watch an episode\", \"Buy something nice\"")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Add Reward")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        addReward()
                        dismiss()
                    }
                    .disabled(totalSeconds == 0 || rewardText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }

    private var totalSeconds: Int {
        (hours * 3600) + (minutes * 60)
    }

    private var formattedInterval: String {
        if hours == 0 && minutes == 0 {
            return "0 minutes"
        }
        var parts: [String] = []
        if hours > 0 {
            parts.append("\(hours) hour\(hours == 1 ? "" : "s")")
        }
        if minutes > 0 {
            parts.append("\(minutes) minute\(minutes == 1 ? "" : "s")")
        }
        return parts.joined(separator: " ")
    }

    private func addReward() {
        let reward = IntervalReward(intervalSeconds: totalSeconds, rewardText: rewardText)
        vow.rewards.append(reward)
    }
}

#Preview {
    CreateVowView()
        .modelContainer(for: [Vow.self, IntervalReward.self], inMemory: true)
}
