import SwiftUI

extension Notification.Name {
    static let calendarDataImported = Notification.Name("calendarDataImported")
}

struct SettingsView: View {
    @Environment(\.dismiss) var dismiss
    @AppStorage("userName") private var userName: String = ""
    @AppStorage("backgroundStyle") private var backgroundStyle: String = "aurora"
    @AppStorage("hasSeenTutorial") private var hasSeenTutorial: Bool = false
    @StateObject private var dataManager = DataManager.shared
    
    // Calendar reset state
    @State private var showResetCalendar = false
    @State private var showTutorial = false
    @State private var showImportData = false
    @State private var importText = ""
    @State private var importResult = ""
    
    var body: some View {
        Form {
            // Profile section
            Section(header: Text("Profile")) {
                TextField("Your Name", text: $userName)
            }
            
            // Background section
            Section(header: Text("Background")) {
                Picker("Style", selection: $backgroundStyle) {
                    Text("Aurora").tag("aurora")
                    Text("Flowy").tag("flowy")
                    Text("Recents").tag("recents")
                }
                .pickerStyle(SegmentedPickerStyle())
            }
            
            // Help section
            Section(header: Text("Help")) {
                Button {
                    showTutorial = true
                } label: {
                    HStack {
                        Text("View Tutorial Again")
                            .foregroundColor(.primary)
                        Spacer()
                        Image(systemName: "questionmark.circle")
                            .foregroundColor(.blue)
                    }
                }
            }
            
            // Data Management section
            Section(header: Text("Data Management")) {
                Button {
                    showImportData = true
                } label: {
                    HStack {
                        Text("Import Data")
                        Spacer()
                        Image(systemName: "square.and.arrow.down")
                            .foregroundColor(.blue)
                    }
                }

                Button(role: .destructive) {
                    showResetCalendar = true
                } label: {
                    HStack {
                        Text("Clear Local Data")
                        Spacer()
                        Image(systemName: "trash")
                            .foregroundColor(.red)
                    }
                }
            }
            
            // Wellness Goals section
            Section(header: Text("Wellness Goals")) {
                Stepper("💧 Water: \(dataManager.goals.waterGoal) glasses",
                    value: Binding(
                        get: { dataManager.goals.waterGoal },
                        set: { newValue in
                            dataManager.goals.waterGoal = newValue
                            dataManager.goals.save()
                        }
                    ),
                    in: 1...20
                )
                
                Stepper("🛏️ Sleep: \(String(format: "%.1f", dataManager.goals.sleepGoal)) hours",
                    value: Binding(
                        get: { dataManager.goals.sleepGoal },
                        set: { newValue in
                            dataManager.goals.sleepGoal = newValue
                            dataManager.goals.save()
                        }
                    ),
                    in: 1...12,
                    step: 0.5
                )
                
                Stepper("🏃 Exercise: \(dataManager.goals.exerciseGoal) min",
                    value: Binding(
                        get: { dataManager.goals.exerciseGoal },
                        set: { newValue in
                            dataManager.goals.exerciseGoal = newValue
                            dataManager.goals.save()
                        }
                    ),
                    in: 5...120,
                    step: 5
                )
                
                Stepper("🍽️ Meals: \(dataManager.goals.mealsGoal) per day",
                    value: Binding(
                        get: { dataManager.goals.mealsGoal },
                        set: { newValue in
                            dataManager.goals.mealsGoal = newValue
                            dataManager.goals.save()
                        }
                    ),
                    in: 1...10
                )
            }
            
            // About / Credits
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Today App Version 1.0")

                        .font(.footnote)

                        .foregroundColor(.secondary)

                    Text("A simple daily mood tracker")

                        .font(.footnote)

                        .foregroundColor(.secondary)

                        .padding(.top, 4)

                    Text("Thank you to the following people:")

                        .font(.footnote)

                        .foregroundColor(.secondary)

                        .padding(.top, 4)

                    Text("• Alvaro M. Guzmán")

                        .font(.footnote)

                        .foregroundColor(.secondary)

                    Text("• Colin J. Dowd")

                        .font(.footnote)

                        .foregroundColor(.secondary)

                    Text("• Ricardo A. Marques")

                        .font(.footnote)

                        .foregroundColor(.secondary)

                    Text("• Gordon Vought")

                        .font(.footnote)

                        .foregroundColor(.secondary)

                    Text("• Trevor Mazzei")

                        .font(.footnote)

                        .foregroundColor(.secondary)

                    Text("• Chloe 'Kenrith', for being a good dog :)")

                        .font(.footnote)

                        .foregroundColor(.secondary)
                    
                    Text("And to all awesome testers!")

                        .font(.footnote)

                        .foregroundColor(.secondary)

                    Text("This project would not be the same without you!")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 8)
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        
        // Tutorial overlay
        .overlay {
            if showTutorial {
                TutorialView(selectedTab: .constant(2), isPresented: $showTutorial)
                    .transition(.opacity)
            }
        }
        
        // Import data sheet
        .sheet(isPresented: $showImportData) {
            NavigationStack {
                VStack(spacing: 16) {
                    Text("Paste your ratings data below")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .padding(.top)

                    TextEditor(text: $importText)
                        .font(.system(.body, design: .monospaced))
                        .frame(minHeight: 200)
                        .border(Color.gray.opacity(0.3))
                        .padding(.horizontal)

                    if !importResult.isEmpty {
                        Text(importResult)
                            .font(.caption)
                            .foregroundColor(importResult.contains("✅") ? .green : .red)
                            .padding()
                    }

                    Text("Format: Tab-separated ratings (0-6), one row per month")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)

                    Button("Import") {
                        importData()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(importText.isEmpty)

                    Spacer()
                }
                .navigationTitle("Import Calendar Data")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") {
                            showImportData = false
                            importText = ""
                            importResult = ""
                        }
                    }
                }
            }
        }

        // Clear local data alert
        .alert("Clear Local Data?", isPresented: $showResetCalendar) {
            Button("Cancel", role: .cancel) {}
            Button("Clear", role: .destructive) {
                dataManager.resetAllData()
            }
        } message: {
            Text("This will erase all local ratings and wellness tracking data. If you have a social account, you can restore data from your backup.")
        }
    }

    // MARK: - Import Data Logic
    private func importData() {
        let lines = importText.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        guard !lines.isEmpty else {
            importResult = "❌ No data to import"
            return
        }

        var importedCount = 0
        let calendar = Calendar.current
        let currentYear = calendar.component(.year, from: Date())

        // Parse each line as a month
        for (monthIndex, line) in lines.enumerated() {
            let ratings = line.components(separatedBy: .whitespaces)
                .compactMap { Int($0) }
                .filter { $0 >= 0 && $0 <= 6 }

            // Import ratings for this month
            for (dayIndex, rating) in ratings.enumerated() {
                let month = (monthIndex % 12) + 1
                let year = currentYear - (monthIndex / 12) // Support multiple years
                let day = dayIndex + 1

                var components = DateComponents()
                components.year = year
                components.month = month
                components.day = day

                if let date = calendar.date(from: components) {
                    dataManager.setRating(rating, for: date)
                    importedCount += 1
                }
            }
        }

        importResult = "✅ Imported \(importedCount) ratings successfully!"

        // Refresh the calendar view
        NotificationCenter.default.post(name: .calendarDataImported, object: nil)

        // Auto-dismiss after 2 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            showImportData = false
            importText = ""
            importResult = ""
        }
    }
}
