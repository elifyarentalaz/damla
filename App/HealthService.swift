import Foundation
import HealthKit

actor HealthService {
    static let shared = HealthService()
    private let store = HKHealthStore()
    private let water = HKQuantityType(.dietaryWater)
    private let exercise = HKQuantityType(.appleExerciseTime)

    nonisolated static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    func requestAccess() async -> Bool {
        guard Self.isAvailable else { return false }
        do {
            try await store.requestAuthorization(toShare: [water], read: [exercise])
            return true
        } catch { return false }
    }

    func save(_ entry: DrinkEntry) async {
        let sample = HKQuantitySample(
            type: water,
            quantity: HKQuantity(unit: .literUnit(with: .milli), doubleValue: Double(entry.ml)),
            start: entry.date, end: entry.date,
            metadata: [HKMetadataKeyExternalUUID: entry.id.uuidString])
        try? await store.save(sample)
    }

    func delete(_ entry: DrinkEntry) async {
        let predicate = HKQuery.predicateForObjects(withMetadataKey: HKMetadataKeyExternalUUID,
                                                    allowedValues: [entry.id.uuidString])
        _ = try? await store.deleteObjects(of: water, predicate: predicate)
    }

    func exerciseMinutes(since start: Date) async -> Int {
        let query = HKStatisticsQueryDescriptor(
            predicate: .quantitySample(type: exercise, predicate: HKQuery.predicateForSamples(withStart: start, end: nil)),
            options: .cumulativeSum)
        let sum = try? await query.result(for: store)?.sumQuantity()
        return Int(sum?.doubleValue(for: .minute()) ?? 0)
    }
}
