import SwiftUI

// Helper struct to make date + entry pair identifiable
struct DateEntryPair: Identifiable {
    let id: String
    let date: Date
    let entry: DayEntry?

    init(date: Date, entry: DayEntry?) {
        self.date = date
        self.entry = entry
        self.id = "\(date.timeIntervalSince1970)-\(UUID().uuidString)"
    }
}

struct CalendarView: View {
    @State private var selectedYear: Int = Calendar.current.component(.year, from: Date())
    @StateObject private var dataManager = DataManager.shared
    @State private var showYearPicker = false
    @State private var selectedDateEntry: DateEntryPair?
    @State private var showDateDetail = false
    
    private let columns = Array(repeating: GridItem(.flexible()), count: 7)
    
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 28) {
                // Header
                HStack(alignment: .center) {
                    Button(action: { showYearPicker = true }) {
                        Text(String(selectedYear))
                            .font(.largeTitle)
                            .bold()
                            .foregroundColor(.white)
                    }
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.top)
                .sheet(isPresented: $showYearPicker) {
                    YearPicker(selectedYear: $selectedYear)
                }
                
                // Months grid
                LazyVStack(spacing: 26) {
                    ForEach(monthsInYear, id: \.self) { month in
                        VStack(alignment: .leading, spacing: 10) {
                            MonthView(
                                month: month,
                                entries: dataManager.getAllEntries(),
                                onTapDate: { date in
                                    selectedDateEntry = DateEntryPair(date: date, entry: dataManager.getEntry(for: date))
                                    showDateDetail = true
                                }
                            )
                        }
                        .padding(.vertical, 14)
                        .padding(.horizontal, 16)
                        .background(.ultraThinMaterial.opacity(0.42).blendMode(.overlay))
                        .clipShape(RoundedRectangle(cornerRadius: 22))
                        .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
                        .padding(.horizontal)
                    }
                }
                .padding(.bottom, 100)
            }
        }
        .sheet(item: $selectedDateEntry) { dateEntry in
            DateDetailSheet(
                date: dateEntry.date,
                entry: dateEntry.entry,
                goals: dataManager.goals,
                onSaveRating: { newRating in
                    dataManager.setRating(newRating, for: dateEntry.date)
                },
                onSaveTracking: { newTracking in
                    dataManager.setTracking(newTracking, for: dateEntry.date)
                }
            )
            .presentationDetents([.large])
        }
        .onAppear {
            dataManager.loadEntries()
        }
        .onChange(of: selectedYear) { _, _ in
            dataManager.loadEntries()
        }
        .onReceive(NotificationCenter.default.publisher(for: .calendarDataImported)) { _ in
            dataManager.loadEntries()
        }
    }
    
    private var monthsInYear: [Date] {
        let cal = Calendar.current
        let start = cal.date(from: DateComponents(year: selectedYear, month: 1))!
        return (0..<12).compactMap { cal.date(byAdding: .month, value: $0, to: start) }
    }
}

struct MonthView: View {
    let month: Date
    let entries: [Date: DayEntry]
    let onTapDate: (Date) -> Void

    private let columns = Array(repeating: GridItem(.flexible()), count: 7)

    private let monthFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "LLLL"
        return f
    }()

    private let weekdaySymbols = ["S", "M", "T", "W", "T", "F", "S"]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(monthFormatter.string(from: month))
                .font(.headline)
                .foregroundColor(.white)

            Text("Avg: \(monthAverage(month))")
                .font(.caption)
                .foregroundColor(.white.opacity(0.6))

            // Weekday headers
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(0..<7, id: \.self) { index in
                    Text(weekdaySymbols[index])
                        .font(.caption2)
                        .fontWeight(.medium)
                        .foregroundColor(.white.opacity(0.5))
                        .frame(width: 26, height: 20)
                }
            }

            // Calendar grid with proper alignment
            LazyVGrid(columns: columns, spacing: 6) {
                // Add empty cells for days before the month starts
                ForEach(0..<firstWeekdayOffset(month), id: \.self) { _ in
                    Color.clear
                        .frame(width: 26, height: 26)
                }

                // Add actual days
                ForEach(daysInMonth(month), id: \.self) { day in
                    CalendarCell(
                        day: day,
                        rating: entries[day]?.rating
                    )
                    .onTapGesture {
                        onTapDate(day)
                    }
                }
            }
        }
    }
    
    private func firstWeekdayOffset(_ month: Date) -> Int {
        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month], from: month)
        guard let firstDay = cal.date(from: comps) else { return 0 }
        let weekday = cal.component(.weekday, from: firstDay)
        // Sunday = 1, so we need to subtract 1 to get 0-indexed offset
        return weekday - 1
    }

    private func daysInMonth(_ month: Date) -> [Date] {
        let cal = Calendar.current
        let range = cal.range(of: .day, in: .month, for: month)!
        let comps = cal.dateComponents([.year, .month], from: month)
        return range.compactMap { d in
            var c = comps
            c.day = d
            return cal.date(from: c)
        }
    }

    private func monthAverage(_ month: Date) -> String {
        let vals = daysInMonth(month).compactMap { entries[$0]?.rating }
        guard !vals.isEmpty else { return "—" }
        let avg = Double(vals.reduce(0, +)) / Double(vals.count)
        return String(format: "%.1f", avg)
    }
}

