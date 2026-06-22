import SwiftUI

/// The primary standup entry screen — three questions, did/doing/blocked.
struct GridView: View {
    @EnvironmentObject var appModel: AppModel
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    @State private var didYesterday: String = ""
    @State private var doingToday: String = ""
    @State private var blockers: String = ""
    @State private var saved = false

    var body: some View {
        NavigationStack {
            ZStack {
                QMBackground()
                ScrollView {
                    VStack(spacing: 20) {
                        dateHeader
                        questionCard(
                            icon: "checkmark.circle",
                            color: Color.qmCorrect,
                            question: "What did you accomplish?",
                            placeholder: "Yesterday I finished…",
                            text: $didYesterday
                        )
                        questionCard(
                            icon: "arrow.right.circle",
                            color: Color.qmAccent,
                            question: "What are you doing today?",
                            placeholder: "Today I'm working on…",
                            text: $doingToday
                        )
                        questionCard(
                            icon: "exclamationmark.triangle",
                            color: Color.qmWrong,
                            question: "Any blockers?",
                            placeholder: "Nothing blocking / I'm stuck on…",
                            text: $blockers
                        )
                        saveButton
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 32)
                }
            }
            .navigationTitle("Check-In")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Color.qmAccent)
                }
            }
            .onAppear(perform: loadExistingEntry)
            .onChange(of: saved) { _, newVal in
                if newVal { dismiss() }
            }
        }
    }

    // MARK: - Date Header

    private var dateHeader: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(Date(), format: .dateTime.weekday(.wide).month(.wide).day())
                    .font(.headline)
                Text("Daily standup")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if appModel.streak.current > 0 {
                HStack(spacing: 4) {
                    Image(systemName: "flame.fill")
                        .foregroundStyle(Color.qmAccent)
                    Text("\(appModel.streak.current)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.qmAccent)
                }
                .qmPill()
            }
        }
    }

    // MARK: - Question Card

    private func questionCard(
        icon: String,
        color: Color,
        question: String,
        placeholder: String,
        text: Binding<String>
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(color)
                Text(question)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
            }
            TextField(placeholder, text: text, axis: .vertical)
                .font(.body)
                .lineLimit(3...6)
                .padding(12)
                .background(Color.qmField, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .qmCard()
    }

    // MARK: - Save Button

    private var saveButton: some View {
        Button {
            guard !doingToday.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            Haptics.success()
            appModel.saveEntry(
                didYesterday: didYesterday.trimmingCharacters(in: .whitespacesAndNewlines),
                doingToday: doingToday.trimmingCharacters(in: .whitespacesAndNewlines),
                blockers: blockers.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            saved = true
        } label: {
            Text(appModel.todayEntry == nil ? "Submit Check-In" : "Update Check-In")
                .frame(maxWidth: .infinity)
        }
        .prominentButton()
        .disabled(doingToday.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        .opacity(doingToday.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.5 : 1)
    }

    // MARK: - Load Existing

    private func loadExistingEntry() {
        if let entry = appModel.todayEntry {
            didYesterday = entry.didYesterday
            doingToday = entry.doingToday
            blockers = entry.blockers
        }
    }
}
