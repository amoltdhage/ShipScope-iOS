import Foundation

/// Curated sample crash logs covering the crash classes an iOS engineer meets
/// in production. Each one teaches a different debugging skill.
public enum SampleCrashes {

    public struct Sample: Identifiable, Sendable {
        public let id: String
        public let name: String
        public let subtitle: String
        public let log: String

        public init(id: String, name: String, subtitle: String, log: String) {
            self.id = id
            self.name = name
            self.subtitle = subtitle
            self.log = log
        }
    }

    public static let all: [Sample] = [
        Sample(
            id: "force-unwrap",
            name: "Force unwrap of nil",
            subtitle: "EXC_BAD_INSTRUCTION · SIGILL",
            log: forceUnwrap
        ),
        Sample(
            id: "bad-access",
            name: "Use-after-free (EXC_BAD_ACCESS)",
            subtitle: "EXC_BAD_ACCESS · SIGSEGV",
            log: badAccess
        ),
        Sample(
            id: "unrecognized-selector",
            name: "Unrecognized selector",
            subtitle: "EXC_BREAKPOINT · NSInvalidArgumentException",
            log: unrecognizedSelector
        ),
        Sample(
            id: "watchdog",
            name: "Main-thread watchdog kill",
            subtitle: "0x8badf00d · RUNNINGBOARD",
            log: watchdog
        ),
        Sample(
            id: "jetsam",
            name: "Jetsam / Out of memory",
            subtitle: "Namespace JETSAM · phys_footprint",
            log: jetsam
        )
    ]

    public static let forceUnwrap = """
    Incident Identifier: 8F3A9C1E-2B47-4D9E-A1F0-SAMPLE-0001
    Date/Time:           2026-12-19 09:41:00.123 +0530
    Hardware Model:      iPhone15,2
    Process:             ShopMate [4312]
    Path:                /private/var/containers/Bundle/Application/ShopMate.app/ShopMate
    OS Version:          iOS 18.2 (22C152)

    Exception Type:  EXC_BAD_INSTRUCTION (SIGILL)
    Exception Codes: 0x0000000000000001, 0x0000000000000000
    Termination Reason: Namespace SIGNAL, Code 0x4 Signal 4

    Thread 0 Crashed:
    0   ShopMate                     0x0000000104a3b000 CartViewController.applyDiscount() + 344 (CartViewController.swift:87)
    1   ShopMate                     0x0000000104a3a100 CartViewController.viewDidLoad() + 96
    2   UIKitCore                    0x0000000185b6b2a4 -[UIViewController _sendViewDidLoadWithAppearanceProxyObjectTaggingEnabled] + 108
    3   ShopMate                     0x0000000104a39e00 main + 64
    4   dyld                         0x00000001a4c2b000 start + 2000

    Thread 1:
    0   libsystem_kernel.dylib       0x00000001a3f00000 kevent + 8
    1   libdispatch.dylib            0x00000001a3d10000 _dispatch_source_invoke + 100
    """

    public static let badAccess = """
    Incident Identifier: 8F3A9C1E-2B47-4D9E-A1F0-SAMPLE-0002
    Date/Time:           2026-12-19 14:22:41.987 +0530
    Hardware Model:      iPad14,1
    Process:             ShopMate [9917]
    OS Version:          iOS 17.5 (21F90)

    Exception Type:  EXC_BAD_ACCESS (SIGSEGV)
    Exception Codes: KERN_INVALID_ADDRESS at 0x0000000000000010
    Exception Subcode: KERN_INVALID_ADDRESS

    Thread 2 Crashed:
    0   ShopMate                     0x0000000106b22000 ProductCache.evictOldest() + 220 (ProductCache.swift:142)
    1   ShopMate                     0x0000000106b21000 ProductCache.timerFired() + 44
    2   Foundation                   0x0000000184a10000 __NSFireTimer + 68
    3   CoreFoundation               0x0000000182c00000 __CFRUNLOOP_IS_CALLING_OUT_TO_A_TIMER_CALLBACK_FUNCTION__ + 28

    Thread 0:
    0   libsystem_kernel.dylib       0x00000001a3f00000 mach_msg_trap + 8
    1   CoreFoundation               0x0000000182c00000 __CFRunLoopServiceMachPort + 196
    """

    public static let unrecognizedSelector = """
    Incident Identifier: 8F3A9C1E-2B47-4D9E-A1F0-SAMPLE-0003
    Date/Time:           2026-12-19 18:03:12.450 +0530
    Hardware Model:      iPhone14,7
    Process:             ShopMate [2101]
    OS Version:          iOS 18.1 (22B83)

    Exception Type:  EXC_BREAKPOINT (SIGTRAP)
    Exception Codes: 0x0000000000000001

    Application Specific Information:
    *** Terminating app due to uncaught exception 'NSInvalidArgumentException',
    reason: '-[CartViewController tableView:numberOfRowsInSection:]:
    unrecognized selector sent to instance 0x105a2b400'

    Thread 0 Crashed:
    0   CoreFoundation               0x0000000182c00000 __exceptionPreprocess + 172
    1   libobjc.A.dylib              0x0000000182a10000 objc_exception_throw + 56
    2   CoreFoundation               0x0000000182c00000 -[NSObject(NSObject) doesNotRecognizeSelector:] + 100
    3   UIKitCore                    0x0000000185b6b2a4 -[UITableView _numberOfRowsInSection:] + 60
    4   ShopMate                     0x0000000104a3b000 CartViewController.reloadCart() + 180
    """

    public static let watchdog = """
    Incident Identifier: 8F3A9C1E-2B47-4D9E-A1F0-SAMPLE-0004
    Date/Time:           2026-12-19 07:58:59.000 +0530
    Hardware Model:      iPhone15,3
    Process:             ShopMate [8800]
    OS Version:          iOS 18.2 (22C152)

    Exception Type:  EXC_CRASH (SIGKILL)
    Termination Reason: Namespace RUNNINGBOARD, Code 0xdead10cc
    Termination Description: code 0x8badf00d — scene-create watchdog transgression

    Thread 0 Crashed:
    0   libsystem_kernel.dylib       0x00000001a3f00000 __psynch_cvwait + 8
    1   ShopMate                     0x0000000104a3c000 SyncEngine.waitForAllResponses() + 300 (SyncEngine.swift:61)
    2   ShopMate                     0x0000000104a3b000 AppDelegate.application(_:didFinishLaunching:) + 220
    3   UIKitCore                    0x0000000185b6b2a4 -[UIApplication _runWithMainScene:] + 1200
    """

    public static let jetsam = """
    Incident Identifier: 8F3A9C1E-2B47-4D9E-A1F0-SAMPLE-0005
    Date/Time:           2026-12-19 21:14:03.700 +0530
    Hardware Model:      iPhone13,1
    Process:             ShopMate [7714]
    OS Version:          iOS 17.1 (21B51)

    Exception Type:  EXC_CRASH (SIGKILL)
    Termination Reason: Namespace JETSAM, Code 0x2
    Jetsam Event: per-process-limit — phys_footprint exceeded 1GB

    Thread 0:
    0   libsystem_kernel.dylib       0x00000001a3f00000 mach_msg_trap + 8
    1   UIKitCore                    0x0000000185b6b2a4 -[UIApplication _run] + 660

    Thread 12:
    0   ImageIO                      0x0000000186c00000 CGImageProviderDecode + 300
    1   ShopMate                     0x0000000104a3d000 ProductImageLoader.decodeFullResolution() + 96 (ProductImageLoader.swift:55)
    """
}
