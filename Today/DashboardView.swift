import SwiftUI

// Helper struct for date + rating pair
struct DateRatingPair: Identifiable {
    let id: String
    let date: Date
    let rating: Int

    init(date: Date, rating: Int) {
        self.date = date
        self.rating = rating
        self.id = "\(date.timeIntervalSince1970)-\(UUID().uuidString)"
    }
}

struct DashboardView: View {
    @AppStorage("userName") private var userName: String = ""
    @State private var showNameSheet = false
    @State private var tempName: String = ""
    
    @StateObject private var dataManager = DataManager.shared
    @State private var todayEntry: DayEntry?
    @State private var selectedDateRating: DateRatingPair?
    @State private var showRecentDays = true
    
    @StateObject private var weatherVM = WeatherViewModel()
    
    // Individual wellness metric editing
    @State private var editingMetric: WellnessMetric?
    @State private var showTrackingSheet = false
    
    enum WellnessMetric {
        case water, sleep, exercise, meals
    }
    
    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "M/d/yy"
        return f
    }()
    
    var body: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(alignment: .leading, spacing: 24) {
                
                // Header & Weather
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("\(greeting), \(userName.isEmpty ? "friend" : userName)")
                            .font(.custom("BebasNeue-Regular", size: 42))
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                            .foregroundColor(.white)
                            .onTapGesture {
                                if userName.isEmpty {
                                    tempName = ""
                                    showNameSheet = true
                                }
                            }
                        Spacer()
                        NavigationLink(destination: SettingsView()) {
                            Image(systemName: "gearshape")
                                .imageScale(.large)
                                .foregroundColor(.white)
                        }
                    }
                    
                    // Typewriter message
                    TypewriterText(text: timeOfDayMessage)
                        .font(.headline)
                        .foregroundColor(.white.opacity(0.85))
                        .padding(.bottom, 4)
                    
                    // Date and weather
                    HStack(spacing: 10) {
                        Text(dateFormatter.string(from: Date()))
                            .font(.title3)
                            .fontWeight(.semibold)
                            .foregroundColor(.white.opacity(0.85))
                        
                        if weatherVM.fetchFailed {
                            Image(systemName: "icloud.slash")
                                .foregroundColor(.secondary)
                                .font(.title3)
                        } else if let temp = weatherVM.temperature {
                            let icon = weatherVM.symbolName ?? "cloud.fill"
                            let safeIcon: String = {
                                if UIImage(systemName: icon) != nil {
                                    return icon
                                } else {
                                    return "cloud.fill"
                                }
                            }()
                            let accent = weatherAccentColor(condition: weatherVM.conditionText, symbol: safeIcon)
                            HStack(spacing: 4) {
                                Image(systemName: safeIcon)
                                    .symbolRenderingMode(.palette)
                                    .foregroundStyle(accent, .white.opacity(0.85))
                                    .font(.title3)
                                Text("\(temp)°")
                                    .font(.title3)
                                    .foregroundColor(.white.opacity(0.85))
                            }
                        } else {
                            ProgressView()
                                .tint(.white.opacity(0.9))
                                .frame(width: 20, height: 20)
                        }
                    }
                    .padding(.bottom, 2)
                }
                .padding(.horizontal)
                .padding(.top)
                
                // Quick Rate - NEW!
                QuickRateCard(
                    currentRating: todayEntry?.rating,
                    onRateToday: { rating in
                        dataManager.setRating(rating, for: Date())
                        loadTodayEntry()
                    }
                )
                .padding(.horizontal)
                
                // Today's Rating Summary with Week Bar
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("This Week")
                            .font(.headline)
                            .foregroundColor(.white)
                        Spacer()
                        if let rating = todayEntry?.rating {
                            Text(ratingLabel(rating))
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(colorForRating(rating).opacity(0.8))
                                .cornerRadius(16)
                                .foregroundColor(.white)
                        }
                    }
                    
                    // Mini week bar
                    WeekProgressBar(ratings: dataManager.getLast7DaysRatings())
                        .frame(height: 28)
                        .padding(.top, 4)
                }
                .padding()
                .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .shadow(color: Color.black.opacity(0.15), radius: 15, x: 0, y: 8)
                .padding(.horizontal)
                
                // Wellness Card
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Today's Wellness")
                            .font(.headline)
                            .foregroundColor(.white)
                        Spacer()
                        Button {
                            showTrackingSheet = true
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "list.bullet")
                                    .font(.caption)
                                Text("All")
                                    .font(.caption)
                            }
                            .foregroundColor(.white.opacity(0.8))
                        }
                    }
                    
                    // Quick stats - individually clickable
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        WellnessStatBox(
                            icon: "drop.fill",
                            label: "Water",
                            value: "\(todayEntry?.tracking.waterGlasses ?? 0)",
                            unit: "glasses",
                            color: .blue,
                            progress: Double(todayEntry?.tracking.waterGlasses ?? 0) / Double(dataManager.goals.waterGoal),
                            action: { editingMetric = .water }
                        )
                        
                        WellnessStatBox(
                            icon: "bed.double.fill",
                            label: "Sleep",
                            value: String(format: "%.1f", todayEntry?.tracking.sleepHours ?? 0),
                            unit: "hours",
                            color: .purple,
                            progress: (todayEntry?.tracking.sleepHours ?? 0) / dataManager.goals.sleepGoal,
                            action: { editingMetric = .sleep }
                        )
                        
                        WellnessStatBox(
                            icon: "figure.run",
                            label: "Exercise",
                            value: "\(todayEntry?.tracking.exerciseMinutes ?? 0)",
                            unit: "min",
                            color: .green,
                            progress: Double(todayEntry?.tracking.exerciseMinutes ?? 0) / Double(dataManager.goals.exerciseGoal),
                            action: { editingMetric = .exercise }
                        )
                        
                        WellnessStatBox(
                            icon: "fork.knife",
                            label: "Meals",
                            value: "\(todayEntry?.tracking.mealsCount ?? 0)",
                            unit: "today",
                            color: .orange,
                            progress: Double(todayEntry?.tracking.mealsCount ?? 0) / Double(dataManager.goals.mealsGoal),
                            action: { editingMetric = .meals }
                        )
                    }
                }
                .padding()
                .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .shadow(color: Color.black.opacity(0.15), radius: 15, x: 0, y: 8)
                .padding(.horizontal)
                
                // Recent Days Section
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Recent Days")
                            .font(.headline)
                            .foregroundColor(.white)
                        Spacer()
                        Button {
                            withAnimation { showRecentDays.toggle() }
                        } label: {
                            Image(systemName: showRecentDays ? "chevron.up" : "chevron.down")
                                .foregroundColor(.white.opacity(0.8))
                        }
                    }
                    
                    if showRecentDays {
                        VStack(spacing: 10) {
                            ForEach(recentDaysData(), id: \.date) { dayData in
                                RecentDayRow(
                                    date: dayData.date,
                                    rating: dayData.rating,
                                    tracking: dayData.tracking,
                                    goals: dataManager.goals
                                )
                                .onTapGesture {
                                    selectedDateRating = DateRatingPair(
                                        date: dayData.date,
                                        rating: dataManager.getRating(for: dayData.date) ?? 3
                                    )
                                }
                            }
                        }
                    }
                }
                .padding()
                .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .shadow(color: Color.black.opacity(0.15), radius: 15, x: 0, y: 8)
                .padding(.horizontal)
                .padding(.bottom, 100)
            }
        }
        .sheet(isPresented: $showNameSheet) {
            NameInputSheet(name: $tempName) {
                userName = tempName
            }
            .presentationDetents([.medium])
        }
        .sheet(item: $selectedDateRating) { dateRating in
            CalendarRatingSheet(
                date: dateRating.date,
                currentRating: dateRating.rating,
                onSave: { newRating in
                    dataManager.setRating(newRating, for: dateRating.date)
                    loadTodayEntry()
                }
            )
            .presentationDetents([.medium])
        }
        .sheet(isPresented: $showTrackingSheet) {
            if let entry = todayEntry {
                WellnessTrackingSheet(
                    date: entry.date,
                    tracking: entry.tracking,
                    goals: dataManager.goals,
                    onSave: { newTracking in
                        dataManager.setTracking(newTracking, for: entry.date)
                        loadTodayEntry()
                    }
                )
                .id(entry.date) // Force refresh when date changes
                .presentationDetents([.large])
            }
        }
        .sheet(item: $editingMetric) { metric in
            if let entry = todayEntry {
                MetricEditSheet(
                    metric: metric,
                    tracking: entry.tracking,
                    goals: dataManager.goals,
                    onSave: { newTracking in
                        dataManager.setTracking(newTracking, for: entry.date)
                        loadTodayEntry()
                    }
                )
                .id("\(metric.id)-\(entry.date)") // Force refresh
                .presentationDetents([.large])
            }
        }
        .onAppear {
            loadTodayEntry()
            weatherVM.fetchWeather()
        }
        .onReceive(NotificationCenter.default.publisher(for: .calendarDataImported)) { _ in
            loadTodayEntry()
        }
    }
    
    // MARK: - Helpers
    
    private func loadTodayEntry() {
        let today = Calendar.current.startOfDay(for: Date())
        todayEntry = dataManager.getEntry(for: today) ?? DayEntry(date: today, rating: 3)
    }
    
    private func recentDaysData() -> [(date: Date, rating: Int?, tracking: DayTracking)] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        return (1...6).compactMap { offset in
            let date = cal.date(byAdding: .day, value: -offset, to: today)!
            let entry = dataManager.getEntry(for: date)
            return (date: date, rating: entry?.rating, tracking: entry?.tracking ?? DayTracking())
        }
    }
    
    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 0..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        default: return "Good evening"
        }
    }
    
    private var timeOfDayMessage: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Let's get started."
        case 12..<18: return "We're making great strides."
        case 18..<23: return "Look how much happened today!"
        default: return "Well aren't you a night owl..."
        }
    }
    
    private func ratingLabel(_ rating: Int) -> String {
        let labels = ["Terrible", "Bad", "Meh", "Alright", "Good", "Great", "Awesome"]
        return rating >= 0 && rating < labels.count ? labels[rating] : "Unknown"
    }
}