struct CalendarCell: View {
    let day: Date
    let rating: Int?
    
    private let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "d"
        return f
    }()
    
    var body: some View {
        Text(dayFormatter.string(from: day))
            .font(.caption2.weight(.semibold))
            .frame(width: 26, height: 26)
            .background(cellColor)
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .foregroundColor(.white)
            .animation(.easeInOut(duration: 0.25), value: rating)
    }
    
    private var cellColor: Color {
        guard let r = rating else { return Color.white.opacity(0.08) }
        return colorForRating(r)
    }
}

struct YearPicker: View {
    @Binding var selectedYear: Int
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            Picker("Year", selection: $selectedYear) {
                ForEach(2020...2035, id: \.self) { year in
                    Text(String(year)).tag(year)
                }
            }
            .pickerStyle(.wheel)
            .navigationTitle("Select Year")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Date Detail Sheet (shows rating + wellness for any date)

struct DateDetailSheet: View {
    let date: Date
    let entry: DayEntry?
    @StateObject private var dataManager = DataManager.shared
    @State private var currentEntry: DayEntry
    let goals: WellnessGoals
    let onSaveRating: (Int) -> Void
    let onSaveTracking: (DayTracking) -> Void
    @Environment(\.dismiss) var dismiss
    
    @State private var showRatingPicker = false
    @State private var showTrackingEdit = false
    
    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEEE, MMMM d, yyyy"
        return f
    }()
    
    private let ratingOptions = [
        (value: 0, label: "Terrible", emoji: "😞"),
        (value: 1, label: "Bad", emoji: "😕"),
        (value: 2, label: "Meh", emoji: "😐"),
        (value: 3, label: "Alright", emoji: "🙂"),
        (value: 4, label: "Good", emoji: "😊"),
        (value: 5, label: "Great", emoji: "😄"),
        (value: 6, label: "Awesome", emoji: "🤩")
    ]
    
    init(date: Date, entry: DayEntry?, goals: WellnessGoals, onSaveRating: @escaping (Int) -> Void, onSaveTracking: @escaping (DayTracking) -> Void) {
        self.date = date
        self.entry = entry
        self.goals = goals
        self.onSaveRating = onSaveRating
        self.onSaveTracking = onSaveTracking

        // Initialize with the passed entry or create a default one
        let normalizedDate = Calendar.current.startOfDay(for: date)
        let initialEntry = entry ?? DayEntry(date: normalizedDate, rating: 3, tracking: DayTracking())
        self._currentEntry = State(initialValue: initialEntry)
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Date header
                    Text(dateFormatter.string(from: date))
                        .font(.title2)
                        .bold()
                        .padding(.top)
                    
                    // Rating section
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Day Rating")
                                .font(.headline)
                            Spacer()
                            Button {
                                showRatingPicker = true
                            } label: {
                                HStack(spacing: 6) {
                                    Text(ratingOptions.first(where: { $0.value == currentEntry.rating })?.emoji ?? "🙂")
                                    Text(ratingLabel(currentEntry.rating))
                                        .font(.subheadline)
                                        .fontWeight(.medium)
                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(colorForRating(currentEntry.rating).opacity(0.8))
                                .cornerRadius(16)
                                .foregroundColor(.white)
                            }
                        }
                    }
                    .padding()
                    .background(.ultraThinMaterial.opacity(0.3))
                    .cornerRadius(16)
                    
