import XCTest
@testable import ShipScopeCore

final class CrashLogParserTests: XCTestCase {
    private let parser = CrashLogParser()

    func testParsesAllFiveSampleCrashes() throws {
        let expectedKinds: [String: CrashKind] = [
            "force-unwrap": .badInstruction,
            "bad-access": .badAccess,
            "unrecognized-selector": .breakpoint,
            "watchdog": .watchdog,
            "jetsam": .oom
        ]

        for sample in SampleCrashes.all {
            let result = parser.parse(sample.log)
            let report = try result.get()
            XCTAssertEqual(report.kind, expectedKinds[sample.id], "Unexpected kind for \(sample.id)")
            XCTAssertEqual(report.processName, "ShopMate")
            XCTAssertFalse(report.threads.isEmpty, "Expected threads for \(sample.id)")
            XCTAssertGreaterThanOrEqual(report.kind.causesAndFixes.count, 3)
            XCTAssertGreaterThanOrEqual(report.severityScore, 40)
            XCTAssertLessThanOrEqual(report.severityScore, 100)
        }
    }

    func testForceUnwrapFrameDetailsAndSwiftTrap() throws {
        let report = try parser.parse(SampleCrashes.forceUnwrap).get()
        XCTAssertEqual(report.pid, "4312")
        XCTAssertEqual(report.crashedThreadIndex, 0)

        let topFrame = try XCTUnwrap(report.crashedThread?.frames.first)
        XCTAssertEqual(topFrame.binary, "ShopMate")
        XCTAssertEqual(topFrame.symbol, "CartViewController.applyDiscount()")
        XCTAssertEqual(topFrame.offset, "344")
        XCTAssertEqual(topFrame.location, "CartViewController.swift:87")
        XCTAssertTrue(topFrame.isAppBinary)
        XCTAssertTrue(topFrame.isSwiftRuntimeTrap)
    }

    func testUnrecognizedSelectorCapturesASI() throws {
        let report = try parser.parse(SampleCrashes.unrecognizedSelector).get()
        XCTAssertEqual(report.kind, .breakpoint)
        let asi = try XCTUnwrap(report.applicationSpecificInfo)
        XCTAssertTrue(asi.contains("NSInvalidArgumentException"))
        XCTAssertTrue(asi.contains("unrecognized selector"))
    }

    func testParsesTwoPartIPSFormat() throws {
        let ips = """
        {"app_name":"ShipScope","timestamp":"2026-12-19 10:00:00 +0530","os_version":"iPhone OS 18.2 (22C152)"}
        {
          "procName": "ShipScope",
          "pid": 512,
          "modelCode": "iPhone16,1",
          "faultingThread": 0,
          "exception": {
            "type": "EXC_BAD_ACCESS",
            "signal": "SIGSEGV",
            "codes": "KERN_INVALID_ADDRESS at 0x0"
          },
          "usedImages": [
            { "name": "ShipScope" },
            { "name": "UIKitCore" }
          ],
          "threads": [
            {
              "triggered": true,
              "frames": [
                {
                  "imageIndex": 0,
                  "symbol": "CrashLogParser.parse(_:)",
                  "symbolLocation": 120,
                  "imageOffset": 4096,
                  "sourceFile": "CrashLogParser.swift",
                  "sourceLine": 18
                }
              ]
            }
          ]
        }
        """

        let report = try parser.parse(ips).get()
        XCTAssertEqual(report.processName, "ShipScope")
        XCTAssertEqual(report.pid, "512")
        XCTAssertEqual(report.kind, .badAccess)
        XCTAssertEqual(report.crashedThread?.frames.first?.binary, "ShipScope")
        XCTAssertEqual(report.crashedThread?.frames.first?.location, "CrashLogParser.swift:18")
    }

    func testEmptyAndMalformedInputReturnTypedErrors() {
        XCTAssertEqual(parser.parse("   \n\t "), .failure(.emptyInput))
        XCTAssertEqual(parser.parse("hello world this is not a crash log"), .failure(.unrecognizedFormat))
        XCTAssertEqual(parser.parse("{invalid json"), .failure(.unrecognizedFormat))
    }

    func testFormattedExportIncludesKeyDiagnostics() throws {
        let report = try parser.parse(SampleCrashes.watchdog).get()
        let exported = report.formattedExport()
        XCTAssertTrue(exported.contains("ShopMate [8800]"))
        XCTAssertTrue(exported.contains("Watchdog Timeout"))
        XCTAssertTrue(exported.contains("SyncEngine.waitForAllResponses()"))
    }
}
