import SwiftUI
import WidgetKit

struct WaterEntry: TimelineEntry {
    var date: Date
    var total: Int
    var goal: Int
    var progress: Double { goal > 0 ? min(1, Double(total) / Double(goal)) : 0 }
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> WaterEntry { WaterEntry(date: .now, total: 1200, goal: 2000) }

    func getSnapshot(in context: Context, completion: @escaping (WaterEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : entry(Storage.load(), .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WaterEntry>) -> Void) {
        let data = Storage.load(), now = Date()
        // İkinci kayıt, gün dönünce widget'ı uygulama açılmadan sıfırlar.
        let reset = data.profile.clock.nextReset(after: now)
        completion(Timeline(entries: [entry(data, now), entry(data, reset)], policy: .atEnd))
    }

    private func entry(_ data: WaterData, _ date: Date) -> WaterEntry {
        WaterEntry(date: date, total: data.total(on: date), goal: data.goal(on: date))
    }
}

struct WidgetView: View {
    @Environment(\.widgetFamily) private var family
    var entry: WaterEntry

    var body: some View {
        switch family {
        case .accessoryCircular:
            Gauge(value: entry.progress) { Image(systemName: "drop.fill") } currentValueLabel: {
                Text(entry.progress, format: .percent.precision(.fractionLength(0)))
            }
            .gaugeStyle(.accessoryCircularCapacity)
            .containerBackground(.clear, for: .widget)
        default:
            let wave = WaveShape(level: 0.05 + entry.progress * 0.87, phase: 0.8, amplitude: 5)
            ZStack {
                text(Color("Ink"))
                text(.white).mask(wave).accessibilityHidden(true)
            }
            .containerBackground(for: .widget) {
                ZStack { Color("Sky"); wave.fill(Palette.water) }
            }
        }
    }

    private func text(_ color: Color) -> some View {
        VStack(spacing: 2) {
            Text(entry.progress, format: .percent.precision(.fractionLength(0)))
                .font(.system(size: 40, weight: .bold, design: .rounded))
            Text("\(entry.total.waterText) of \(entry.goal.waterText)").font(.footnote.weight(.semibold))
        }
        .foregroundStyle(color)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

@main
struct DamlaWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "DamlaWidget", provider: Provider()) { WidgetView(entry: $0) }
            .configurationDisplayName("Water today")
            .description("See how close you are to your goal.")
            .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular])
            .contentMarginsDisabled()
    }
}