// MARK: - Quick Rate Card

struct QuickRateCard: View {
    let currentRating: Int?
    let onRateToday: (Int) -> Void
    
    private let ratingOptions = [
        (value: 6, label: "Awesome"),
        (value: 5, label: "Great"),
        (value: 4, label: "Good"),
        (value: 3, label: "Alright"),
        (value: 2, label: "Meh"),
        (value: 1, label: "Bad"),
        (value: 0, label: "Terrible")
    ]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("How was today?")
                .font(.headline)
                .foregroundColor(.white)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(ratingOptions, id: \.value) { option in
                        Button {
                            onRateToday(option.value)
                        } label: {
                            VStack(spacing: 6) {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(colorForRating(option.value))
                                    .frame(width: 50, height: 50)
                                    .overlay(
                                        RoundedRectangle(
                                            cornerRadius: 12)
                                            .stroke(
                                                currentRating == option.value ? Color.white : Color.clear,
                                                lineWidth: 3
                                            )
                                    )
                                
                                Text(option.label)
                                    .font(.caption)
                                    .fontWeight(.medium)
                                    .foregroundColor(.white)
                            }
                        }
                    }
                }
                .padding(.horizontal, 2)
            }
        }
        .padding()
        .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: Color.black.opacity(0.15), radius: 15, x: 0, y: 8)
    }
}

