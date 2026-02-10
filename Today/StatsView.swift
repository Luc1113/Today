import SwiftUI
import Charts

struct StatsView: View {
    @StateObject private var dataManager = DataManager.shared

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                HStack {
                    Text("Insights")
                        .font(.custom("BebasNeue-Regular", size: 42))
                        .foregroundColor(.white)
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.top)

                // Overview Stats
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                    StatCard(
                        title: "This Week",
                        value: String(format: "%.1f", weeklyAverage()),
                        subtitle: "avg rating",
                        color: .blue,
                        trend: weekTrend()
                    )

                    StatCard(
                        title: "This Month",
                        value: String(format: "%.1f", monthlyAverage()),
                        subtitle: "avg rating",
                        color: .purple,
                        trend: monthTrend()
                    )

                    StatCard(
                        title: "Best Streak",
                        value: "\(bestStreak())",
                        subtitle: "days",
                        color: .green,
                        trend: nil
                    )

                    StatCard(
                        title: "Total Days",
                        value: "\(totalDaysTracked())",
                        subtitle: "tracked",
                        color: .orange,
                        trend: nil
                    )
                }
                .padding(.horizontal)

                // Day of Week Insights
                VStack(alignment: .leading, spacing: 12) {
                    Text("Weekly Patterns")
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding(.horizontal)

                    VStack(spacing: 10) {
                        ForEach(dayOfWeekStats(), id: \.day) { stat in
                            DayOfWeekRow(stat: stat)
                        }
                    }
                    .padding()
                    .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .shadow(color: Color.black.opacity(0.15), radius: 15, x: 0, y: 8)
                    .padding(.horizontal)
                }

                // Wellness Insights
                VStack(alignment: .leading, spacing: 12) {
                    Text("Wellness Trends")
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding(.horizontal)

                    VStack(spacing: 16) {
                        WellnessTrendRow(
                            icon: "drop.fill",
                            label: "Water",
                            average: averageWater(),
                            goal: Double(dataManager.goals.waterGoal),
                            color: .blue
                        )

                        WellnessTrendRow(
                            icon: "bed.double.fill",
                            label: "Sleep",
                            average: averageSleep(),
                            goal: dataManager.goals.sleepGoal,
                            color: .purple
                        )

                        WellnessTrendRow(
                            icon: "figure.run",
                            label: "Exercise",
                            average: averageExercise(),
                            goal: Double(dataManager.goals.exerciseGoal),
                            color: .green
                        )

                        WellnessTrendRow(
                            icon: "fork.knife",
                            label: "Meals",
                            average: averageMeals(),
                            goal: Double(dataManager.goals.mealsGoal),
                            color: .orange
                        )
                    }
                    .padding()
                    .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .shadow(color: Color.black.opacity(0.15), radius: 15, x: 0, y: 8)
                    .padding(.horizontal)
                }

                // Rating Distribution
                VStack(alignment: .leading, spacing: 12) {
                    Text("Rating Distribution")
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding(.horizontal)

                    VStack(spacing: 8) {
                        ForEach(ratingDistribution(), id: \.rating) { dist in
                            RatingDistributionRow(distribution: dist)
                        }
                    }
                    .padding()
                    .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .shadow(color: Color.black.opacity(0.15), radius: 15, x: 0, y: 8)
                    .padding(.horizontal)
                }

                .padding(.bottom, 100)
            }
        }
        .onAppear {
            dataManager.loadEntries()
        }
    }

    // MARK: - Calculation Methods

    private func weeklyAverage() -> Double {
        let ratings = dataManager.getLast7DaysRatings()
        guard !ratings.isEmpty else { return 0 }
        return Double(ratings.reduce(0, +)) / Double(ratings.count)
    }

    private func monthlyAverage() -> Double {
        let cal = Calendar.current
        let now = Date()
        let entries = dataManager.getAllEntries()
        let monthEntries = entries.filter { entry in
            cal.isDate(entry.key, equalTo: now, toGranularity: .month)
        }
        guard !monthEntries.isEmpty else { return 0 }
        let sum = monthEntries.values.reduce(0) { $0 + $1.rating }
        return Double(sum) / Double(monthEntries.count)
    }

    private func weekTrend() -> String? {
        let ratings = dataManager.getLast7DaysRatings()
        guard ratings.count >= 4 else { return nil }
        let firstHalf = Array(ratings.prefix(3))
        let secondHalf = Array(ratings.suffix(3))
        let firstAvg = Double(firstHalf.reduce(0, +)) / Double(firstHalf.count)
        let secondAvg = Double(secondHalf.reduce(0, +)) / Double(secondHalf.count)
        if secondAvg > firstAvg + 0.3 { return "↑" }
        if secondAvg < firstAvg - 0.3 { return "↓" }
        return "→"
    }

    private func monthTrend() -> String? {
        let cal = Calendar.current
        let now = Date()
        let lastMonth = cal.date(byAdding: .month, value: -1, to: now)!
        let entries = dataManager.getAllEntries()

        let currentMonth = entries.filter { cal.isDate($0.key, equalTo: now, toGranularity: .month) }
        let previousMonth = entries.filter { cal.isDate($0.key, equalTo: lastMonth, toGranularity: .month) }

        guard !currentMonth.isEmpty, !previousMonth.isEmpty else { return nil }

        let currentAvg = Double(currentMonth.values.reduce(0) { $0 + $1.rating }) / Double(currentMonth.count)
        let previousAvg = Double(previousMonth.values.reduce(0) { $0 + $1.rating }) / Double(previousMonth.count)

        if currentAvg > previousAvg + 0.3 { return "↑" }
        if currentAvg < previousAvg - 0.3 { return "↓" }
        return "→"
    }

    private func bestStreak() -> Int {
        let entries = dataManager.getAllEntries().sorted { $0.key < $1.key }
        var currentStreak = 0
        var maxStreak = 0
        var lastDate: Date?

        for entry in entries where entry.value.rating >= 4 {
            if let last = lastDate {
                let daysDiff = Calendar.current.dateComponents([.day], from: last, to: entry.key).day ?? 0
                if daysDiff == 1 {
                    currentStreak += 1
                } else {
                    maxStreak = max(maxStreak, currentStreak)
                    currentStreak = 1
                }
            } else {
                currentStreak = 1
            }
            lastDate = entry.key
        }

        return max(maxStreak, currentStreak)
    }

    private func totalDaysTracked() -> Int {
        return dataManager.getAllEntries().count
    }

    private func dayOfWeekStats() -> [DayOfWeekStat] {
        let entries = dataManager.getAllEntries()
        let cal = Calendar.current
        let weekdays = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]

        var stats: [Int: (total: Int, count: Int)] = [:]

        for entry in entries {
            let weekday = cal.component(.weekday, from: entry.key) - 1
            let current = stats[weekday] ?? (total: 0, count: 0)
            stats[weekday] = (total: current.total + entry.value.rating, count: current.count + 1)
        }

        return weekdays.enumerated().map { index, day in
            let stat = stats[index]
            let avg = stat != nil ? Double(stat!.total) / Double(stat!.count) : 0
            return DayOfWeekStat(day: day, average: avg, count: stat?.count ?? 0)
        }.sorted { $0.average > $1.average }
    }

    private func averageWater() -> Double {
        let entries = dataManager.getAllEntries().values
        guard !entries.isEmpty else { return 0 }
        let total = entries.reduce(0) { $0 + $1.tracking.waterGlasses }
        return Double(total) / Double(entries.count)
    }

    private func averageSleep() -> Double {
        let entries = dataManager.getAllEntries().values
        guard !entries.isEmpty else { return 0 }
        let total = entries.reduce(0.0) { $0 + $1.tracking.sleepHours }
        return total / Double(entries.count)
    }

    private func averageExercise() -> Double {
        let entries = dataManager.getAllEntries().values
        guard !entries.isEmpty else { return 0 }
        let total = entries.reduce(0) { $0 + $1.tracking.exerciseMinutes }
        return Double(total) / Double(entries.count)
    }

    private func averageMeals() -> Double {
        let entries = dataManager.getAllEntries().values
        guard !entries.isEmpty else { return 0 }
        let total = entries.reduce(0) { $0 + $1.tracking.mealsCount }
        return Double(total) / Double(entries.count)
    }

    private func ratingDistribution() -> [RatingDistribution] {
        let entries = dataManager.getAllEntries()
        var counts: [Int: Int] = [:]

        for entry in entries.values {
            counts[entry.rating, default: 0] += 1
        }

        let total = entries.count
        let labels = ["Terrible", "Bad", "Meh", "Alright", "Good", "Great", "Awesome"]

        return (0...6).map { rating in
            let count = counts[rating] ?? 0
            let percentage = total > 0 ? Double(count) / Double(total) : 0
            return RatingDistribution(
                rating: rating,
                label: labels[rating],
                count: count,
                percentage: percentage
            )
        }.filter { $0.count > 0 }
        .sorted { $0.rating > $1.rating }
    }
}

