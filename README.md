# ShipScope

An offline iOS diagnostics toolkit built in Swift 6 and SwiftUI with zero third-party dependencies.

ShipScope combines five day-to-day engineering tools inside a dark-first **Blueprint** interface (`#101312` canvas, 1pt `#2B3230` hairlines, monospace data readouts, and an amber `#F2C94C` primary accent) designed to pass its own WCAG 2.1/2.2 AA contrast audit.

## Screens & Capabilities

| Tab | Screen | What It Does | Key Implementation |
| --- | --- | --- | --- |
| **Crashes** | Crash Analyzer | Parses classic Apple `.crash` logs and single/two-part `.ips` JSON reports into exception classifications, severity scores (`0–100`), Swift runtime trap markers, and remediation steps. Includes `.crash`/`.ips`/`.txt` import, clipboard paste, 5 sample traces, copy, share export, and raw log inspection. | [`CrashLogParser.swift`](ShipScopeCore/CrashAnalyzer/CrashLogParser.swift), [`CrashAnalyzerView.swift`](ShipScope/Features/CrashAnalyzer/CrashAnalyzerView.swift), [`CrashReportView.swift`](ShipScope/Features/CrashAnalyzer/CrashReportView.swift) |
| **Network** | Network Inspector | Builds `GET`, `POST`, `PUT`, and `DELETE` requests with editable headers, JSON formatter, quick endpoint presets, color-coded status-family chips, response header/body inspection, shell-escaped `cURL` export, and a 50-entry in-memory replay history. | [`NetworkService.swift`](ShipScopeCore/Network/NetworkService.swift), [`NetworkModels.swift`](ShipScopeCore/Network/NetworkModels.swift), [`NetworkInspectorView.swift`](ShipScope/Features/Network/NetworkInspectorView.swift) |
| **Metrics** | Performance | Samples resident memory (`mach_task_basic_info`), Jetsam headroom (`os_proc_available_memory`), delta host CPU load (`HOST_CPU_LOAD_INFO`), battery state, and `ProcessInfo.thermalState` every 1 second with 30-sample sparklines and strict `onAppear`/`onDisappear` task cancellation. | [`DeviceMetricsMonitor.swift`](ShipScope/Features/Performance/DeviceMetricsMonitor.swift), [`MemoryPressureAdvisor.swift`](ShipScopeCore/Performance/MemoryPressureAdvisor.swift), [`PerformanceView.swift`](ShipScope/Features/Performance/PerformanceView.swift) |
| **Audit** | Accessibility | Runs a live WCAG self-audit against ShipScope's color tokens, provides an sRGB relative-luminance contrast calculator (`ColorPicker` + hex + swap), previews Dynamic Type from `12 pt` to `60 pt` (`xSmall`–`AX5`), and lists VoiceOver testing checks. | [`ContrastCalculator.swift`](ShipScopeCore/Accessibility/ContrastCalculator.swift), [`AccessibilityAuditor.swift`](ShipScopeCore/Accessibility/AccessibilityAuditor.swift), [`AccessibilityView.swift`](ShipScope/Features/Accessibility/AccessibilityView.swift) |
| **Settings** | Settings | Persists theme preference (`System`, `Dark`, `Light`), monospace log scale (`Small`, `Medium`, `Large`), sample hint reset, engineering notes, and privacy summary (`Data Not Collected`). | [`SettingsView.swift`](ShipScope/Features/Settings/SettingsView.swift), [`Theme.swift`](ShipScope/App/Theme.swift) |

> **Simulator note:** On the iOS Simulator, `os_proc_available_memory()` returns `0` and `UIDevice.current.batteryLevel` returns `-1`. `DeviceMetricsMonitor` detects this and displays `Simulator` / `Unbounded` headroom and `N/A` battery instead of raising a false Jetsam warning; physical hardware reports live values.

## Project Structure

```text
ShipScope-iOS/
├── Package.swift                             # Swift 6.0 package exporting ShipScopeCore (iOS 17+ / macOS 14+)
├── ShipScopeCore/                            # Pure-Foundation domain logic (zero UIKit/SwiftUI imports)
│   ├── CrashAnalyzer/                        # CrashLogParser, CrashReport, SampleCrashes
│   ├── Network/                              # NetworkServiceProtocol, URLSession & Mock impls, RequestHistoryStore
│   ├── Performance/                          # MemoryPressureAdvisor
│   └── Accessibility/                        # ContrastCalculator, AccessibilityAuditor
├── ShipScope/                                # iOS 17+ SwiftUI app target
│   ├── App/                                  # ShipScopeApp, RootTabView (docked BlueprintTabBar), Theme, Components
│   ├── Features/                             # CrashAnalyzer, Network, Performance, Accessibility, Settings
│   ├── Shared/Extensions/                    # Color+Hex, Haptics, View+Keyboard
│   └── Resources/                            # Assets.xcassets (AppIcon, LaunchBackground), Info.plist, PrivacyInfo.xcprivacy
├── ShipScopeTests/                           # XCTest suite for ShipScopeCore (runs via swift test and Xcode)
├── ShipScopeUITests/                         # XCUITest suite (tab selection, non-overlap layout, sticky nav, sample crash flow)
├── docs/
│   ├── APP_STORE_METADATA.md                 # App Store Connect copy, keywords, review notes
│   └── screenshots/                          # 6.9" simulator captures (iPhone 18 Pro Max)
└── .github/workflows/ci.yml                  # CI workflow running swift test + iOS build-for-testing
```

Keeping `ShipScopeCore` free of UIKit and SwiftUI allows all parsers, contrast math, memory thresholds, and HTTP/cURL logic to execute directly on macOS via `swift test` in milliseconds as well as inside the iOS test target.

## Getting Started

### Requirements
- Xcode 16 or newer (verified on Xcode 27.2 / Swift 6.4.2, `SWIFT_STRICT_CONCURRENCY = complete`)
- iOS 17.0+ Simulator or device

### Run in Xcode
1. Open `ShipScope.xcodeproj`.
2. Select the **ShipScope** scheme and an iOS 17+ Simulator (e.g., **iPhone 18 Pro** or **iPhone 18 Pro Max**).
3. Press `Cmd + R` to run, or `Cmd + U` to run both `ShipScopeTests` and `ShipScopeUITests`.
   - For physical device builds, set your Development Team under **ShipScope → Signing & Capabilities**.

### Run from Terminal

```bash
# Run ShipScopeCore unit tests on macOS (19 tests)
swift test

# Build and run all iOS unit + UI tests on Simulator
xcodebuild \
  -project ShipScope.xcodeproj \
  -scheme ShipScope \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro Max' \
  test
```

## Privacy & Release Discipline

- **Privacy:** All crash parsing, contrast calculations, and metric sampling run locally on-device. Network requests go only to URLs explicitly entered by the user. [`PrivacyInfo.xcprivacy`](ShipScope/Resources/PrivacyInfo.xcprivacy) declares `NSPrivacyTracking = false`, no collected data types, and `NSPrivacyAccessedAPICategoryUserDefaults` (`CA92.1`) for persisted theme and log-scale preferences.
- **Release Cadence:** Weekly Wednesday TestFlight release candidate after `swift test`, Xcode Accessibility Inspector verification, and `ShipScopeUITests`, promoted to App Store submission after one clean RC cycle.
