import SwiftUI

/// Pro feature: full searchable standup history, blocker trends, weekly recap.
struct InsightsView: View {
    @EnvironmentObject var appModel: AppModel
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    @State private var searchText = ""
    @State private var selectedTab = 0

    var filteredEntries: [StandupEntry] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return appModel.entries }
        return appModel.entries.filter {
            $0.didYesterday.lowercased().contains(q) ||
            $0.doingToday.lowercased().contains(q) ||
            $0.blockers.lowercased().contains(q)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                QMBackground()
                VStack(spacing: 0) {
                    // Tab picker
                    Picker("View", selection: $selectedTab) {
                        Text("History").tag(0)
                        Text("Recap").tag(1)
                        Text("Blockers").tag(2)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)

                    if selectedTab == 0 {
                        historyTab
                    } else if selectedTab == 1 {
                        recapTab
                    } else {
                        blockersTab
                    }
                }
            }
            .navigationTitle("Insights")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(Color.qmAccent)
                }
            }
        }
    }

    // MARK: - History Tab

    private var historyTab: some View {
        List {
            if appModel.entries.isEmpty {
                ContentUnavailableView(
                    "No Check-Ins Yet",
                    systemImage: "calendar.badge.plus",
                    description: Text("Your completed standups will appear here.")
                )
                .listRowBackground(Color.clear)
            } else {
                ForEach(filteredEntries, id: \.id) { entry in
                    entryRow(entry)
                }
                .onDelete { indexSet in
                    for i in indexSet {
                        appModel.deleteEntry(filteredEntries[i])
                    }
                }
            }
        }
        .searchable(text: $searchText, prompt: "Search standups")
        .listStyle(.plain)
    }

    private func entryRow(_ entry: StandupEntry) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(entry.date, style: .date)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                if !entry.blockers.isEmpty {
                    HStack(spacing: 3) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption2)
                        Text("Blocker")
                            .font(.caption2.weight(.medium))
                    }
                    .foregroundStyle(Color.qmWrong)
                }
            }
            if !entry.didYesterday.isEmpty {
                labeledRow("Did", entry.didYesterday)
            }
            labeledRow("Doing", entry.doingToday)
            if !entry.blockers.isEmpty {
                labeledRow("Blocked", entry.blockers)
            }
        }
        .padding(.vertical, 4)
    }

    private func labeledRow(_ label: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.qmAccent)
                .frame(width: 48, alignment: .leading)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.primary)
                .lineLimit(3)
        }
    }

    // MARK: - Recap Tab

    private var recapTab: some View {
        ScrollView {
            VStack(spacing: 16) {
                let recap = appModel.weeklyRecap()

                // Streak summary
                HStack(spacing: 12) {
                    MetricTile(value: "\(appModel.streak.current)", label: "current streak")
                    MetricTile(value: "\(appModel.streak.best)", label: "best streak")
                }
                .padding(.horizontal, 16)

                // This week's accomplishments
                VStack(alignment: .leading, spacing: 10) {
                    Text("This Week — Done")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                    if recap.did.isEmpty {
                        Text("No entries this week yet.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(Array(recap.did.enumerated()), id: \.offset) { _, item in
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(Color.qmCorrect)
                                    .font(.subheadline)
                                Text(item)
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)
                                Spacer()
                            }
                        }
                    }
                }
                .qmCard()
                .padding(.horizontal, 16)

                // This week's blockers
                if !recap.blockers.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("This Week — Blockers")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                        ForEach(Array(recap.blockers.enumerated()), id: \.offset) { _, item in
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(Color.qmWrong)
                                    .font(.subheadline)
                                Text(item)
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)
                                Spacer()
                            }
                        }
                    }
                    .qmCard()
                    .padding(.horizontal, 16)
                }
            }
            .padding(.vertical, 8)
            .padding(.bottom, 32)
        }
    }

    // MARK: - Blockers Tab

    private var blockersTab: some View {
        ScrollView {
            VStack(spacing: 12) {
                let blockerEntries = appModel.entries.filter { !$0.blockers.isEmpty }

                if blockerEntries.isEmpty {
                    ContentUnavailableView(
                        "No Blockers Logged",
                        systemImage: "checkmark.shield",
                        description: Text("Great — no blockers in your history!")
                    )
                } else {
                    Text("\(blockerEntries.count) entries with blockers")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    ForEach(blockerEntries, id: \.id) { entry in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(entry.date, style: .date)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Text(entry.blockers)
                                .font(.subheadline)
                                .foregroundStyle(.primary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .qmCard(cornerRadius: 14)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .padding(.bottom, 32)
        }
    }
}