                    // Wellness section
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Wellness Tracking")
                                .font(.headline)
                            Spacer()
                            Button {
                                showTrackingEdit = true
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "pencil")
                                        .font(.caption)
                                    Text("Edit")
                                        .font(.caption)
                                }
                                .foregroundColor(.blue)
                            }
                        }
                        
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            WellnessDetailBox(
                                icon: "drop.fill",
                                label: "Water",
                                value: "\(currentEntry.tracking.waterGlasses)",
                                unit: "glasses",
                                color: .blue,
                                progress: Double(currentEntry.tracking.waterGlasses) / Double(goals.waterGoal)
                            )
                            
                            WellnessDetailBox(
                                icon: "bed.double.fill",
                                label: "Sleep",
                                value: String(format: "%.1f", currentEntry.tracking.sleepHours),
                                unit: "hours",
                                color: .purple,
                                progress: currentEntry.tracking.sleepHours / goals.sleepGoal
                            )
                            
                            WellnessDetailBox(
                                icon: "figure.run",
                                label: "Exercise",
                                value: "\(currentEntry.tracking.exerciseMinutes)",
                                unit: "min",
                                color: .green,
                                progress: Double(currentEntry.tracking.exerciseMinutes) / Double(goals.exerciseGoal)
                            )
                            
                            WellnessDetailBox(
                                icon: "fork.knife",
                                label: "Meals",
                                value: "\(currentEntry.tracking.mealsCount)",
                                unit: "meals",
                                color: .orange,
                                progress: Double(currentEntry.tracking.mealsCount) / Double(goals.mealsGoal)
                            )
                        }
                    }
                    .padding()
                    .background(.ultraThinMaterial.opacity(0.3))
                    .cornerRadius(16)
                    
                    Spacer()
                }
                .padding()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showRatingPicker) {
                CalendarRatingSheet(
                    date: date,
                    currentRating: currentEntry.rating,
                    onSave: { newRating in
                        currentEntry.rating = newRating
                        onSaveRating(newRating)
                    }
                )
                .presentationDetents([.medium])
            }
            .sheet(isPresented: $showTrackingEdit) {
                WellnessTrackingSheet(
                    date: date,
                    tracking: currentEntry.tracking,
                    goals: goals,
                    onSave: { newTracking in
                        currentEntry.tracking = newTracking
                        onSaveTracking(newTracking)
                    }
                )
                .presentationDetents([.large])
            }
            .task {
                // Refresh data when sheet appears to ensure it's current
                await MainActor.run {
                    refreshCurrentEntry()
                }
            }
        }
    }
    
    private func refreshCurrentEntry() {
        let normalizedDate = Calendar.current.startOfDay(for: date)
        // Use the passed entry first, then try to fetch fresh data from dataManager
        if let passedEntry = entry {
            currentEntry = passedEntry
        } else if let freshEntry = dataManager.getEntry(for: normalizedDate) {
            currentEntry = freshEntry
        } else {
            // Create new entry if none exists
            currentEntry = DayEntry(date: normalizedDate, rating: 3, tracking: DayTracking())
        }
    }
    
    private func ratingLabel(_ rating: Int) -> String {
        let labels = ["Terrible", "Bad", "Meh", "Alright", "Good", "Great", "Awesome"]
        return rating >= 0 && rating < labels.count ? labels[rating] : "Unknown"
    }
}

struct WellnessDetailBox: View {
    let icon: String
    let label: String
    let value: String
    let unit: String
    let color: Color
    let progress: Double
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(color)
                    .font(.title3)
                Spacer()
            }
            
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
            
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.title2)
                    .fontWeight(.bold)
                Text(unit)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            // Progress bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.gray.opacity(0.2))
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(color)
                        .frame(width: geometry.size.width * min(progress, 1.0))
                }
            }
            .frame(height: 6)
        }
        .padding(12)
        .background(Color(.systemBackground).opacity(0.5))
        .cornerRadius(12)
    }
}

struct CalendarRatingSheet: View {
    let date: Date
    @State private var rating: Int
    let onSave: (Int) -> Void
    @Environment(\.dismiss) var dismiss
    
    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEEE, MMMM d, yyyy"
        return f
    }()
    
    init(date: Date, currentRating: Int, onSave: @escaping (Int) -> Void) {
        self.date = date
        self._rating = State(initialValue: currentRating)
        self.onSave = onSave
    }
    
    private let ratingOptions = [
        (value: 0, label: "Terrible", emoji: "😞"),
        (value: 1, label: "Bad", emoji: "😕"),
        (value: 2, label: "Meh", emoji: "😐"),
        (value: 3, label: "Alright", emoji: "🙂"),
        (value: 4, label: "Good", emoji: "😊"),
        (value: 5, label: "Great", emoji: "😄"),
        (value: 6, label: "Awesome", emoji: "🤩")
    ]
    
    var body: some View {
        VStack(spacing: 20) {
            Text(dateFormatter.string(from: date))
                .font(.title2)
                .bold()
                .padding(.top)
            
            VStack(spacing: 8) {
                ForEach(ratingOptions.reversed(), id: \.value) { option in
                    Button(action: {
                        rating = option.value
                        onSave(rating)
                        dismiss()
                    }) {
                        HStack {
                            Text(option.emoji)
                                .font(.title2)
                            Text(option.label)
                                .font(.subheadline)
                                .fontWeight(.medium)
                            Spacer()
                            if rating == option.value {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.white)
                            }
                        }
                        .padding(.vertical, 12)
                        .padding(.horizontal, 16)
                        .frame(maxWidth: .infinity)
                        .background(colorForRating(option.value).opacity(rating == option.value ? 0.9 : 0.6))
                        .foregroundColor(.white)
                        .cornerRadius(12)
                    }
                }
            }
            .padding(.horizontal)
            
            Spacer()
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(.systemBackground))
                .shadow(color: Color.black.opacity(0.15), radius: 15, x: 0, y: 8)
        )
        .padding()
    }
}
