import SwiftUI
import SwiftData

struct HomeView: View {
    var forceScreen: String? = nil

    @EnvironmentObject var appModel: AppModel
    @EnvironmentObject var store: Store

    @State private var showSettings = false
    @State private var showInsights = false
    @State private var showPaywall = false
    @State private var showStandup = false

    var body: some View {
        NavigationStack {
            ZStack {
                QMBackground()
                ScrollView {
                    VStack(spacing: 20) {
                        // Streak header
                        streakHeader

                        // Today's status card
                        todayCard

                        // Pro tile
                        proTile

                        // Recent entry preview (last 3)
                        if !appModel.entries.isEmpty {
                            recentSection
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 32)
                }
            }
            .navigationTitle("Standup")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                            .foregroundStyle(Color.qmAccent)
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
                    .environmentObject(store)
                    .environmentObject(appModel)
            }
            .sheet(isPresented: $showInsights) {
                InsightsView()
                    .environmentObject(appModel)
                    .environmentObject(store)
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView()
                    .environmentObject(store)
            }
            .sheet(isPresented: $showStandup) {
                GridView()
                    .environmentObject(appModel)
                    .environmentObject(store)
            }
            .onAppear {
                if forceScreen == "insights" { showInsights = true }
                if forceScreen == "paywall" { showPaywall = true }
                if forceScreen == "standup" { showStandup = true }
            }
        }
    }

    // MARK: - Streak Header

    private var streakHeader: some View {
        HStack(spacing: 12) {
            MetricTile(value: "\(appModel.streak.current)", label: "day streak")
            MetricTile(value: "\(appModel.streak.best)", label: "best streak")
            MetricTile(value: "\(appModel.entries.count)", label: "total check-ins")
        }
    }

    // MARK: - Today Card

    private var todayCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(appModel.todayEntry == nil ? "Today's Standup" : "Today — Done")
                        .font(.headline)
                    Text(Date(), style: .date)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if appModel.todayEntry != nil {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color.qmCorrect)
                        .font(.title2)
                }
            }

            if let entry = appModel.todayEntry {
                // Show today's entry condensed
                VStack(alignment: .leading, spacing: 8) {
                    entryRow(label: "Did", text: entry.didYesterday)
                    entryRow(label: "Doing", text: entry.doingToday)
                    if !entry.blockers.isEmpty {
                        entryRow(label: "Blocked", text: entry.blockers)
                    }
                }
                Button("Edit Today's Standup") {
                    Haptics.tap()
                    showStandup = true
                }
                .softButton()
                .frame(maxWidth: .infinity)
            } else {
                Text("Fill in your did / doing / blocked to keep your streak alive.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Button("Start Today's Check-In") {
                    Haptics.tap()
                    showStandup = true
                }
                .prominentButton()
                .frame(maxWidth: .infinity)
            }
        }
        .qmCard()
    }

    private func entryRow(label: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.qmAccent)
                .frame(width: 52, alignment: .leading)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.primary)
                .lineLimit(2)
        }
    }

    // MARK: - Pro Tile

    private var proTile: some View {
        Button {
            Haptics.tap()
            if store.isPro {
                showInsights = true
            } else {
                showPaywall = true
            }
        } label: {
            HStack(spacing: 14) {
                Image(systemName: store.isPro ? "chart.bar.doc.horizontal" : "lock.fill")
                    .font(.title3)
                    .foregroundStyle(Color.qmAccent)
                    .frame(width: 32)
                VStack(alignment: .leading, spacing: 3) {
                    Text(store.isPro ? "Your History & Insights" : "Standup Pro")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(store.isPro
                         ? "Search history, weekly recaps, blocker trends"
                         : "Full history, weekly recaps, custom reminders")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.qmAccent)
            }
            .qmCard()
        }
        .buttonStyle(.plain)
    }

    // MARK: - Recent Section

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)

            VStack(spacing: 10) {
                let calendar = Calendar.current
                let today = calendar.startOfDay(for: Date())
                let recent = appModel.entries
                    .filter { calendar.startOfDay(for: $0.date) != today }
                    .prefix(3)

                ForEach(Array(recent), id: \.id) { entry in
                    recentEntryRow(entry: entry)
                }
            }
        }
    }

    private func recentEntryRow(entry: StandupEntry) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(entry.date, style: .date)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                if !entry.blockers.isEmpty {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.caption2)
                        .foregroundStyle(Color.qmWrong)
                }
            }
            Text(entry.doingToday)
                .font(.subheadline)
                .foregroundStyle(.primary)
                .lineLimit(2)
        }
        .qmCard(cornerRadius: 14)
    }
}
