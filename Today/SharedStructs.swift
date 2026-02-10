import SwiftUI

// MARK: - Color Helper
func colorForRating(_ rating: Int) -> Color {
    let palette: [Color] = [
        Color(red: 0.31, green: 0.18, blue: 0.45), // Dark purple
        Color(red: 0.27, green: 0.36, blue: 0.70), // Blue
        Color(red: 0.45, green: 0.61, blue: 0.86), // Light blue
        Color(red: 0.74, green: 0.72, blue: 0.86), // Lavender
        Color(red: 0.72, green: 0.91, blue: 0.74), // Light green
        Color(red: 0.60, green: 0.84, blue: 0.56), // Medium green
        Color(red: 0.38, green: 0.75, blue: 0.40)  // Green
    ]
    
    return rating >= 0 && rating < palette.count ? palette[rating] : Color.gray.opacity(0.3)
}

// MARK: - Flowy Background
struct FlowyBackgroundView: View {
    let ratings: [Int]
    @State private var waveOffset1: CGFloat = 0
    @State private var waveOffset2: CGFloat = 0
    @State private var waveOffset3: CGFloat = 0
    @State private var liquidOffset: CGFloat = 0
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Deep liquid base color
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color(red: 0.05, green: 0.1, blue: 0.2),
                        Color(red: 0.1, green: 0.05, blue: 0.15),
                        Color(red: 0.08, green: 0.12, blue: 0.25)
                    ]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                
                // Flowing liquid layers with rating colors
                ForEach(0..<min(ratings.count, 3), id: \.self) { index in
                    let rating = ratings[index]
                    let color = colorForRating(rating)
                    
                    GeometryReader { geo in
                        Path { path in
                            let width = geo.size.width
                            let height = geo.size.height
                            let waveHeight: CGFloat = 60 + CGFloat(index) * 20
                            let frequency: CGFloat = 2 + CGFloat(index) * 0.5
                            let baseY = height * (0.3 + CGFloat(index) * 0.2)
                            
                            path.move(to: CGPoint(x: 0, y: baseY))
                            
                            for x in stride(from: 0, through: width, by: 2) {
                                let relativeX = x / width
                                let waveOffset = index == 0 ? waveOffset1 : (index == 1 ? waveOffset2 : waveOffset3)
                                let sine = sin((relativeX * frequency * .pi) + waveOffset + liquidOffset)
                                let y = baseY + sine * waveHeight
                                path.addLine(to: CGPoint(x: x, y: y))
                            }
                            
                            path.addLine(to: CGPoint(x: width, y: height))
                            path.addLine(to: CGPoint(x: 0, y: height))
                            path.closeSubpath()
                        }
                        .fill(
                            LinearGradient(
                                colors: [
                                    color.opacity(0.3 - CGFloat(index) * 0.1),
                                    color.opacity(0.1 - CGFloat(index) * 0.02)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .blendMode(.plusLighter)
                    }
                }
                
                // Additional liquid bubbles effect
                ForEach(0..<ratings.count, id: \.self) { index in
                    let rating = ratings[index]
                    let color = colorForRating(rating)
                    
                    Circle()
                        .fill(color.opacity(0.15))
                        .frame(width: 30 + CGFloat(rating) * 10, height: 30 + CGFloat(rating) * 10)
                        .offset(
                            x: cos(liquidOffset + Double(index)) * 40,
                            y: sin(liquidOffset * 0.7 + Double(index)) * 60
                        )
                        .blur(radius: 20)
                        .position(
                            x: geo.size.width * (0.2 + CGFloat(index) * 0.12),
                            y: geo.size.height * (0.4 + sin(liquidOffset + Double(index)) * 0.2)
                        )
                }
            }
            .onAppear {
                withAnimation(.linear(duration: 8).repeatForever(autoreverses: false)) {
                    waveOffset1 = .pi * 4
                }
                withAnimation(.linear(duration: 12).repeatForever(autoreverses: false)) {
                    waveOffset2 = .pi * 6
                }
                withAnimation(.linear(duration: 6).repeatForever(autoreverses: false)) {
                    waveOffset3 = .pi * 3
                }
                withAnimation(.linear(duration: 20).repeatForever(autoreverses: false)) {
                    liquidOffset = .pi * 8
                }
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - Recents Background
struct RecentsBackgroundView: View {
    let ratings: [Int]
    @State private var conveyorOffset: CGFloat = 0
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Dark base background
                Color(red: 0.05, green: 0.05, blue: 0.1)
                
                // Only show color bands if we have ratings data
                if !ratings.isEmpty {
                    // Create multiple sets of color bands for seamless looping
                    ForEach(0..<3, id: \.self) { setIndex in
                        VStack(spacing: 0) {
                            ForEach(0..<ratings.count, id: \.self) { index in
                                let rating = ratings[index]
                                let color = colorForRating(rating)
                                
                                // Full-width color band that fills edge to edge
                                Rectangle()
                                    .fill(
                                        LinearGradient(
                                            colors: [
                                                color.opacity(0.8),
                                                color.opacity(0.5),
                                                color.opacity(0.3)
                                            ],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .frame(height: geo.size.height / 7)
                                    .overlay(
                                        // Subtle shimmer effect
                                        LinearGradient(
                                            colors: [
                                                Color.white.opacity(0.1),
                                                Color.clear,
                                                Color.white.opacity(0.05)
                                            ],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                            }
                        }
                        .offset(y: conveyorOffset + CGFloat(setIndex) * geo.size.height)
                    }
                }
            }
            .clipped()
            .onAppear {
                withAnimation(.linear(duration: 15).repeatForever(autoreverses: false)) {
                    conveyorOffset = -geo.size.height
                }
            }
        }
        .ignoresSafeArea(.all)
    }
}

// MARK: - Typewriter Text Effect
struct TypewriterText: View {
    let text: String
    @State private var displayed = ""
    @State private var timer: Timer? = nil

    var body: some View {
        Text(displayed)
            .onAppear {
                displayed = ""
                timer?.invalidate()
                var i = 0
                timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { t in
                    if i < text.count {
                        let idx = text.index(text.startIndex, offsetBy: i+1)
                        displayed = String(text[..<idx])
                        i += 1
                    } else {
                        t.invalidate()
                    }
                }
            }
            .onDisappear { timer?.invalidate() }
    }
}

// MARK: - String Validation Extensions
extension String {
    func isValidUsername() -> Bool {
        let regex = "^[a-z0-9_]{3,20}$"
        return self.range(of: regex, options: .regularExpression) != nil
    }

    func isValidFriendCode() -> Bool {
        return self.count == 6 && self.allSatisfy { $0.isNumber }
    }

    func isValidEmail() -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        return self.range(of: emailRegex, options: .regularExpression) != nil
    }
}

// MARK: - Notification Extensions
extension Notification.Name {
    static let dayEntryUpdated = Notification.Name("dayEntryUpdated")
}
