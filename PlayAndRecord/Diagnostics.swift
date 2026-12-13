import Darwin
import Foundation

/// Session-local measurements only. No positions, identities, files or telemetry.
struct LabMetrics {
    private var cold: [Double] = []
    private var warm: [Double] = []
    private var evaluations: [Double] = []
    private var saves: [Double] = []
    private var firstReply = true

    mutating func exited() { firstReply = true }

    mutating func reply(since start: ContinuousClock.Instant) {
        if firstReply { cold.append(Self.ms(start)) }
        else { warm.append(Self.ms(start)) }
        firstReply = false
    }

    mutating func score(since start: ContinuousClock.Instant) { evaluations.append(Self.ms(start)) }
    mutating func saved(since start: ContinuousClock.Instant) { saves.append(Self.ms(start)) }

    private static func ms(_ start: ContinuousClock.Instant) -> Double {
        let c = start.duration(to: .now).components
        return 1000 * Double(c.seconds) + Double(c.attoseconds) / 1e15
    }

    private func stats(_ name: String, _ values: [Double]) -> String {
        guard !values.isEmpty else { return "\(name): —" }
        let sorted = values.sorted()
        func quantile(_ fraction: Double) -> String {
            String(format: "%.1f", sorted[Int(ceil(fraction * Double(sorted.count))) - 1])
        }
        return "\(name) (\(values.count)): \(quantile(0.5)) / \(quantile(0.95)) ms"
    }

    static var footprint: String {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout.size(ofValue: info) / MemoryLayout<integer_t>.size)
        let capacity = Int(count)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: capacity) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        var usage = rusage()
        guard result == KERN_SUCCESS, getrusage(RUSAGE_SELF, &usage) == 0 else { return "Unavailable" }
        return "Footprint \(info.phys_footprint >> 20) MiB · Peak RSS \(usage.ru_maxrss >> 20) MiB"
    }

    var report: String {
        let thermal: String
        switch ProcessInfo.processInfo.thermalState {
        case .nominal: thermal = "Nominal"
        case .fair: thermal = "Fair"
        case .serious: thermal = "Serious"
        case .critical: thermal = "Critical"
        @unknown default: thermal = "Unknown"
        }
        return [
            "Median / p95 since launch",
            stats("First Otter reply", cold),
            stats("Warm Otter", warm),
            stats("Stockfish", evaluations),
            stats("Local save", saves),
            Self.footprint, "Thermal: \(thermal)"
        ].joined(separator: "\n")
    }
}