// MARK: - Supporting Types

struct DayOfWeekStat {
    let day: String
    let average: Double
    let count: Int
}

struct RatingDistribution {
    let rating: Int
    let label: String
    let count: Int
    let percentage: Double
}

// MARK: - Supporting Views

struct StatCard: View {
    let title: String
    let value: String
    let subtitle: String
    let color: Color
    let trend: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.7))
                Spacer()
                if let trend = trend {
                    Text(trend)
                        .font(.title3)
                        .foregroundColor(.white)
                }
            }

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(color)
                Text(subtitle)
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.6))
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: Color.black.opacity(0.15), radius: 10, x: 0, y: 5)
    }
}

struct DayOfWeekRow: View {
    let stat: DayOfWeekStat

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(stat.day)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.white)

                Text("\(stat.count) days tracked")
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.6))
            }

            Spacer()

            HStack(spacing: 8) {
                // Progress bar
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.white.opacity(0.1))

                        RoundedRectangle(cornerRadius: 4)
                            .fill(colorForRating(Int(stat.average.rounded())))
                            .frame(width: geometry.size.width * (stat.average / 6.0))
                    }
                }
                .frame(width: 80, height: 8)

                Text(String(format: "%.1f", stat.average))
                    .font(.headline)
                    .foregroundColor(colorForRating(Int(stat.average.rounded())))
                    .frame(width: 35, alignment: .trailing)
            }
        }
        .padding(.vertical, 4)
    }
}

