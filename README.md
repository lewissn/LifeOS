# LifeOS

A quiet personal operating system. Not productivity software. A pattern observer, reflection engine, and morning compass.

**V0.1** — iPhone-only — Local-only — Design direction: Constellation Calm

---

## Setup

### Requirements

- Xcode 26+
- iOS 26 SDK
- macOS Tahoe
- iPhone with Apple Intelligence enabled (for Foundation Models)
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (recommended for project generation)

### Generate Xcode Project

```bash
brew install xcodegen
xcodegen generate
open LifeOS.xcodeproj
```

### Manual Setup (without XcodeGen)

1. Open Xcode → File → New → Project → iOS App
2. Product Name: **LifeOS**, Interface: **SwiftUI**, Storage: **SwiftData**
3. Set deployment target to **iOS 26.0**
4. Drag the `LifeOS/` source folder into the project navigator
5. Add capabilities: **HealthKit** (read sleep analysis)
6. Set Info.plist to `LifeOS/Resources/Info.plist`
7. Set entitlements to `LifeOS/Resources/LifeOS.entitlements`
8. Lock orientation to **Portrait only**

### Capabilities Required

| Capability | Purpose |
|---|---|
| HealthKit | Sleep data import |
| Face ID | Device authentication |
| AlarmKit | Wake alarm scheduling |

---

## Architecture

```
Layer 1: Deterministic Core (Truth Engine)
  → Sleep baseline, debt, fragmentation, mood trend, theme frequency

Layer 2: AI Expression Layer (Tone Engine)
  → Dream condensation, theme suggestion, morning orientation, weekly summary
```

AI never computes truth. AI only expresses it.

---

## File Structure

```
LifeOS/
├── App/
│   ├── LifeOSApp.swift          # Entry point, auth gate, HealthKit init
│   └── ContentView.swift         # Horizontal pager navigation
├── Models/
│   ├── SleepSession.swift        # SwiftData: sleep duration, debt, fragmentation
│   ├── DreamEntry.swift          # SwiftData: dream text, condensed, themes
│   ├── ThemeTag.swift            # SwiftData: theme name, frequency
│   ├── WakeState.swift           # SwiftData: mood score, morning state
│   └── MorningState.swift        # Enum: clear, light, heavy, fragmented...
├── Services/
│   ├── HealthKitService.swift    # Sleep data import from HealthKit
│   ├── SleepIntelligenceEngine.swift  # Baseline, debt, fragmentation, stability
│   ├── MorningStateComputer.swift     # Deterministic state classification
│   ├── AIExpressionEngine.swift       # Foundation Models integration
│   ├── AuthenticationService.swift    # FaceID / passcode
│   └── AlarmService.swift             # AlarmKit scheduling
├── Views/
│   ├── Morning/
│   │   ├── MorningView.swift     # 3 elements: indicator, orientation, mood
│   │   ├── MoodSlider.swift      # Single-gesture mood capture
│   │   └── StateIndicator.swift  # Tiny dot + label
│   ├── Dream/
│   │   └── DreamEntryView.swift  # Text entry, AI condense, theme chips
│   ├── Data/
│   │   └── DataView.swift        # Sleep metrics, mood bars, navigation
│   ├── Weekly/
│   │   └── WeeklySummaryView.swift  # Stats + AI paragraph
│   ├── Constellation/
│   │   └── ConstellationView.swift  # Force-directed theme graph
│   └── Alarm/
│       └── AlarmView.swift       # Time picker, set/cancel
├── Design/
│   └── LifeOSTheme.swift         # Colors, typography, spacing, animation
└── Resources/
    ├── Assets.xcassets/
    ├── Info.plist
    └── LifeOS.entitlements
```

---

## Design Principles

- Near-black background (#0A0A0F)
- Desaturated indigo accent (#5B5B8A)
- SF Pro, light weight, generous spacing
- Hairline dividers, no shadows, no cards
- If it feels like a productivity app, it failed
- If it feels quiet and intelligent, it succeeded

---

## Privacy

- FaceID required at launch
- All data stored locally (SwiftData)
- No cloud sync, no analytics, no background harvesting
- This app belongs to the user only
