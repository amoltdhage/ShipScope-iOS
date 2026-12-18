import Darwin
import Foundation
import ShipScopeCore
import UIKit

@Observable
@MainActor
final class DeviceMetricsMonitor {
    var residentMemoryMB: Double = 0
    var availableMemoryMB: Double = 0
    var cpuUsagePercent: Double = 0
    var batteryLevelPercent: Double?
    var batteryStateLabel: String = "Unknown"
    var thermalState: ProcessInfo.ThermalState = .nominal
    var isSampling: Bool = false
    var sampleCount: Int = 0
    var lastUpdated: Date?

    private var samplingTask: Task<Void, Never>?
    private var previousCPUTicks: (user: UInt32, system: UInt32, idle: UInt32, nice: UInt32)?

    var guidance: MemoryGuidance {
        MemoryPressureAdvisor.evaluate(
            residentMB: residentMemoryMB,
            availableMB: availableMemoryMB
        )
    }

    func startSampling() {
        guard samplingTask == nil else { return }
        UIDevice.current.isBatteryMonitoringEnabled = true
        isSampling = true
        captureSample()

        samplingTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { break }
                self?.captureSample()
            }
        }
    }

    func stopSampling() {
        samplingTask?.cancel()
        samplingTask = nil
        UIDevice.current.isBatteryMonitoringEnabled = false
        isSampling = false
    }

    private func captureSample() {
        residentMemoryMB = Self.readResidentMemoryMB()
        availableMemoryMB = Double(os_proc_available_memory()) / (1024.0 * 1024.0)
        cpuUsagePercent = readCPUUsageDeltaPercent()
        thermalState = ProcessInfo.processInfo.thermalState

        let rawBattery = UIDevice.current.batteryLevel
        batteryLevelPercent = rawBattery >= 0 ? Double(rawBattery * 100.0) : nil
        batteryStateLabel = Self.describeBatteryState(UIDevice.current.batteryState)

        sampleCount += 1
        lastUpdated = Date()
    }

    private static func readResidentMemoryMB() -> Double {
        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size / MemoryLayout<integer_t>.size)
        let kerr = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), intPtr, &count)
            }
        }
        guard kerr == KERN_SUCCESS else { return 0 }
        return Double(info.resident_size) / (1024.0 * 1024.0)
    }

    private func readCPUUsageDeltaPercent() -> Double {
        var loadInfo = host_cpu_load_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info_data_t>.stride / MemoryLayout<integer_t>.stride)
        let kerr = withUnsafeMutablePointer(to: &loadInfo) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, intPtr, &count)
            }
        }
        guard kerr == KERN_SUCCESS else { return 0 }

        let current = (
            user: loadInfo.cpu_ticks.0,
            system: loadInfo.cpu_ticks.1,
            idle: loadInfo.cpu_ticks.2,
            nice: loadInfo.cpu_ticks.3
        )
        defer { previousCPUTicks = current }

        guard let prev = previousCPUTicks else {
            let total = Double(current.user + current.system + current.idle + current.nice)
            guard total > 0 else { return 0 }
            return (Double(current.user + current.system + current.nice) / total) * 100.0
        }

        let dUser = Double(current.user &- prev.user)
        let dSys = Double(current.system &- prev.system)
        let dIdle = Double(current.idle &- prev.idle)
        let dNice = Double(current.nice &- prev.nice)
        let total = dUser + dSys + dIdle + dNice
        guard total > 0 else { return 0 }
        return min(max(((dUser + dSys + dNice) / total) * 100.0, 0), 100)
    }

    private static func describeBatteryState(_ state: UIDevice.BatteryState) -> String {
        switch state {
        case .charging: "Charging"
        case .full: "Full"
        case .unplugged: "Unplugged"
        case .unknown: "Simulator / Unknown"
        @unknown default: "Unknown"
        }
    }
}
