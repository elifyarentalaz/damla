import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        TabView {
            Tab("Today", systemImage: "drop") { HomeView() }
            Tab("Badges", systemImage: "medal") { BadgesView() }
            Tab("Settings", systemImage: "gearshape") { SettingsView() }
        }
        .overlay(alignment: .top) { badgeToast }
        .sensoryFeedback(.impact(weight: .light), trigger: model.data.entries.count)
    }

    @ViewBuilder private var badgeToast: some View {
        if let badge = model.newBadge {
            HStack(spacing: 12) {
                Image(systemName: badge.icon).font(.title3).foregroundStyle(Palette.mid)
                VStack(alignment: .leading, spacing: 1) {
                    Text("New badge").font(.caption).foregroundStyle(.secondary)
                    Text(badge.title).font(.subheadline.weight(.semibold))
                }
            }
            .padding(.horizontal, 18).padding(.vertical, 10)
            .background(.regularMaterial, in: Capsule())
            .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
            .transition(.move(edge: .top).combined(with: .opacity))
            .task(id: badge) {
                try? await Task.sleep(for: .seconds(3))
                if !Task.isCancelled { withAnimation { model.newBadge = nil } }
            }
        }
    }
}

/// Ekran, gün içinde içilen suyla dolar.
struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var showLog = false
    @State private var showExercise = false

    var body: some View {
        ZStack {
            water
            controls
        }
        .sheet(isPresented: $showLog) { LogView() }
        .sheet(isPresented: $showExercise) { ExerciseView().presentationDetents([.height(300)]) }
    }

    /// Rakamlar iki kez çizilir: havada lacivert, suyun içinde kalan kısım beyaz.
    private var water: some View {
        TimelineView(.animation(paused: reduceMotion || scenePhase != .active)) { context in
            let phase = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate
                .truncatingRemainder(dividingBy: 20 * .pi)
            let level = 0.06 + model.progress * 0.84
            let front = WaveShape(level: level, phase: phase, amplitude: 9)
            ZStack {
                Color("Sky")
                WaveShape(level: level + 0.01, phase: 2 - phase, amplitude: 12).fill(Palette.light.opacity(0.5))
                front.fill(Palette.water)
                numbers(Color("Ink"))
                numbers(.white).mask(front).accessibilityHidden(true)
            }
            .animation(reduceMotion ? nil : .smooth(duration: 1), value: model.progress)
        }
        .ignoresSafeArea()
    }

    private func numbers(_ color: Color) -> some View {
        VStack(spacing: 6) {
            Text(model.progress, format: .percent.precision(.fractionLength(0)))
                .font(.system(size: 80, weight: .semibold))
            Text("\(model.total.waterText) of \(model.goal.waterText)")
                .font(.title3.weight(.medium))
            Text(model.total >= model.goal
                 ? String(localized: "Daily goal reached")
                 : String(localized: "\((model.goal - model.total).waterText) to go"))
                .font(.subheadline)
        }
        .monospacedDigit()
        .foregroundStyle(color)
        .accessibilityElement(children: .combine)
        .padding(.bottom, 60)
        // Maske tüm ekranla aynı boyutta olmalı, yoksa dalga yazıyla hizalanmaz.
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var controls: some View {
        VStack(spacing: 14) {
            HStack {
                Spacer()
                Button { showLog = true } label: {
                    Image(systemName: "list.bullet")
                        .font(.body.weight(.semibold))
                        .frame(width: 46, height: 46)
                        .background(.regularMaterial, in: Circle())
                }
                .accessibilityLabel("Today's log")
            }
            Spacer()
            Button { showExercise = true } label: {
                let minutes = model.data.exerciseMinutes(on: model.now)
                Label(minutes > 0 ? String(localized: "\(minutes) min exercise") : String(localized: "Add exercise"),
                      systemImage: "figure.run")
                    .font(.subheadline.weight(.medium))
                    .padding(.horizontal, 16).frame(minHeight: 44)
                    .background(.regularMaterial, in: Capsule())
            }
            cups
        }
        .buttonStyle(PressStyle())
        .foregroundStyle(.primary)
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 16)
    }

    /// Üç bardağa kadar genişliği paylaşır, fazlası yana kayar.
    private var cups: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 10) {
                ForEach(model.data.cups) { cup in
                    Button { model.drink(cup) } label: {
                        VStack(spacing: 4) {
                            Image(systemName: cup.icon).font(.title3).foregroundStyle(Palette.mid).frame(height: 28)
                            Text(cup.name).font(.subheadline.weight(.semibold))
                            Text(cup.ml.waterText).font(.caption).foregroundStyle(Color.primary.opacity(0.75))
                        }
                        .lineLimit(1)
                        .padding(.horizontal, 8)
                        .frame(maxWidth: .infinity, minHeight: 98)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    }
                    .containerRelativeFrame(.horizontal, count: min(3, model.data.cups.count), spacing: 10)
                    .accessibilityLabel("Add \(cup.name), \(cup.ml.waterText)")
                }
            }
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        .scrollClipDisabled()
    }
}

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.6 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}
