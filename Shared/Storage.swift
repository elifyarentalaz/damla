import Foundation

enum Storage {
    static let group = "group.com.example.damla"
    private static let key = "waterData"
    private static var defaults: UserDefaults { UserDefaults(suiteName: group) ?? .standard }

    static func load() -> WaterData {
        guard let raw = defaults.data(forKey: key),
              let data = try? JSONDecoder().decode(WaterData.self, from: raw) else { return WaterData() }
        return data
    }

    static func save(_ data: WaterData) {
        if let raw = try? JSONEncoder().encode(data) { defaults.set(raw, forKey: key) }
    }
}

extension Int {
    /// 750 -> "750 ml", 1250 -> "1,25 L"
    var waterText: String {
        self < 1000 ? "\(self) ml"
            : (Double(self) / 1000).formatted(.number.precision(.fractionLength(0...2))) + " L"
    }
}
