# ShipScope

An offline-first iOS debugging toolkit written in Swift 6 and SwiftUI. Built around a dark technical-instrument aesthetic ("Blueprint") with zero third-party dependencies.

## Features

- **Crash Analyzer**: Parses classic Apple `.crash` reports and two-part `.ips` JSON payloads into plain-language exception explanations, severity scores, Swift runtime trap markers, and remediation checklists. Ships with 5 production-style sample traces and `.crash`/`.ips`/`.txt` file import.
- **Network Inspector**: Request builder (`GET`, `POST`, `PUT`, `DELETE`) with editable headers, JSON formatter, status-family chips, response header/body inspection, shell-escaped `cURL` export, and a 50-entry in-memory replay log behind `NetworkServiceProtocol`.
- **Performance**: Live 1-second sampling via public Mach/BSD and `ProcessInfo` APIs (`mach_task_basic_info`, `os_proc_available_memory`, `HOST_CPU_LOAD_INFO` tick deltas, thermal state, battery level) with explicit `onAppear`/`onDisappear` task cancellation.
- **Accessibility**: Data-driven WCAG 2.1/2.2 AA self-audit against ShipScope's own color tokens, interactive sRGB relative-luminance contrast calculator, Dynamic Type slider (`12–60 pt`), and VoiceOver inspection notes.
- **Settings**: Persisted color scheme (`System`, `Dark`, `Light`), monospace log sizing, and privacy/architecture notes.

## Architecture

```
ShipScope-iOS/
├── Package.swift                 # Pure-Foundation ShipScopeCore package (iOS 17+ / macOS 14+)
├── ShipScopeCore/                # Unit-testable parsers, advisors, contrast math, HTTP client
├── ShipScope/                    # SwiftUI app target (Blueprint theme, 5 feature modules)
├── ShipScopeTests/               # XCTest suite for ShipScopeCore
├── ShipScopeUITests/             # XCUITest launch, tab navigation, and sample crash smoke tests
└── docs/APP_STORE_METADATA.md    # App Store Connect copy and release checklist
```

Pure logic lives in `ShipScopeCore` with zero UIKit/SwiftUI imports so tests execute directly on macOS via `swift test` as well as inside the Xcode iOS test target.

## Running & Testing

```bash
# Run ShipScopeCore unit tests on macOS
swift test

# Build the iOS app and test bundles for iOS Simulator
xcodebuild -project ShipScope.xcodeproj -scheme ShipScope -destination 'generic/platform=iOS Simulator' build-for-testing
```

Open `ShipScope.xcodeproj` in Xcode 16+ (tested with Xcode 27.2 / Swift 6.4) and run the `ShipScope` scheme on an iOS 17+ simulator or device.

## Release Cadence

- **TestFlight RC**: Tagged and uploaded every Wednesday after running `swift test`, Xcode Accessibility Inspector audit, and `ShipScopeUITests`.
- **App Store Submission**: Promoted after one full clean RC cycle with no regressions.
- **Privacy**: Zero analytics, zero third-party SDKs, `Data Not Collected` (`PrivacyInfo.xcprivacy` declares only `UserDefaults` reason `CA92.1` for persisted theme and log scale).
