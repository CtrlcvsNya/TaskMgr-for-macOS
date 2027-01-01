//
//  GPUTemperatureSampler.swift
//  TaskMgrCore
//
//  Read-only GPU temperature sampling for Apple silicon.
//

import Foundation
import IOKit

/// Discover sensors once on the sampling actor, outside the UI thread.
public actor GPUTemperatureSampler {
    private var connection: io_connect_t = 0
    private lazy var sensors = discoverSensors()

    public init() {}

    deinit {
        if connection != 0 { IOServiceClose(connection) }
    }

    /// Hottest current GPU reading in °C. Never reuse a previous poll's value.
    public func sample() -> Double? {
        let readings = sensors.compactMap { read(.value, key: $0) }
        return Self.hottestCelsius(readings)
    }

    static func hottestCelsius(_ readings: [UInt32]) -> Double? {
        readings.lazy.map { Double(Float(bitPattern: $0)) }
            .filter { $0.isFinite && (1...125).contains($0) }
            .max()
    }

    private func discoverSensors() -> [UInt32] {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSMC"))
        guard service != 0 else { return [] }
        defer { IOObjectRelease(service) }
        guard IOServiceOpen(service, mach_task_self_, 0, &connection) == KERN_SUCCESS,
              let count = read(.value, key: 0x234B4559)?.bigEndian, // #KEY
              (1...16_384).contains(count) else { return [] }

        // The suffixes differ by chip. Only read GPU ("Tg") float sensors.
        var keys: [UInt32] = []
        for index in 0..<count {
            guard let key = read(.keyAtIndex, index: index), key >> 16 == 0x5467,
                  read(.type, key: key) == 0x666C7420 else { continue } // "flt "
            keys.append(key)
        }
        return keys
    }

    private enum Read: UInt8 {
        case value = 5
        case keyAtIndex = 8
        case type = 9
    }

    /// AppleSMC's selector 2 uses an 80-byte message. Use explicit offsets so
    /// Swift struct padding cannot change the layout expected by the driver.
    private func read(_ command: Read, key: UInt32 = 0, index: UInt32 = 0) -> UInt32? {
        var request = [UInt8](repeating: 0, count: 80)
        request.withUnsafeMutableBytes { buffer in
            buffer.storeBytes(of: key, as: UInt32.self)
            if command == .value { buffer.storeBytes(of: UInt32(4), toByteOffset: 28, as: UInt32.self) }
            buffer[42] = command.rawValue
            buffer.storeBytes(of: index, toByteOffset: 44, as: UInt32.self)
        }
        var response = [UInt8](repeating: 0, count: 80)
        var size = response.count
        guard IOConnectCallStructMethod(connection, 2, request, request.count, &response, &size) == KERN_SUCCESS,
              size == response.count, response[40] == 0 else { return nil }
        return response.withUnsafeBytes { buffer in
            func word(_ offset: Int) -> UInt32 {
                buffer.loadUnaligned(fromByteOffset: offset, as: UInt32.self)
            }
            switch command {
            case .keyAtIndex: return word(0)
            case .type: return word(28) == 4 ? word(32) : nil
            case .value: return word(48)
            }
        }
    }
}
