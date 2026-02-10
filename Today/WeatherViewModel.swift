import Foundation
import Combine
import CoreLocation
import SwiftUI

final class WeatherViewModel: NSObject, ObservableObject {
    // MARK: - Published state
    @Published var temperature: Int? = nil
    @Published var symbolName: String? = nil
    @Published var conditionText: String = ""
    @Published var fetchFailed: Bool = true  // Default to true - weather disabled
    
    override init() {
        super.init()
    }
    
    // MARK: - Entry
    func fetchWeather() {
        // Weather disabled - requires Apple Developer account setup
        // If you want to enable it, see WEATHER_SETUP.md
        fetchFailed = true
    }
}

// Helper for weather accent colors
func weatherAccentColor(condition: String, symbol: String) -> Color {
    if symbol.contains("sun") { return Color.yellow }
    if symbol.contains("cloud") { return Color.gray }
    if symbol.contains("rain") { return Color.blue }
    if symbol.contains("snow") { return Color.white }
    if symbol.contains("bolt") { return Color.purple }
    return Color.white
}
