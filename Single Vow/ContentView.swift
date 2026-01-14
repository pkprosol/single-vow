//
//  ContentView.swift
//  Single Vow
//
//  Created by Piotr Prosol on 12/28/25.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(
        filter: #Predicate<Vow> { $0.status == "active" },
        sort: [SortDescriptor(\.createdAt, order: .reverse)]
    ) private var activeVows: [Vow]

    var body: some View {
        Group {
            if let vow = activeVows.first {
                ActiveVowView(vow: vow)
            } else {
                CreateVowView()
            }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Vow.self, IntervalReward.self], inMemory: true)
}
