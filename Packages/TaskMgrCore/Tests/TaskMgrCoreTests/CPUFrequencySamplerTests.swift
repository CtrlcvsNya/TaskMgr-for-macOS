import Foundation
import XCTest
@testable import TaskMgrCore

final class CPUFrequencySamplerTests: XCTestCase {
    private func table(_ values: [UInt32]) -> Data {
        values.flatMap { [$0.littleEndian, UInt32(800).littleEndian] }.withUnsafeBytes { Data($0) }
    }

    func testRegistryUnits() {
        XCTAssertEqual(CPUFrequencySampler.decodeTable(table([600_000_000, 3_228_000_000])),
                       [600_000_000, 3_228_000_000])
        XCTAssertEqual(CPUFrequencySampler.decodeTable(table([1_020_000, 4_512_000])),
                       [1_020_000_000, 4_512_000_000])
    }

    func testMalformedTables() {
        XCTAssertNil(CPUFrequencySampler.decodeTable(Data()))
        XCTAssertNil(CPUFrequencySampler.decodeTable(Data(repeating: 1, count: 7)))
        XCTAssertNil(CPUFrequencySampler.decodeTable(table([0])))
        XCTAssertNil(CPUFrequencySampler.decodeTable(table([2_064_000_000, 600_000_000])))
    }

    func testAverageUsesActiveTimeAcrossDifferentCores() {
        let result = CPUFrequencySampler.averageHz(
            frequencies: ["E": [1_000_000_000, 2_000_000_000], "P": [3_000_000_000], "sleeping": [600_000_000]],
            previous: ["P": [100], "E": [30, 40], "sleeping": [500]],
            current: ["E": [31, 41], "P": [102], "sleeping": [500]])
        XCTAssertEqual(result, 2_250_000_000)
    }

    func testIdleResetAndMissingCountersDoNotReportSpeed() {
        let frequencies = ["P": [600_000_000, 3_228_000_000]]
        let previous: [String: [Int64]] = ["P": [10, 20]]
        for current: [String: [Int64]] in [previous, ["P": [0, 21]], ["P": [11]], ["E": [11, 21]], [:]] {
            XCTAssertNil(CPUFrequencySampler.averageHz(frequencies: frequencies, previous: previous, current: current))
        }
    }
}
