import SwiftUI

struct ProfileFields: View {
    @Binding var profile: Profile

    var body: some View {
        Section {
            Stepper(value: $profile.weightKg, in: 30...250, step: 1) {
                LabeledContent("Weight", value: "\(Int(profile.weightKg)) kg")
            }
            LabeledContent("Daily goal", value: Goal.daily(weightKg: profile.weightKg, exerciseMinutes: 0).waterText)
        } footer: {
            Text("The goal is a general estimate for adults, not medical advice. If you have a heart or kidney condition or are pregnant, ask your doctor.")
        }
        Section {
            DatePicker("Wake up", selection: time($profile.wakeMinutes), displayedComponents: .hourAndMinute)
            DatePicker("Go to sleep", selection: time($profile.sleepMinutes), displayedComponents: .hourAndMinute)
        } footer: {
            Text("No reminders are sent while you sleep.")
        }
    }

    private func time(_ minutes: Binding<Int>) -> Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: minutes.wrappedValue / 60, minute: minutes.wrappedValue % 60,
                                  second: 0, of: .now) ?? .now
        } set: {
            let c = Calendar.current.dateComponents([.hour, .minute], from: $0)
            minutes.wrappedValue = (c.hour ?? 0) * 60 + (c.minute ?? 0)
        }
    }
}

struct OnboardingView: View {
    @Environment(AppModel.self) private var model
    @State private var profile = Profile()
    @State private var saving = false

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Image(systemName: "drop.fill").font(.largeTitle).foregroundStyle(Palette.mid)
                    Text("Welcome to Damla").font(.largeTitle.bold())
                    Text("Tell us a little about you so we can set your goal and reminders.")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            ProfileFields(profile: $profile)
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                saving = true
                Task { await model.finishOnboarding(profile) }
            } label: { Text("Start").frame(maxWidth: .infinity) }
                .buttonStyle(.borderedProminent).controlSize(.large)
                .disabled(saving)
                .padding(20)
        }
    }
}

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @State private var editing: Cup?

    private var profile: Binding<Profile> {
        Binding { model.data.profile } set: { model.updateProfile($0) }
    }

    var body: some View {
        NavigationStack {
            Form {
                ProfileFields(profile: profile)
                Section {
                    Toggle("Smart reminders", isOn: profile.remindersOn)
                    if let next = model.nextReminder {
                        LabeledContent("Next reminder") {
                            Text(next.date, format: .dateTime.weekday(.wide).hour().minute())
                        }
                    }
                    if model.notificationsDenied {
                        Button("Allow notifications in Settings") {
                            openURL(URL(string: UIApplication.openNotificationSettingsURLString)!)
                        }
                    }
                } footer: {
                    Text("More often when you fall behind, less often when you are ahead.")
                }
                if HealthService.isAvailable {
                    Section {
                        Toggle("Apple Health", isOn: Binding {
                            model.data.profile.healthOn
                        } set: { on in
                            if on { Task { await model.connectHealth() } } else { profile.wrappedValue.healthOn = false }
                        })
                    } footer: {
                        Text("Saves your water to Health and raises your goal with your exercise minutes.")
                    }
                }
                Section("My cups") {
                    ForEach(model.data.cups) { cup in
                        Button { editing = cup } label: {
                            HStack {
                                Label(cup.name, systemImage: cup.icon)
                                Spacer()
                                Text(cup.ml.waterText).foregroundStyle(.secondary)
                            }
                        }
                        .foregroundStyle(.primary)
                        .deleteDisabled(model.data.cups.count == 1)
                    }
                    .onDelete { model.deleteCups(at: $0) }
                    Button("Add cup", systemImage: "plus") {
                        editing = Cup(name: "", ml: 250, icon: "drop.fill")
                    }
                }
            }
            .navigationTitle("Settings")
            .sheet(item: $editing) { CupEditor(cup: $0) }
        }
    }
}

struct CupEditor: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State var cup: Cup

    private var name: String { cup.name.trimmingCharacters(in: .whitespaces) }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $cup.name)
                Stepper(value: $cup.ml, in: 50...2000, step: 10) {
                    LabeledContent("Amount", value: cup.ml.waterText)
                }
                Picker("Icon", selection: $cup.icon) {
                    ForEach(Cup.icons, id: \.self) { Image(systemName: $0).tag($0) }
                }
                .pickerStyle(.segmented)
            }
            .navigationTitle("Cup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        cup.name = name
                        model.saveCup(cup)
                        dismiss()
                    }
                    .disabled(name.isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