// MARK: - Supporting Views

struct WellnessStatBox: View {
    let icon: String
    let label: String
    let value: String
    let unit: String
    let color: Color
    let progress: Double
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    ZStack {
                        // Background circle
                        Circle()
                            .stroke(color.opacity(0.2), lineWidth: 3)
                            .frame(width: 28, height: 28)
                        
                        // Progress circle
                        Circle()
                            .trim(from: 0, to: min(progress, 1.0))
                            .stroke(color, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                            .frame(width: 28, height: 28)
                            .rotationEffect(.degrees(-90))
                            .animation(.spring(response: 0.5), value: progress)
                        
                        // Icon
                        Image(systemName: icon)
                            .foregroundColor(color)
                            .font(.caption2)
                    }
                    
                    Text(label)
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.7))
                }
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(value)
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    Text(unit)
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.6))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Color.white.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct WeekProgressBar: View {
    let ratings: [Int]
    
    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(ratings.enumerated()), id: \.offset) { index, rating in
                RoundedRectangle(cornerRadius: 6)
                    .fill(colorForRating(rating))
                    .frame(maxWidth: .infinity)
            }
        }
    }
}

struct RecentDayRow: View {
    let date: Date
    let rating: Int?
    let tracking: DayTracking
    let goals: WellnessGoals
    
    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEE, MMM d"
        return f
    }()
    
    var body: some View {
        HStack(spacing: 12) {
            // Date and rating
            VStack(alignment: .leading, spacing: 4) {
                Text(dateFormatter.string(from: date))
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
                
                if let r = rating {
                    Text(ratingLabel(r))
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(colorForRating(r).opacity(0.8))
                        .cornerRadius(8)
                        .foregroundColor(.white)
                } else {
                    Text("Not rated")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.5))
                }
            }
            
            Spacer()
            
            // Mini wellness indicators
            HStack(spacing: 8) {
                MiniWellnessIndicator(
                    icon: "drop.fill",
                    value: tracking.waterGlasses,
                    goal: goals.waterGoal,
                    color: .blue
                )
                
                MiniWellnessIndicator(
                    icon: "bed.double.fill",
                    value: Int(tracking.sleepHours),
                    goal: Int(goals.sleepGoal),
                    color: .purple
                )
                
                MiniWellnessIndicator(
                    icon: "figure.run",
                    value: tracking.exerciseMinutes,
                    goal: goals.exerciseGoal,
                    color: .green
                )
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.05))
        .cornerRadius(12)
    }
    
    private func ratingLabel(_ rating: Int) -> String {
        let labels = ["Terrible", "Bad", "Meh", "Alright", "Good", "Great", "Awesome"]
        return rating >= 0 && rating < labels.count ? labels[rating] : "?"
    }
}

