//
//  ProcessorSampler.swift
//  TaskMgrCore
//
//  Independent user and kernel load for each logical CPU.
//

import Darwin

public struct ProcessorSampler {
    public struct Load: Equatable, Sendable {
        public let utilization: Double
        public let system: Double
    }

    private var previous: [UInt32] = []
    public init() {}

    /// Mach returns a VM allocation containing CPU_STATE_MAX ticks for each logical CPU.
    public mutating func sample() -> [Load]? {
        var cpuCount: natural_t = 0
        var buffer: processor_info_array_t?
        var count: mach_msg_type_number_t = 0
        guard host_processor_info(mach_host_self(), PROCESSOR_CPU_LOAD_INFO,
                                  &cpuCount, &buffer, &count) == KERN_SUCCESS, let buffer else {
            previous = []
            return nil
        }
        defer {
            vm_deallocate(mach_task_self_, vm_address_t(bitPattern: buffer),
                          vm_size_t(Int(count) * MemoryLayout<integer_t>.stride))
        }
        guard cpuCount > 0, Int(count) == Int(cpuCount) * Int(CPU_STATE_MAX) else {
            previous = []
            return nil
        }
        return update(UnsafeBufferPointer(start: buffer, count: Int(count)).map(UInt32.init(bitPattern:)))
    }

    /// A new processor count requires another baseline. Counter subtraction wraps at 32 bits.
    mutating func update(_ ticks: [UInt32]) -> [Load]? {
        defer { previous = ticks }
        let width = Int(CPU_STATE_MAX)
        guard !ticks.isEmpty, ticks.count == previous.count, ticks.count.isMultiple(of: width) else { return nil }

        return stride(from: 0, to: ticks.count, by: width).map { start in
            func delta(_ state: Int32) -> Double {
                let index = start + Int(state)
                return Double(ticks[index] &- previous[index])
            }
            let system = delta(CPU_STATE_SYSTEM)
            let busy = delta(CPU_STATE_USER) + delta(CPU_STATE_NICE) + system
            let total = busy + delta(CPU_STATE_IDLE)
            guard total > 0 else { return Load(utilization: 0, system: 0) }
            return Load(utilization: 100 * busy / total, system: 100 * system / total)
        }
    }
}
