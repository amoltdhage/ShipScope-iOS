# App Store Connect Metadata — ShipScope

## Listing

- **Name:** ShipScope — iOS Debug Toolkit
- **Subtitle:** Crash logs, network, a11y
- **Category:** Developer Tools
- **Price:** Free
- **Privacy Nutrition Label:** Data Not Collected

## Keywords

```
crash log,debugger,xcode,network inspector,wcag,accessibility,ios developer,stack trace
```

## Description

ShipScope puts an offline iOS debugging bench in your pocket.

- **Crash Analyzer:** Paste an Apple `.crash` log or `.ips` JSON payload—or pick from five curated production traces—to inspect the faulting thread, Mach exception classification, Swift runtime trap markers, and targeted remediation steps.
- **Network Inspector:** Build `GET`, `POST`, `PUT`, and `DELETE` requests with custom headers and JSON bodies, inspect status families and latency, export `cURL` commands, and replay recent requests.
- **Performance Monitor:** Watch resident footprint, available Jetsam headroom, CPU load deltas, and thermal state in real time using public Mach and `ProcessInfo` APIs.
- **Accessibility Auditor:** Verify contrast ratios using the exact WCAG 2.1/2.2 relative-luminance formula, preview Dynamic Type scaling up to AX5, and review practical VoiceOver checks.

Built 100% offline in pure SwiftUI with no accounts, no tracking, and no third-party SDKs.

## App Review Notes

- Open the **Crashes** tab and tap any row under **Sample Traces** (e.g., *Force unwrap of nil*) to view a full parsed crash report immediately.
- No login or external backend is required; **Network** requests are strictly user-initiated.

## 6.9" Screenshots (Dark Theme)

Captured in [`docs/screenshots/`](screenshots/):

1. `01-crash-report.png` — Parsed `ShopMate [4312]` report showing `EXC_BAD_INSTRUCTION · Critical`, severity meter, explanation, and fixes.
2. `02-crash-analyzer.png` — Crash Analyzer input terminal and 5 sample traces.
3. `03-network-inspector.png` — Network Inspector request builder, endpoint presets, and replay history.
4. `04-performance.png` — Live Memory, 30s CPU/Memory sparklines, Power & Thermal, and Lifecycle sampling cards.
5. `05-accessibility.png` — WCAG Self-Audit pass summary (`6 Pass`, `0 Fail`) and criteria breakdown.
6. `06-settings.png` — Theme/log size controls, live monospace preview, and engineering summary.