struct MiniWellnessIndicator: View {
    let icon: String
    let value: Int
    let goal: Int
    let color: Color
    
    var body: some View {
        VStack(spacing: 2) {
            Image(systemName: icon)
                .font(.caption2)
                .foregroundColor(color)
            
            Text("\(value)")
                .font(.caption2)
                .fontWeight(.semibold)
                .foregroundColor(value >= goal ? color : .white.opacity(0.5))
        }
    }
}

// MARK: - Sheets

struct NameInputSheet: View {
    @Binding var name: String
    let onSave: () -> Void
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("What should I call you?")
                    .font(.title2)
                    .bold()
                
                TextField("Your name", text: $name)
                    .textFieldStyle(.roundedBorder)
                    .padding()
                
                Button("Save") {
                    onSave()
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .disabled(name.isEmpty)
                
                Spacer()
            }
            .padding()
            .navigationTitle("Welcome")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct WellnessTrackingSheet: View {
    let date: Date
    @State var tracking: DayTracking
    let goals: WellnessGoals
    let onSave: (DayTracking) -> Void
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            Form {
                Section("💧 Water") {
                    Stepper("\(tracking.waterGlasses) glasses", value: $tracking.waterGlasses, in: 0...20)
                }
                
                Section("🛏️ Sleep") {
                    Stepper(String(format: "%.1f hours", tracking.sleepHours), value: $tracking.sleepHours, in: 0...24, step: 0.5)
                }
                
                Section("🏃 Exercise") {
                    Stepper("\(tracking.exerciseMinutes) minutes", value: $tracking.exerciseMinutes, in: 0...500, step: 5)
                }
                
                Section("🍽️ Meals") {
                    Stepper("\(tracking.mealsCount) meals", value: $tracking.mealsCount, in: 0...10)
                }
            }
            .navigationTitle("Wellness Tracking")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        onSave(tracking)
                        dismiss()
                    }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct MetricEditSheet: View {
    let metric: DashboardView.WellnessMetric
    @State var tracking: DayTracking
    let goals: WellnessGoals
    let onSave: (DayTracking) -> Void
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()
                
                // Icon and title
                VStack(spacing: 12) {
                    Image(systemName: metricIcon)
                        .font(.system(size: 60))
                        .foregroundColor(metricColor)
                    
                    Text(metricTitle)
                        .font(.title)
                        .bold()
                }
                
                // Current value / Goal
                VStack(spacing: 8) {
                    Text("Goal: \(goalString)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    // Progress bar
                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.gray.opacity(0.2))
                            
                            RoundedRectangle(cornerRadius: 8)
                                .fill(metricColor)
                                .frame(width: geometry.size.width * min(progress, 1.0))
                                .animation(.spring(response: 0.5), value: progress)
                        }
                    }
                    .frame(height: 12)
                }
                .padding(.horizontal)
                
                // Stepper
                VStack(spacing: 16) {
                    HStack {
                        Button {
                            decrementValue()
                        } label: {
                            Image(systemName: "minus.circle.fill")
                                .font(.system(size: 44))
                                .foregroundColor(metricColor)
                        }
                        .disabled(!canDecrement)
                        
                        Spacer()
                        
                        Text(currentValueString)
                            .font(.system(size: 56, weight: .bold, design: .rounded))
                            .foregroundColor(metricColor)
                        
                        Spacer()
                        
                        Button {
                            incrementValue()
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 44))
                                .foregroundColor(metricColor)
                        }
                        .disabled(!canIncrement)
                    }
                    .padding(.horizontal, 32)
                    
                    Text(metricUnit)
                        .font(.headline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Save button
                Button {
                    onSave(tracking)
                    dismiss()
                } label: {
                    Text("Done")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(metricColor)
                        .cornerRadius(12)
                }
                .padding(.horizontal)
                .padding(.bottom, 20)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    // MARK: - Computed Properties
    
    private var metricTitle: String {
        switch metric {
        case .water: return "Water"
        case .sleep: return "Sleep"
        case .exercise: return "Exercise"
        case .meals: return "Meals"
        }
    }
    
    private var metricIcon: String {
        switch metric {
        case .water: return "drop.fill"
        case .sleep: return "bed.double.fill"
        case .exercise: return "figure.run"
        case .meals: return "fork.knife"
        }
    }
    
    private var metricColor: Color {
        switch metric {
        case .water: return .blue
        case .sleep: return .purple
        case .exercise: return .green
        case .meals: return .orange
        }
    }
    
    private var metricUnit: String {
        switch metric {
        case .water: return "glasses"
        case .sleep: return "hours"
        case .exercise: return "minutes"
        case .meals: return "meals"
        }
    }
    
    private var currentValueString: String {
        switch metric {
        case .water: return "\(tracking.waterGlasses)"
        case .sleep: return String(format: "%.1f", tracking.sleepHours)
        case .exercise: return "\(tracking.exerciseMinutes)"
        case .meals: return "\(tracking.mealsCount)"
        }
    }
    
    private var goalString: String {
        switch metric {
        case .water: return "\(goals.waterGoal)"
        case .sleep: return String(format: "%.1f", goals.sleepGoal)
        case .exercise: return "\(goals.exerciseGoal)"
        case .meals: return "\(goals.mealsGoal)"
        }
    }
    
    private var progress: Double {
        switch metric {
        case .water: return Double(tracking.waterGlasses) / Double(goals.waterGoal)
        case .sleep: return tracking.sleepHours / goals.sleepGoal
        case .exercise: return Double(tracking.exerciseMinutes) / Double(goals.exerciseGoal)
        case .meals: return Double(tracking.mealsCount) / Double(goals.mealsGoal)
        }
    }
    
    private var canDecrement: Bool {
        switch metric {
        case .water: return tracking.waterGlasses > 0
        case .sleep: return tracking.sleepHours > 0
        case .exercise: return tracking.exerciseMinutes > 0
        case .meals: return tracking.mealsCount > 0
        }
    }
    
    private var canIncrement: Bool {
        switch metric {
        case .water: return tracking.waterGlasses < 50
        case .sleep: return tracking.sleepHours < 24
        case .exercise: return tracking.exerciseMinutes < 500
        case .meals: return tracking.mealsCount < 20
        }
    }
    
    // MARK: - Actions
    
    private func incrementValue() {
        switch metric {
        case .water:
            tracking.waterGlasses = min(tracking.waterGlasses + 1, 50)
        case .sleep:
            tracking.sleepHours = min(tracking.sleepHours + 0.5, 24)
        case .exercise:
            tracking.exerciseMinutes = min(tracking.exerciseMinutes + 5, 500)
        case .meals:
            tracking.mealsCount = min(tracking.mealsCount + 1, 20)
        }
    }
    
    private func decrementValue() {
        switch metric {
        case .water:
            tracking.waterGlasses = max(tracking.waterGlasses - 1, 0)
        case .sleep:
            tracking.sleepHours = max(tracking.sleepHours - 0.5, 0)
        case .exercise:
            tracking.exerciseMinutes = max(tracking.exerciseMinutes - 5, 0)
        case .meals:
            tracking.mealsCount = max(tracking.mealsCount - 1, 0)
        }
    }
}

// Make WellnessMetric identifiable for sheet
extension DashboardView.WellnessMetric: Identifiable {
    var id: String {
        switch self {
        case .water: return "water"
        case .sleep: return "sleep"
        case .exercise: return "exercise"
        case .meals: return "meals"
        }
    }
}
