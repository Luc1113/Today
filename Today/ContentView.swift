import SwiftUI

struct ContentView: View {
    @State private var selectedTab = 2  // Default to dashboard (now at index 2)
    @AppStorage("backgroundStyle") private var backgroundStyle: String = "aurora"
    @AppStorage("hasSeenTutorial") private var hasSeenTutorial: Bool = false
    @StateObject private var dataManager = DataManager.shared
    @State private var isInitializing = true
    @State private var showTutorial = false
    
    var body: some View {
        ZStack {
            if isInitializing {
                // Splash screen with animation
                ZStack {
                    LinearGradient(
                        colors: [
                            Color(red: 0.05, green: 0.05, blue: 0.1),
                            Color(red: 0.1, green: 0.05, blue: 0.15)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .ignoresSafeArea()
                    
                    VStack(spacing: 24) {
                        Text("Today")
                            .font(.system(size: 56, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        
                        // Animated dots
                        HStack(spacing: 8) {
                            ForEach(0..<3) { index in
                                Circle()
                                    .fill(Color.white.opacity(0.7))
                                    .frame(width: 12, height: 12)
                                    .scaleEffect(isInitializing ? 1.0 : 0.5)
                                    .animation(
                                        .easeInOut(duration: 0.6)
                                        .repeatForever()
                                        .delay(Double(index) * 0.2),
                                        value: isInitializing
                                    )
                            }
                        }
                        .padding(.top, 8)
                    }
                }
                .transition(.opacity)
            } else {
                ZStack {
                    mainContent
                        .transition(.opacity)
                    
                    // Tutorial overlay
                    if showTutorial {
                        TutorialView(selectedTab: $selectedTab, isPresented: $showTutorial)
                            .transition(.opacity)
                            .zIndex(1000)
                    }
                }
            }
        }
        .onAppear {
            dataManager.loadEntries()
            // Short delay to ensure smooth transition
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                withAnimation(.easeOut(duration: 0.4)) {
                    isInitializing = false
                }
                // Show tutorial after splash if first time
                if !hasSeenTutorial {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            showTutorial = true
                        }
                        hasSeenTutorial = true
                    }
                }
            }
        }
        .onChange(of: showTutorial) { oldValue, newValue in
            // Dismiss tutorial
            if !newValue {
                withAnimation(.easeOut(duration: 0.3)) {
                    showTutorial = false
                }
            }
        }
    }
    
    private var mainContent: some View {
        NavigationStack {
            ZStack {
                // Background based on user preference
                if backgroundStyle == "recents" {
                    RecentsBackgroundView(ratings: dataManager.getLast7DaysRatings())
                        .ignoresSafeArea()
                } else if backgroundStyle == "flowy" {
                    FlowyBackgroundView(ratings: dataManager.getLast7DaysRatings())
                        .ignoresSafeArea()
                } else {
                    AnimatedBackgroundView()
                        .ignoresSafeArea()
                }
                
                VStack(spacing: 0) {
                    TabView(selection: $selectedTab) {
                        SocialView()
                            .tag(0)

                        CalendarView()
                            .tag(1)

                        DashboardView()
                            .tag(2)

                        StatsView()
                            .tag(3)

                        VisionBoardView()
                            .tag(4)
                    }
                    .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))

                    // Tab indicators
                    HStack(spacing: 10) {
                        ForEach(0..<5) { index in
                            Circle()
                                .fill(selectedTab == index ? Color.white : Color.white.opacity(0.3))
                                .frame(width: selectedTab == index ? 9 : 6, height: selectedTab == index ? 9 : 6)
                                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: selectedTab)
                        }
                    }
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 20)
                            .fill(.ultraThinMaterial.opacity(0.5))
                            .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: -5)
                    )
                    .padding(.horizontal, 60)
                    .padding(.bottom, 8)
                }
            }
        }
    }
}
