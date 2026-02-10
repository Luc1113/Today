import Foundation
import SwiftUI
import Combine

// MARK: - Models

/// Represents wellness tracking data for a single day
struct DayTracking: Codable, Equatable {
    var waterGlasses: Int = 0
    var sleepHours: Double = 0.0
    var exerciseMinutes: Int = 0
    var mealsCount: Int = 0
    var notes: String = ""
    
    static func == (lhs: DayTracking, rhs: DayTracking) -> Bool {
        return lhs.waterGlasses == rhs.waterGlasses &&
               lhs.sleepHours == rhs.sleepHours &&
               lhs.exerciseMinutes == rhs.exerciseMinutes &&
               lhs.mealsCount == rhs.mealsCount
    }
}

/// User's wellness goals
struct WellnessGoals: Codable {
    var waterGoal: Int = 8
    var sleepGoal: Double = 8.0
    var exerciseGoal: Int = 30
    var mealsGoal: Int = 3
    
    // MARK: - Persistence
    private static let key = "wellnessGoals"
    
    static func load() -> WellnessGoals {
        guard let data = UserDefaults.standard.data(forKey: key),
              let goals = try? JSONDecoder().decode(WellnessGoals.self, from: data) else {
            return WellnessGoals()
        }
        return goals
    }
    
    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: Self.key)
        }
    }
}

/// Complete day entry with rating and wellness data
struct DayEntry: Codable {
    var date: Date
    var rating: Int
    var tracking: DayTracking
    
    init(date: Date, rating: Int = 3, tracking: DayTracking = DayTracking()) {
        self.date = Calendar.current.startOfDay(for: date)
        self.rating = rating
        self.tracking = tracking
    }
}

// MARK: - Data Manager

/// Centralized data management for the app
final class DataManager: ObservableObject {
    static let shared = DataManager()
    
    @Published var entries: [Date: DayEntry] = [:]
    @Published var goals: WellnessGoals = WellnessGoals.load()
    
    private let entriesKey = "dayEntries"
    private let ratingsKey = "dailyRatings" // Legacy key for compatibility
    private let appGroupID = "group.com.yourteam.today"
    
    private init() {
        loadEntries()
    }
    
    // MARK: - Goals Management
    
    func updateGoals(_ newGoals: WellnessGoals) {
        goals = newGoals
        goals.save()
    }
    
    // MARK: - Loading
    
    func loadEntries() {
        // Try to load from new format first
        if let data = UserDefaults.standard.data(forKey: entriesKey),
           let decoded = try? JSONDecoder().decode([String: DayEntry].self, from: data) {
            let iso = ISO8601DateFormatter()
            entries = decoded.reduce(into: [:]) { result, kv in
                if let date = iso.date(from: kv.key) {
                    let normalizedDate = Calendar.current.startOfDay(for: date)
                    result[normalizedDate] = kv.value
                }
            }
        } else {
            // Migrate from old ratings-only format
            migrateFromLegacyFormat()
        }
    }
    
    private func migrateFromLegacyFormat() {
        // Load old ratings data
        if let data = UserDefaults.standard.data(forKey: ratingsKey),
           let dict = try? JSONDecoder().decode([String: Int].self, from: data) {
            let iso = ISO8601DateFormatter()
            entries = dict.reduce(into: [:]) { result, kv in
                if let date = iso.date(from: kv.key) {
                    let normalizedDate = Calendar.current.startOfDay(for: date)
                    result[normalizedDate] = DayEntry(
                        date: normalizedDate,
                        rating: kv.value,
                        tracking: DayTracking()
                    )
                }
            }
            // Save in new format
            saveEntries()
        }
    }
    
    // MARK: - Saving
    
    func saveEntries() {
        let iso = ISO8601DateFormatter()
        let dict = entries.reduce(into: [String: DayEntry]()) {
            $0[iso.string(from: $1.key)] = $1.value
        }
        
        if let data = try? JSONEncoder().encode(dict) {
            // Save to main UserDefaults
            UserDefaults.standard.set(data, forKey: entriesKey)
            
            // Also save to App Group for widget support
            if let appGroupDefaults = UserDefaults(suiteName: appGroupID) {
                appGroupDefaults.set(data, forKey: entriesKey)
            }
            
            // Maintain legacy ratings format for backward compatibility
            saveLegacyRatings()
        }
    }
    
