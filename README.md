# Speed Tracker iOS App

A native iOS app that tracks your speed using GPS with background tracking and Live Activity support.

## Features

- 📍 **Real-time GPS Speed Tracking** - Accurate speed measurement using CoreLocation
- 🔄 **Background Tracking** - Continue tracking when the app is minimized
- 📱 **Live Activity & Dynamic Island** - See your speed on the lock screen and Dynamic Island
- 📊 **Statistics Dashboard** - Current, max, and average speed display
- 📈 **Speed Graph** - Visual representation of speed over time
- 🔄 **Unit Toggle** - Switch between km/h and mph

## Requirements

- iOS 17.0+
- Xcode 15.0+
- Swift 5.9+
- iPhone with GPS capability

## Project Structure

```
SpeedTracker/
├── App/
│   └── SpeedTrackerApp.swift          # App entry point
├── Views/
│   ├── ContentView.swift              # Main dashboard
│   ├── SpeedometerView.swift          # Current speed display
│   ├── StatsCardView.swift            # Max/Avg speed cards
│   ├── SpeedGraphView.swift           # Speed over time chart
│   └── TrackingButton.swift           # Start/Stop button
├── ViewModels/
│   └── SpeedTrackingViewModel.swift   # Main business logic
├── Models/
│   ├── SpeedRecord.swift              # Speed data point model
│   ├── TrackingSession.swift          # Session data model
│   └── SpeedTrackerWidgetsAttributes.swift # Live Activity attributes
├── Services/
│   ├── LocationManager.swift          # Core Location wrapper
│   └── LiveActivityManager.swift      # Live Activity handling
├── Assets.xcassets/
└── Info.plist

SpeedTrackerWidgets/
├── SpeedTrackerWidgetsBundle.swift
├── SpeedTrackerWidgetsLiveActivity.swift
├── SpeedTrackerWidgetsAttributes.swift
├── Assets.xcassets/
└── Info.plist
```

## Setup

1. Open `SpeedTracker.xcodeproj` in Xcode
2. Select your development team in Signing & Capabilities
3. Update the Bundle Identifier if needed
4. Build and run on a physical device (GPS requires real hardware)

## Capabilities Required

The following capabilities are configured in the project:

- **Background Modes**: Location updates
- **Push Notifications**: Required for Live Activities

## Permissions

The app requests the following permissions:

- **Location When In Use**: For basic speed tracking
- **Location Always**: For background tracking with Live Activity

## Usage

1. Launch the app
2. Grant location permissions when prompted
3. Tap "Start Tracking" to begin
4. The app will display your current speed, max speed, and average speed
5. A Live Activity will appear on your lock screen showing the current speed
6. Tap "Stop Tracking" to end the session

## Technical Notes

- Speed is obtained directly from `CLLocation.speed` (meters per second)
- Background location updates are enabled with `allowsBackgroundLocationUpdates = true`
- Live Activities use ActivityKit to display speed on the lock screen
- Swift Charts is used for the speed graph visualization

## License

MIT License
