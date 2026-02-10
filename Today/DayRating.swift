import SwiftUI

enum DayRating: Int, CaseIterable, Codable {
    case terrible = 0
    case bad = 1
    case meh = 2
    case alright = 3
    case good = 4
    case great = 5
    case awesome = 6
    
    var label: String {
        switch self {
        case .terrible: return "Terrible"
        case .bad: return "Bad"
        case .meh: return "Meh"
        case .alright: return "Alright"
        case .good: return "Good"
        case .great: return "Great"
        case .awesome: return "Awesome"
        }
    }
    
    var emoji: String {
        switch self {
        case .terrible: return "😞"
        case .bad: return "😕"
        case .meh: return "😐"
        case .alright: return "🙂"
        case .good: return "😊"
        case .great: return "😄"
        case .awesome: return "🤩"
        }
    }
    
    var color: Color {
        switch self {
        case .terrible: return Color(red: 0.31, green: 0.18, blue: 0.45) // Dark purple
        case .bad: return Color(red: 0.27, green: 0.36, blue: 0.70) // Blue
        case .meh: return Color(red: 0.45, green: 0.61, blue: 0.86) // Light blue
        case .alright: return Color(red: 0.74, green: 0.72, blue: 0.86) // Lavender
        case .good: return Color(red: 0.72, green: 0.91, blue: 0.74) // Light green
        case .great: return Color(red: 0.60, green: 0.84, blue: 0.56) // Medium green
        case .awesome: return Color(red: 0.38, green: 0.75, blue: 0.40) // Green
        }
    }
    
    var description: String {
        switch self {
        case .terrible: return "Yet to come..."
        case .bad: return "Not great"
        case .meh: return "Could be better"
        case .alright: return "Pretty decent"
        case .good: return "Going well"
        case .great: return "Really good"
        case .awesome: return "Amazing day"
        }
    }
}