    private func saveLegacyRatings() {
        let iso = ISO8601DateFormatter()
        let ratingsDict = entries.reduce(into: [String: Int]()) {
            $0[iso.string(from: $1.key)] = $1.value.rating
        }
        
        if let data = try? JSONEncoder().encode(ratingsDict) {
            UserDefaults.standard.set(data, forKey: ratingsKey)
            UserDefaults(suiteName: appGroupID)?.set(data, forKey: ratingsKey)
        }
    }
    
    // MARK: - Entry Management
    
    func getEntry(for date: Date) -> DayEntry? {
        let normalizedDate = Calendar.current.startOfDay(for: date)
        return entries[normalizedDate]
    }
    
    func getRating(for date: Date) -> Int? {
        return getEntry(for: date)?.rating
    }
    
    func getTracking(for date: Date) -> DayTracking {
        return getEntry(for: date)?.tracking ?? DayTracking()
    }
    
    func setRating(_ rating: Int, for date: Date) {
        let normalizedDate = Calendar.current.startOfDay(for: date)

        if var entry = entries[normalizedDate] {
            entry.rating = rating
            entries[normalizedDate] = entry
        } else {
            entries[normalizedDate] = DayEntry(date: normalizedDate, rating: rating)
        }

        saveEntries()

        // Notify that entry was updated for social sync
        NotificationCenter.default.post(name: .dayEntryUpdated, object: nil)
    }
    
    func setTracking(_ tracking: DayTracking, for date: Date) {
        let normalizedDate = Calendar.current.startOfDay(for: date)

        if var entry = entries[normalizedDate] {
            entry.tracking = tracking
            entries[normalizedDate] = entry
        } else {
            entries[normalizedDate] = DayEntry(date: normalizedDate, rating: 3, tracking: tracking)
        }

        saveEntries()

        // Notify that entry was updated for social sync
        NotificationCenter.default.post(name: .dayEntryUpdated, object: nil)
    }
    
    func updateEntry(_ entry: DayEntry) {
        let normalizedDate = Calendar.current.startOfDay(for: entry.date)
        entries[normalizedDate] = entry
        saveEntries()
    }
    
    // MARK: - Bulk Operations
    
    func getRatings(for dates: [Date]) -> [Date: Int] {
        dates.reduce(into: [:]) { result, date in
            let normalizedDate = Calendar.current.startOfDay(for: date)
            result[normalizedDate] = entries[normalizedDate]?.rating
        }
    }
    
    func getAllRatings() -> [Date: Int] {
        entries.reduce(into: [:]) { result, kv in
            result[kv.key] = kv.value.rating
        }
    }
    
    func getAllEntries() -> [Date: DayEntry] {
        return entries
    }
    
    // MARK: - Reset
    
    func resetAllData() {
        entries.removeAll()
        saveEntries()
        NotificationCenter.default.post(name: .calendarDataImported, object: nil)
    }
    
    // MARK: - Statistics
    
    func getAverageRating(for dates: [Date]) -> Double? {
        let ratings = dates.compactMap { getRating(for: $0) }
        guard !ratings.isEmpty else { return nil }
        return Double(ratings.reduce(0, +)) / Double(ratings.count)
    }
    
    func getLast7DaysRatings() -> [Int] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        return (0..<7).map { offset in
            let date = cal.date(byAdding: .day, value: -offset, to: today)!
            return getRating(for: date) ?? 3
        }.reversed()
    }

    // MARK: - Restore from Backup
    func importFromBackup(_ summaries: [DailySummary]) {
        print("📥 Importing \(summaries.count) entries from backup...")

        var importCount = 0
        var skipCount = 0

        for summary in summaries {
            let normalizedDate = Calendar.current.startOfDay(for: summary.date)

            // Only import if we don't already have an entry for this date
            // (to preserve any detailed tracking data if it exists)
            if entries[normalizedDate] == nil {
                // Restore wellness tracking from backup
                var tracking = DayTracking()
                tracking.waterGlasses = summary.waterGlasses ?? 0
                tracking.sleepHours = summary.sleepHours ?? 0.0
                tracking.exerciseMinutes = summary.exerciseMinutes ?? 0
                tracking.mealsCount = summary.mealsCount ?? 0
                tracking.notes = summary.notes ?? ""

                let entry = DayEntry(
                    date: normalizedDate,
                    rating: summary.rating,
                    tracking: tracking
                )
                entries[normalizedDate] = entry
                importCount += 1
            } else {
                skipCount += 1
            }
        }

        saveEntries()
        print("✅ Imported \(importCount) entries, skipped \(skipCount) existing entries")

        // Notify observers that data changed
        NotificationCenter.default.post(name: .calendarDataImported, object: nil)
    }
}