struct WellnessTrendRow: View {
    let icon: String
    let label: String
    let average: Double
    let goal: Double
    let color: Color

    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(color)
                .font(.title3)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.white)

                Text("Avg: \(formattedAverage) / Goal: \(formattedGoal)")
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.6))
            }

            Spacer()

            // Progress circle
            ZStack {
                Circle()
                    .stroke(color.opacity(0.2), lineWidth: 4)
                    .frame(width: 50, height: 50)

                Circle()
                    .trim(from: 0, to: min(average / goal, 1.0))
                    .stroke(color, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .frame(width: 50, height: 50)
                    .rotationEffect(.degrees(-90))

                Text("\(Int((average / goal) * 100))%")
                    .font(.caption2)
                    .fontWeight(.bold)
                    .foregroundColor(color)
            }
        }
        .padding(.vertical, 4)
    }

    private var formattedAverage: String {
        if label == "Sleep" {
            return String(format: "%.1f", average)
        } else {
            return "\(Int(average))"
        }
    }

    private var formattedGoal: String {
        if label == "Sleep" {
            return String(format: "%.1f", goal)
        } else {
            return "\(Int(goal))"
        }
    }
}

struct RatingDistributionRow: View {
    let distribution: RatingDistribution

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(distribution.label)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.white)

                Spacer()

                Text("\(distribution.count) days")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))

                Text("(\(Int(distribution.percentage * 100))%)")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.white.opacity(0.1))

                    RoundedRectangle(cornerRadius: 6)
                        .fill(colorForRating(distribution.rating))
                        .frame(width: geometry.size.width * distribution.percentage)
                }
            }
            .frame(height: 12)
        }
        .padding(.vertical, 4)
    }
}
