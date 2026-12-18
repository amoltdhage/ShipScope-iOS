# Changelog

## 1.0.0 — 2026-12-19

- Initial release of ShipScope with the Blueprint design system (`#101312` dark / `#F4F3EF` light, hairline cards, amber highlighter, and docked non-overlapping `BlueprintTabBar`).
- **Crash Analyzer**: Classic `.crash` and single/two-part `.ips` JSON parser, `.fileImporter` (`.crash`, `.ips`, `.txt`), clipboard paste, 5 sample traces, severity meter, inline Swift runtime trap markers, copy/share export, and raw log disclosure.
- **Network Inspector**: `NetworkServiceProtocol`, `URLSessionNetworkService` (15s timeout), `MockNetworkService`, editable headers, JSON formatter, endpoint presets, 50-entry replay history, and shell-escaped `cURL` export.
- **Performance**: Live 1-second Mach/BSD and `ProcessInfo` sampling (`mach_task_basic_info`, `os_proc_available_memory`, `HOST_CPU_LOAD_INFO` deltas, thermal state, battery level) with 30-sample sparklines, peak tracking, simulator headroom handling, and `onAppear`/`onDisappear` task cancellation.
- **Accessibility**: Data-driven WCAG 2.1/2.2 self-audit, sRGB relative-luminance contrast calculator with `ColorPicker` wells and color swap, Dynamic Type preview (`12–60 pt`), and VoiceOver checklist.
- **Settings & Release Prep**: Persisted theme and log font scale, `AppIcon`, `LaunchBackground`, `PrivacyInfo.xcprivacy`, 19 unit tests, XCUITest suite, 6.9" screenshots, and App Store Connect metadata.
