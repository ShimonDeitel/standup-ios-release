import SwiftUI

struct PaywallView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    private let benefits: [(icon: String, title: String, detail: String)] = [
        ("clock.arrow.circlepath", "Full Standup History", "Search and browse every past check-in with blocker and momentum insights"),
        ("chart.bar.doc.horizontal", "Weekly Recap", "Auto-summary of the week's progress and recurring blockers"),
        ("bell.badge", "Custom Reminder", "Set your preferred prompt time and get a daily check-in notification")
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                QMBackground()
                ScrollView {
                    VStack(spacing: 24) {
                        // Header
                        VStack(spacing: 8) {
                            Image(systemName: "bubble.left.and.bubble.right")
                                .font(.system(size: 52, weight: .light))
                                .foregroundStyle(Color.qmAccent)
                            Text("Standup Pro")
                                .font(.title.weight(.bold))
                            Text("\(store.displayPrice) / month. Auto-renews until you cancel.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.top, 12)

                        // Benefits
                        VStack(spacing: 0) {
                            ForEach(Array(benefits.enumerated()), id: \.offset) { i, benefit in
                                HStack(alignment: .top, spacing: 14) {
                                    Image(systemName: benefit.icon)
                                        .font(.title3)
                                        .foregroundStyle(Color.qmAccent)
                                        .frame(width: 28)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(benefit.title)
                                            .font(.subheadline.weight(.semibold))
                                        Text(benefit.detail)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                }
                                .padding(.vertical, 14)
                                if i < benefits.count - 1 {
                                    Divider()
                                }
                            }
                        }
                        .qmCard()

                        // Unlock button
                        Button {
                            Task {
                                Haptics.tap()
                                await store.purchase()
                            }
                        } label: {
                            Group {
                                if store.purchaseInFlight {
                                    ProgressView()
                                        .tint(.white)
                                } else {
                                    Text("Unlock Standup Pro — \(store.displayPrice)/mo")
                                }
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .prominentButton()
                        .disabled(store.purchaseInFlight)

                        // Restore
                        Button("Restore Purchases") {
                            Task { await store.restore() }
                        }
                        .softButton()

                        // Disclosure
                        Text("Subscription is \(store.displayPrice)/month. Automatically renews unless cancelled at least 24 hours before the end of the current period. Manage or cancel in your Apple ID settings.")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 8)

                        // Links
                        HStack(spacing: 20) {
                            Link("Terms of Use", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                            Link("Privacy Policy", destination: URL(string: "https://shimondeitel.github.io/standup-site/privacy.html")!)
                        }
                        .font(.caption)
                        .foregroundStyle(Color.qmAccent)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 40)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(Color.qmAccent)
                }
            }
            .onChange(of: store.isPro) { _, isPro in
                if isPro {
                    Haptics.success()
                    dismiss()
                }
            }
        }
    }
}
