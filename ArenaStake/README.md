# FAULT - PVP Money Game App

A Triumph-style competitive gaming platform for iOS 15+ where players can compete against each other for real money or in-app currency (coins/gold).

## Features

- **PVP Gaming**: Real-time multiplayer games against other players
- **Multiple Currency System**: 
  - 🪙 Coins - In-app currency for casual play
  - 👑 Gold - Premium currency with daily limits
  - 💵 Cash - Real money prizes
- **Game Modes**: Free, Practice, Amateur, Pro, and Elite tiers
- **Daily Rewards**: Login streaks, hourly bonuses, and achievement rewards
- **VIP System**: Progress-based rewards for active players
- **Results Tracking**: Full match history with detailed statistics

## Project Structure

```
FAULT/
├── FAULTApp.swift               # App entry point
├── Views/
│   ├── ContentView.swift        # Main tab navigation
│   ├── PlayView.swift           # Game selection & featured games
│   ├── GameDetailView.swift     # Individual game modes
│   ├── GamePlaceholderView.swift# Placeholder for game implementation
│   ├── ResultsView.swift        # Match history & stats
│   ├── RewardsView.swift        # Daily rewards & achievements
│   └── ProfileView.swift        # User profile & settings
├── Models/
│   ├── User.swift               # User data & UserManager
│   └── Game.swift               # Game, GameMode, Challenge models
├── Theme/
│   └── AppTheme.swift           # Colors, gradients, styles
└── Assets.xcassets/             # App icons & colors
```

## Color Scheme

- **Primary**: Blue (#007AFF)
- **Secondary**: Dark Blue (#0059D9)
- **Background**: Black/Dark Gray
- **Accent**: Light Blue (#4D9AFF)
- **Gold**: #FFD700 (for premium features)
- **Gems**: Purple (#CC33CC)
- **Cash**: Green (#33CC66)

## Requirements

- iOS 15.0+
- Xcode 15.0+
- Swift 5.9+

## Setup

1. Open the project in Xcode
2. Select your development team in Signing & Capabilities
3. Build and run on simulator or device

## Adding New Games

Each game should be implemented as a separate view that:

1. Conforms to the `GameMode` entry requirements
2. Implements matchmaking logic
3. Handles score tracking
4. Reports results back to `GameManager`

Use `GamePlaceholderView.swift` as a template:

```swift
struct YourGameView: View {
    let gameMode: GameMode
    @EnvironmentObject var gameManager: GameManager
    @EnvironmentObject var userManager: UserManager
    
    var body: some View {
        // Your game implementation
    }
}
```

## Bottom Navigation

- **Results** - Match history and statistics
- **Play** - Main game selection screen
- **Rewards** - Daily bonuses, achievements, VIP
- **Profile** - User profile, high scores, settings

## TODO

- [ ] Implement actual game logic for placeholders
- [ ] Add backend integration for multiplayer
- [ ] Integrate payment processing
- [ ] Add push notifications
- [ ] Implement leaderboards
- [ ] Add social features (friends, chat)
- [ ] App Store review compliance for real-money gaming

## License

Proprietary - All rights reserved
