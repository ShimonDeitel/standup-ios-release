import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var appModel: AppModel
    @Environment(\.dismiss) private var dismiss

    @AppStorage("quickmath.theme") private var themeRaw = AppTheme.system.rawValue
    @State private var showPaywall = false
    @State private var showDeleteConfirm = false
    @State private var reminderEnabled = false
    @State private var promptHour: Int = 9

    var body: some View {
        NavigationStack {
            ZStack {
                QMBackground()
                List {
                    // Pro status
                    Section("Standup Pro") {
                        if store.isPro {
                            HStack {
                                Image(systemName: "checkmark.seal.fill")
                                    .foregroundStyle(Color.qmAccent)
                                Text("Pro Active")
                                    .font(.subheadline.weight(.semibold))
                                Spacer()
                                Link("Manage", destination: URL(string: "https://apps.apple.com/account/subscriptions")!)
                                    .font(.subheadline)
                                    .foregroundStyle(Color.qmAccent)
                            }
                        } else {
                            Button {
                                showPaywall = true
                            } label: {
                                HStack {
                                    Image(systemName: "lock.open.fill")
                                        .foregroundStyle(Color.qmAccent)
                                    Text("Unlock Standup Pro")
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    Text("\(store.displayPrice)/mo")
                                        .font(.subheadline)
                                        .foregroundStyle(Color.qmAccent)
                                }
                            }
                            Button {
                                Task { await store.restore() }
                            } label: {
                                Text("Restore Purchases")
                                    .foregroundStyle(Color.qmAccent)
                            }
                        }
                    }

                    // Reminder (Pro only)
                    Section("Daily Reminder") {
                        if !store.isPro {
                            Button {
                                showPaywall = true
                            } label: {
                                HStack {
                                    Image(systemName: "lock")
                                        .foregroundStyle(.secondary)
                                    Text("Custom Reminder Time")
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Text("Pro")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(Color.qmAccent, in: Capsule())
                                }
                            }
                        } else {
                            Toggle("Enable Daily Reminder", isOn: $reminderEnabled)
                                .tint(Color.qmAccent)
                                .onChange(of: reminderEnabled) { _, enabled in
                                    if enabled {
                                        Task {
                                            let granted = await Reminders.requestAuthorization()
                                            if granted {
                                                appModel.updateSetting(promptHour: promptHour)
                                            } else {
                                                reminderEnabled = false
                                            }
                                        }
                                    } else {
                                        Reminders.cancel()
                                    }
                                }

                            if reminderEnabled {
                                Stepper("Remind at \(promptHour):00", value: $promptHour, in: 5...22)
                                    .onChange(of: promptHour) { _, h in
                                        appModel.updateSetting(promptHour: h)
                                    }

                                Toggle("Skip Weekends", isOn: Binding(
                                    get: { appModel.setting.weekendsOff },
                                    set: { appModel.updateSetting(weekendsOff: $0) }
                                ))
                                .tint(Color.qmAccent)
                            }
                        }
                    }

                    // Appearance
                    Section("Appearance") {
                        Picker("Theme", selection: $themeRaw) {
                            ForEach(AppTheme.allCases) { theme in
                                Text(theme.label).tag(theme.rawValue)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    // Links
                    Section("About") {
                        Link("Privacy Policy", destination: URL(string: "https://shimondeitel.github.io/standup-site/privacy.html")!)
                            .foregroundStyle(Color.qmAccent)
                        Link("Terms of Use", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                            .foregroundStyle(Color.qmAccent)
                    }

                    // Danger
                    Section {
                        Button(role: .destructive) {
                            showDeleteConfirm = true
                        } label: {
                            Text("Delete All Data")
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(Color.qmAccent)
                }
            }
            .onAppear {
                promptHour = appModel.setting.promptHour
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView()
                    .environmentObject(store)
            }
            .confirmationDialog(
                "Delete all standup data?",
                isPresented: $showDeleteConfirm,
                titleVisibility: .visible
            ) {
                Button("Delete All", role: .destructive) {
                    appModel.deleteAllData()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This cannot be undone.")
            }
        }
    }
}
