# Today - Daily Mood Tracker

A minimal iOS app for tracking your daily mood on a 0-6 scale, inspired by Mindscapes with beautiful aurora backgrounds, glassmorphism design, and Apple WeatherKit integration.

## ✨ Features

### 📊 Dashboard (Default View)
- **Personalized greeting** with Bebas Neue font
- **Typewriter text effect** for time-of-day messages
- **Live weather** via Apple WeatherKit with your location
- **Today's rating card** with quick access
- **Recent days list** - tap any of the last 7 days to rate them
- **Week progress bar** showing last 7 days at a glance
- **Statistics cards** with weekly and monthly averages

### 📅 Calendar View
- **Year-at-a-glance** grid showing all 12 months
- **Color-coded days** matching your Mindscapes palette
- **Monthly averages** displayed on each month card
- **Swipeable navigation** between Dashboard and Calendar
- **Year picker** to view any year from 2020-2035

### 📱 Home Screen Widgets
- **Small Widget** (2x2): Today's rating with emoji
- **Medium Widget** (4x2): Today + week bar + average
- **Large Widget** (4x4): Full week breakdown with day labels
- **Auto-updates** at midnight every day
- **Same beautiful colors** as the main app

### 🔔 Daily Reminders
- **Morning reminder** at 10 AM: "How's your day going so far?"
- **Evening reminder** at 8 PM: "Take a moment to rate your day"
- **Smart notifications** only if you haven't rated yet
- **Easy to disable** in iOS Settings if you prefer

### 🎨 Three Beautiful Backgrounds
- **Aurora**: Flowing northern lights with purple/blue/teal gradients
- **Flowy**: Liquid wave background based on your recent ratings
- **Recents**: Scrolling color bands showing last 7 days
- Switch between them in Settings!

### ⚙️ Settings
- **Profile customization** with your name
- **Background selector** (Aurora/Flowy/Recents)
- **Reset option** to clear all ratings
- **Credits** to the amazing beta testers

## 🎯 Rating Scale

- 🤩 **Awesome** (6) - Green
- 😄 **Great** (5) - Medium Green  
- 😊 **Good** (4) - Light Green
- 🙂 **Alright** (3) - Lavender
- 😐 **Meh** (2) - Light Blue
- 😕 **Bad** (1) - Blue
- 😞 **Terrible** (0) - Purple

## 🚀 Setup Instructions

### Quick Start
1. Create new iOS App project named "Today"
2. Add all `.swift` files from this package
3. Follow `SETUP.md` for:
   - Bebas Neue font installation
   - WeatherKit capability setup
   - Info.plist configuration
4. Follow `WIDGET_SETUP.md` for:
   - Widget extension creation
   - App Groups setup
   - Widget sizes and layouts

### Requirements
- iOS 16.0+ (for WeatherKit)
- Xcode 14+
- Apple Developer account (for WeatherKit)
- Location permissions (optional)

### Optional Components
- **Font**: App works with system font if Bebas Neue not installed
- **Weather**: Shows cloud-slash icon if WeatherKit unavailable
- **Location**: Defaults to NYC if permission denied

## 📱 Navigation

The app uses swipeable TabView:
- **Swipe left** from Dashboard → Calendar
- **Swipe right** from Calendar → Dashboard
- Default view is Dashboard

## 📁 File Structure

```
TodayApp/
├── TodayApp.swift              # App entry point
├── ContentView.swift           # TabView with background switcher
├── DashboardView.swift         # Main view with weather & stats
├── CalendarView.swift          # Year grid with months
├── SettingsView.swift          # Settings with background picker
├── AnimatedBackgroundView.swift # Aurora effect
├── SharedStructs.swift         # Flowy/Recents backgrounds
├── WeatherViewModel.swift      # WeatherKit integration
├── DayRating.swift            # 0-6 rating enum
├── TodayWidget.swift          # Home screen widget (separate target)
├── Info.plist                 # Location & WeatherKit permissions
├── SETUP.md                   # Detailed setup instructions
├── WIDGET_SETUP.md            # Widget extension setup
└── README.md                  # This file
```

## 💾 Data Storage

All ratings stored locally via `UserDefaults` in JSON format. Data shared between views using the same storage key `"dailyRatings"`. No data leaves your device.

## 🎨 Design Features

✅ Animated backgrounds (3 styles!)  
✅ Bebas Neue font for headers  
✅ Typewriter text effect  
✅ Apple WeatherKit integration  
✅ Home screen widgets (3 sizes!)  
✅ Daily notifications (2x per day)  
✅ `.ultraThinMaterial` glassmorphism cards  
✅ Purple → Blue → Green color gradient  
✅ Soft shadows (`radius: 15, x: 0, y: 8`)  
✅ White text on dark backgrounds  
✅ Swipeable navigation  
✅ Tap any day to rate it (dashboard + calendar)  

## 🙏 Credits

Special thanks to:
- **Alvaro M. Guzmán**
- **Colin J. Dowd**
- **Ricardo A. Marques**

This project would not be the same without you!

## 🔮 Future Ideas

- Notes/journal entries per day
- Best/Worst day markers
- Streak tracking
- Export to CSV
- Home screen widgets
- Charts and visualizations
- Custom color palettes
- Photo attachments

## 📄 License

Personal project - feel free to use and modify!
