import Foundation
import HealthKit

@Observable
final class HealthKitService {

    private let store = HKHealthStore()
    private(set) var isAuthorized = false

    var isAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    func requestAuthorization() async throws {
        guard isAvailable else { return }

        let sleepType = HKCategoryType(.sleepAnalysis)
        try await store.requestAuthorization(toShare: [], read: [sleepType])
        isAuthorized = true
    }

    func fetchSleepSamples(from startDate: Date, to endDate: Date) async throws -> [HKCategorySample] {
        let sleepType = HKCategoryType(.sleepAnalysis)
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: .strictStartDate)
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)

        return try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: sleepType,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: [sortDescriptor]
            ) { _, results, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                let samples = (results as? [HKCategorySample]) ?? []
                continuation.resume(returning: samples)
            }
            store.execute(query)
        }
    }

    /// Groups raw HealthKit sleep samples into consolidated sleep sessions per night.
    func consolidateSleepSessions(from samples: [HKCategorySample]) -> [(start: Date, end: Date, asleepDuration: TimeInterval, awakenings: Int)] {
        let asleepValues: Set<Int> = [
            HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue,
            HKCategoryValueSleepAnalysis.asleepCore.rawValue,
            HKCategoryValueSleepAnalysis.asleepDeep.rawValue,
            HKCategoryValueSleepAnalysis.asleepREM.rawValue
        ]

        let calendar = Calendar.current
        var nightBuckets: [Date: [HKCategorySample]] = [:]

        for sample in samples {
            let nightKey = calendar.startOfDay(for: sample.startDate.addingTimeInterval(-6 * 3600))
            nightBuckets[nightKey, default: []].append(sample)
        }

        return nightBuckets.compactMap { _, nightSamples in
            let sorted = nightSamples.sorted { $0.startDate < $1.startDate }
            guard let first = sorted.first, let last = sorted.last else { return nil }

            let asleepSamples = sorted.filter { asleepValues.contains($0.value) }
            let totalAsleep = asleepSamples.reduce(0.0) { $0 + $1.endDate.timeIntervalSince($1.startDate) }

            let awakeSamples = sorted.filter { $0.value == HKCategoryValueSleepAnalysis.awake.rawValue }
            let awakenings = awakeSamples.count

            return (start: first.startDate, end: last.endDate, asleepDuration: totalAsleep, awakenings: awakenings)
        }.sorted { $0.start > $1.start }
    }
}
