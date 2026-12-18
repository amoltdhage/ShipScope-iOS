# Changelog

## 1.0.0 — 2026-12-19

- Initial release of ShipScope with the Blueprint design system.
- Added Crash Analyzer supporting classic `.crash` and `.ips` JSON reports, `.fileImporter`, 5 sample crashes, and formatted report sharing.
- Added Network Inspector with `NetworkServiceProtocol`, `URLSessionNetworkService`, `MockNetworkService`, 50-entry history replay, and `cURL` export.
- Added live Performance telemetry (`mach_task_basic_info`, `os_proc_available_memory`, `HOST_CPU_LOAD_INFO`, `ProcessInfo.thermalState`) with lifecycle-scoped sampling.
- Added Accessibility suite with live WCAG self-audit, sRGB relative-luminance contrast calculator, Dynamic Type preview, and VoiceOver checklist.
- Added Settings persistence, `PrivacyInfo.xcprivacy`, unit tests, and XCUITest smoke suite.
