import SwiftUI

struct LogView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationStack {
            List {
                ForEach(model.todayEntries) { entry in
                    HStack {
                        Text(entry.date, style: .time)
                        Spacer()
                        Text(entry.ml.waterText).fontWeight(.semibold)
                    }
                }
                .onDelete { offsets in
                    let entries = model.todayEntries
                    offsets.forEach { model.remove(entries[$0]) }
                }
            }
            .overlay {
                if model.todayEntries.isEmpty {
                    ContentUnavailableView("No water yet today", systemImage: "drop",
                                           description: Text("Tap a cup on the main screen to log it."))
                }
            }
            .navigationTitle("Today's log")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { if !model.todayEntries.isEmpty { EditButton() } }
        }
        .presentationDetents([.medium, .large])
    }
}

struct BadgesView: View {
    @Environment(AppModel.self) private var model

    private func isEarned(_ badge: Badge) -> Bool { model.data.badges[badge.rawValue] != nil }

    var body: some View {
        NavigationStack {
            List {
                let earned = Badge.allCases.filter(isEarned)
                let locked = Badge.allCases.filter { !isEarned($0) }
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("\(earned.count) of \(Badge.allCases.count) badges earned").font(.headline)
                        ProgressView(value: Double(earned.count), total: Double(Badge.allCases.count))
                    }
                    .padding(.vertical, 6)
                    weekDrops
                }
                if !earned.isEmpty { Section("Earned") { ForEach(earned) { row($0) } } }
                if !locked.isEmpty { Section("Locked") { ForEach(locked) { row($0) } } }
            }
            .navigationTitle("Badges")
        }
    }

    /// Son 7 gün: hedefe ulaşılan günün damlası dolu, diğerleri boş.
    private var weekDrops: some View {
        HStack(spacing: 0) {
            ForEach(model.lastWeek, id: \.date) { day in
                VStack(spacing: 6) {
                    Image(systemName: day.reached ? "drop.fill" : "drop")
                        .font(.title2)
                        .foregroundStyle(day.reached ? AnyShapeStyle(Palette.mid) : AnyShapeStyle(.tertiary))
                    Text(day.date, format: .dateTime.weekday(.abbreviated))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Streak")
        .accessibilityValue("\(model.streak) days")
    }

    private func row(_ badge: Badge) -> some View {
        let date = model.data.badges[badge.rawValue]
        return HStack(spacing: 14) {
            Image(systemName: badge.icon)
                .foregroundStyle(date == nil ? AnyShapeStyle(.secondary) : AnyShapeStyle(.white))
                .frame(width: 40, height: 40)
                .background(date == nil ? AnyShapeStyle(.quaternary) : AnyShapeStyle(Palette.mid),
                            in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(badge.title).font(.body.weight(.medium))
                Text(badge.detail).font(.footnote).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            if let date {
                Text(date, format: .dateTime.day().month(.abbreviated)).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}

struct ExerciseView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var minutes = 0

    var body: some View {
        VStack(spacing: 18) {
            Text("Today's exercise").font(.title3.bold())
            Stepper(value: $minutes, in: 0...300, step: 10) {
                Text("\(minutes) min").font(.title2.bold()).monospacedDigit()
            }
            let goal = Goal.daily(weightKg: model.data.profile.weightKg, exerciseMinutes: minutes)
            Text("Your goal becomes \(goal.waterText).").foregroundStyle(.secondary)
            Button {
                model.setExercise(minutes)
                dismiss()
            } label: { Text("Save").frame(maxWidth: .infinity) }
                .buttonStyle(.borderedProminent).controlSize(.large)
        }
        .padding(24)
        .onAppear { minutes = model.data.exerciseMinutes(on: model.now) }
    }
}
