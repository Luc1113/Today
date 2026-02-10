import SwiftUI

struct TutorialView: View {
    @Binding var selectedTab: Int
    @Binding var isPresented: Bool
    @State private var currentStep = 0
    @State private var pulseAnimation = false
    
    private let steps = [
        TutorialStep(
            title: "Welcome to Today!",
            description: "Track your daily mood and wellness in one beautiful place.",
            icon: "sparkles",
            action: "Get Started",
            tab: 2,
            showSwipeHint: false,
            swipeDirection: nil
        ),
        TutorialStep(
            title: "Rate Your Day",
            description: "Tap a color to instantly log how you're feeling!",
            icon: "hand.tap.fill",
            action: "Next",
            tab: 2,
            showSwipeHint: false,
            swipeDirection: nil
        ),
        TutorialStep(
            title: "View Your Calendar",
            description: "Swipe left to see your year at a glance",
            icon: "calendar",
            action: "Skip",
            tab: 2,
            showSwipeHint: true,
            swipeDirection: .left
        ),
        TutorialStep(
            title: "Track Wellness",
            description: "Swipe back to log water, sleep, exercise, and meals",
            icon: "heart.fill",
            action: "Skip",
            tab: 1,
            showSwipeHint: true,
            swipeDirection: .right
        ),
        TutorialStep(
            title: "Vision Board",
            description: "Swipe right to add inspiring photos",
            icon: "photo.on.rectangle.angled",
            action: "Skip",
            tab: 2,
            showSwipeHint: true,
            swipeDirection: .right
        ),
        TutorialStep(
            title: "You're All Set!",
            description: "Swipe between views anytime. Let's start!",
            icon: "checkmark.circle.fill",
            action: "Start Using Today",
            tab: 2,
            showSwipeHint: false,
            swipeDirection: nil
        )
    ]
    
    var body: some View {
        ZStack {
            // Semi-transparent overlay
            Color.black.opacity(0.5)
                .ignoresSafeArea()
            
            // Swipe hint overlays
            if steps[currentStep].showSwipeHint {
                SwipeHintOverlay(direction: steps[currentStep].swipeDirection!, pulseAnimation: $pulseAnimation)
            }
            
            // Tutorial card at bottom
            VStack {
                Spacer()
                
                VStack(spacing: 0) {
                    // Step content
                    VStack(spacing: 20) {
                        // Progress indicator
                        HStack(spacing: 6) {
                            ForEach(0..<steps.count, id: \.self) { index in
                                Circle()
                                    .fill(currentStep == index ? Color.white : Color.white.opacity(0.3))
                                    .frame(width: 8, height: 8)
                                    .animation(.easeInOut, value: currentStep)
                            }
                        }
                        .padding(.top, 20)
                        
                        // Icon
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            Color.blue.opacity(0.3),
                                            Color.purple.opacity(0.2)
                                        ],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 80, height: 80)
                            
                            Image(systemName: steps[currentStep].icon)
                                .font(.system(size: 35))
                                .foregroundColor(.white)
                        }
                        .padding(.top, 8)
                        
                        // Title
                        Text(steps[currentStep].title)
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                        
                        // Description
                        Text(steps[currentStep].description)
                            .font(.body)
                            .foregroundColor(.white.opacity(0.85))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                            .lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.bottom, 24)
                    
                    // Action buttons
                    VStack(spacing: 12) {
                        Button {
                            handleAction()
                        } label: {
                            Text(steps[currentStep].action)
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(
                                    LinearGradient(
                                        colors: [Color.blue, Color.purple],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .cornerRadius(16)
                                .shadow(color: Color.blue.opacity(0.3), radius: 10, x: 0, y: 5)
                        }
                        
                        if currentStep > 0 {
                            Button {
                                goBack()
                            } label: {
                                Text("Back")
                                    .font(.subheadline)
                                    .foregroundColor(.white.opacity(0.7))
                            }
                        }
                    }
                    .padding(.horizontal, 32)
                    .padding(.bottom, 40)
                }
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 32)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.15, green: 0.15, blue: 0.25),
                                    Color(red: 0.1, green: 0.1, blue: 0.2)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .shadow(color: Color.black.opacity(0.5), radius: 30, x: 0, y: -10)
                )
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
        }
        .interactiveDismissDisabled()
        .onAppear {
            selectedTab = steps[currentStep].tab
            startPulseAnimation()
        }
        .onChange(of: selectedTab) { oldValue, newValue in
            // User swiped manually during tutorial
            if steps[currentStep].showSwipeHint {
                handleManualSwipe(to: newValue)
            }
        }
    }
    
    private func startPulseAnimation() {
        withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
            pulseAnimation = true
        }
    }
    
    private func handleManualSwipe(to tab: Int) {
        // Check if user swiped in the expected direction
        if currentStep < steps.count - 1 {
            let expectedTab = steps[currentStep + 1].tab

            if tab == expectedTab {
                // User swiped correctly! Advance to next step after a brief delay
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    withAnimation(.spring(response: 0.5)) {
                        if currentStep < steps.count - 1 {
                            currentStep += 1
                            selectedTab = steps[currentStep].tab
                        }
                    }
                }
            }
        }
    }
    
    private func handleAction() {
        if currentStep < steps.count - 1 {
            withAnimation(.spring(response: 0.5)) {
                currentStep += 1
                selectedTab = steps[currentStep].tab
            }
        } else {
            // Last step - close tutorial
            selectedTab = 2 // Ensure we're on dashboard
            withAnimation(.easeOut(duration: 0.3)) {
                isPresented = false
            }
        }
    }
    
    private func goBack() {
        withAnimation(.spring(response: 0.5)) {
            currentStep -= 1
            selectedTab = steps[currentStep].tab
        }
    }
}

// MARK: - Swipe Hint Overlay

struct SwipeHintOverlay: View {
    let direction: SwipeDirection
    @Binding var pulseAnimation: Bool
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                if direction == .left {
                    // Left swipe indicator
                    HStack {
                        Spacer()
                        VStack {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 50, weight: .bold))
                                .foregroundColor(.white)
                                .opacity(pulseAnimation ? 0.3 : 0.8)
                            
                            Text("Swipe")
                                .font(.headline)
                                .foregroundColor(.white.opacity(0.8))
                        }
                        .padding(.trailing, 40)
                    }
                } else {
                    // Right swipe indicator
                    HStack {
                        VStack {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 50, weight: .bold))
                                .foregroundColor(.white)
                                .opacity(pulseAnimation ? 0.3 : 0.8)
                            
                            Text("Swipe")
                                .font(.headline)
                                .foregroundColor(.white.opacity(0.8))
                        }
                        .padding(.leading, 40)
                        Spacer()
                    }
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Models

struct TutorialStep {
    let title: String
    let description: String
    let icon: String
    let action: String
    let tab: Int
    let showSwipeHint: Bool
    let swipeDirection: SwipeDirection?
}

enum SwipeDirection {
    case left, right
}

// Preview
struct TutorialView_Previews: PreviewProvider {
    static var previews: some View {
        TutorialView(selectedTab: .constant(1), isPresented: .constant(true))
    }
}
