//
//  GPUDevice.swift
//  TaskMgr
//
//  Whole-GPU utilization and static GPU facts from the IORegistry and Metal.
//

import Foundation
import IOKit
import Metal

/// Live readings from the same accelerator that supplies the GPU name and core count.
nonisolated struct GPUDeviceStats: Sendable {
    var utilization: Double?
    var renderer: Double?
    var tiler: Double?
    /// Bytes of system memory the GPU is using.
    var memoryInUse: UInt64?
    /// System memory allocated by the driver, including unused allocations.
    var allocatedMemory: UInt64?

    static func read() -> GPUDeviceStats? {
        let service = GPUDevice.accelerator()
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }
        guard let stats = GPUDevice.property(service, "PerformanceStatistics") as? [String: Any] else { return nil }
        func number(_ key: String) -> NSNumber? { stats[key] as? NSNumber }
        return GPUDeviceStats(utilization: number("Device Utilization %")?.doubleValue,
                              renderer: number("Renderer Utilization %")?.doubleValue,
                              tiler: number("Tiler Utilization %")?.doubleValue,
                              memoryInUse: number("In use system memory")?.uint64Value,
                              allocatedMemory: number("Alloc system memory")?.uint64Value)
    }
}

/// Static facts about the GPU, read once.
nonisolated struct GPUInfo: Sendable {
    let name: String
    let coreCount: Int?
    let metalSupport: String
    let driverVersion: String?
    let unifiedMemory: Bool

    static let current = GPUInfo()

    private init() {
        let device = GPUDevice.metal
        let service = GPUDevice.accelerator()
        defer { if service != 0 { IOObjectRelease(service) } }

        name = device?.name ?? GPUDevice.model(service) ?? "Unknown GPU"
        unifiedMemory = device?.hasUnifiedMemory ?? false
        driverVersion = GPUDevice.property(service, "IOSourceVersion") as? String
        metalSupport = (device?.supportsFamily(.metal3) ?? false) ? "Metal 3" : (device == nil ? "Unavailable" : "Metal")
        let cores = GPUDevice.property(service, "gpu-core-count") as? NSNumber
        coreCount = cores.flatMap { $0.intValue > 0 ? $0.intValue : nil }
    }
}

/// Keep GPU 0 tied to the default Metal device, even when a second GPU is busier.
nonisolated private enum GPUDevice {
    static let metal = MTLCreateSystemDefaultDevice()

    static func accelerator() -> io_service_t {
        let match = metal.map { IORegistryEntryIDMatching($0.registryID) } ?? IOServiceMatching("IOAccelerator")
        return IOServiceGetMatchingService(kIOMainPortDefault, match)
    }

    static func property(_ entry: io_registry_entry_t, _ key: String) -> Any? {
        guard entry != 0 else { return nil }
        return IORegistryEntryCreateCFProperty(entry, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
    }

    static func model(_ entry: io_registry_entry_t) -> String? {
        let value = property(entry, "model")
        if let data = value as? Data { return String(bytes: data.prefix { $0 != 0 }, encoding: .utf8) }
        return value as? String
    }
}
