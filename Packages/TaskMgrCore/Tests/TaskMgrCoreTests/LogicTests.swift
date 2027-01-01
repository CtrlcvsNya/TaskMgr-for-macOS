import XCTest
@testable import TaskMgrCore

final class HeatTierTests: XCTestCase {
    private let thresholds: [Double] = [0.5, 3, 8, 12]

    func testTiers() {
        XCTAssertEqual(HeatTier.tier(0, thresholds), 0)
        XCTAssertEqual(HeatTier.tier(0.49, thresholds), 0)
        XCTAssertEqual(HeatTier.tier(0.5, thresholds), 1)
        XCTAssertEqual(HeatTier.tier(3, thresholds), 2)
        XCTAssertEqual(HeatTier.tier(11.9, thresholds), 3)
        XCTAssertEqual(HeatTier.tier(12, thresholds), 4)
        XCTAssertEqual(HeatTier.tier(500, thresholds), 4)
    }

    func testNoThresholds() {
        XCTAssertEqual(HeatTier.tier(100, []), 0)
    }
}

final class BundlePathTests: XCTestCase {
    func testPlainApp() {
        XCTAssertEqual(BundlePath.outermostApp(of: "/Applications/Safari.app/Contents/MacOS/Safari"), "/Applications/Safari.app")
    }

    func testHelperInsideApp() {
        let helper = "/Applications/Claude.app/Contents/Frameworks/Claude Helper.app/Contents/MacOS/Claude Helper"
        XCTAssertEqual(BundlePath.outermostApp(of: helper), "/Applications/Claude.app")
    }

    func testNotInAnApp() {
        XCTAssertNil(BundlePath.outermostApp(of: "/usr/bin/nettop"))
        XCTAssertNil(BundlePath.outermostApp(of: ""))
    }
}

final class StartupImpactTests: XCTestCase {
    func testNotMeasuredUnderThirtySeconds() {
        XCTAssertEqual(StartupImpact.measure(cpuSeconds: 100, runningSeconds: 29), .notMeasured)
    }

    func testThresholds() {
        XCTAssertEqual(StartupImpact.measure(cpuSeconds: 0, runningSeconds: 100), .none)
        XCTAssertEqual(StartupImpact.measure(cpuSeconds: 0.5, runningSeconds: 100), .low)      // 0.005
        XCTAssertEqual(StartupImpact.measure(cpuSeconds: 5, runningSeconds: 100), .medium)     // 0.05
        XCTAssertEqual(StartupImpact.measure(cpuSeconds: 25, runningSeconds: 100), .high)      // 0.25
    }

    func testOrderingAndLabels() {
        XCTAssertLessThan(StartupImpact.none, .high)
        XCTAssertEqual(StartupImpact.notMeasured.label, "Not measured")
        XCTAssertEqual(StartupImpact.high.label, "High")
    }
}

final class ProcessFormatTests: XCTestCase {
    func testPercent() {
        XCTAssertEqual(ProcessFormat.percent(12.4), "12%")
        XCTAssertEqual(ProcessFormat.rowPercent(0), "0%")
        XCTAssertEqual(ProcessFormat.rowPercent(0.049), "0%")
        XCTAssertEqual(ProcessFormat.rowPercent(0.051), "0.1%")
        XCTAssertEqual(ProcessFormat.rowPercent(0.44), "0.4%")
    }

    func testDisk() {
        XCTAssertEqual(ProcessFormat.disk(0), "0 MB/s")
        XCTAssertEqual(ProcessFormat.disk(49_999), "0 MB/s")
        XCTAssertEqual(ProcessFormat.disk(50_001), "0.1 MB/s")
        XCTAssertEqual(ProcessFormat.disk(1_200_000), "1.2 MB/s")
    }

    func testNetwork() {
        XCTAssertEqual(ProcessFormat.network(0), "0 Kbps")
        XCTAssertEqual(ProcessFormat.network(50), "400 bps")
        XCTAssertEqual(ProcessFormat.network(125), "1.0 Kbps")
        XCTAssertEqual(ProcessFormat.network(1_550), "12.4 Kbps")
        XCTAssertEqual(ProcessFormat.network(124_999), "1.0 Mbps")
        XCTAssertEqual(ProcessFormat.network(125_000), "1.0 Mbps")
        XCTAssertEqual(ProcessFormat.network(425_000), "3.4 Mbps")        // 3.4 Mbps
        XCTAssertEqual(ProcessFormat.network(38_250_000), "306 Mbps")     // no decimal from 100 up
        XCTAssertEqual(ProcessFormat.network(125_000_000), "1.0 Gbps")
        XCTAssertEqual(ProcessFormat.network(312_500_000), "2.5 Gbps")
    }

    func testNetworkSummary() {
        XCTAssertEqual(ProcessFormat.networkSummary(sent: 72_000, received: 22_000), "S: 576  R: 176 Kbps")
        XCTAssertEqual(ProcessFormat.networkSummary(sent: 125_000, received: 0), "S: 1.0  R: 0 Mbps")
        XCTAssertEqual(ProcessFormat.networkSummary(sent: 0, received: 125_000_000), "S: 0  R: 1.0 Gbps")
        XCTAssertEqual(ProcessFormat.networkSummary(sent: 125, received: 250_000), "S: 1.0 Kbps  R: 2.0 Mbps")
    }

    func testLocalizedRateLabelsPreserveUnits() {
        XCTAssertEqual(ProcessFormat.disk(1_000_000, suffix: "/秒"), "1.0 MB/秒")
        XCTAssertEqual(ProcessFormat.networkSummary(sent: 125_000, received: 250_000,
                                                    sendLabel: "发送:", receiveLabel: "接收:"),
                       "发送: 1.0  接收: 2.0 Mbps")
    }

    func testEnergyLevels() {
        XCTAssertEqual(ProcessFormat.energyLevel(watts: 0), 0)
        XCTAssertEqual(ProcessFormat.energyLevel(watts: 0.1), 1)
        XCTAssertEqual(ProcessFormat.energyLevel(watts: 0.5), 2)
        XCTAssertEqual(ProcessFormat.energyLevel(watts: 2), 3)
        XCTAssertEqual(ProcessFormat.energyLevel(watts: 10), 4)
        XCTAssertEqual(ProcessFormat.energyLabels.count, 5)
    }

    func testMemoryAsPercent() {
        XCTAssertEqual(ProcessFormat.memory(1_000, asPercent: true, installed: 10_000), "10.0%")
    }
}

final class SamplingBoundaryTests: XCTestCase {
    func testResetAndLargeCounters() {
        XCTAssertEqual(ProcessSampler.delta(10, 20), 0)
        XCTAssertEqual(ProcessSampler.delta(.max, .max - 1), 1)
        XCTAssertEqual(ProcessSampler.delta(3, 3), 0)
    }

    func testInvalidMeasurements() {
        XCTAssertEqual(StartupImpact.measure(cpuSeconds: .nan, runningSeconds: 60), .notMeasured)
        XCTAssertEqual(StartupImpact.measure(cpuSeconds: 2, runningSeconds: .infinity), .notMeasured)
        XCTAssertEqual(Format.rate(.infinity), "0 MB/s")
        XCTAssertEqual(Format.rate(.nan), "0 MB/s")
        XCTAssertFalse(Format.bytes(.max).isEmpty)
    }
}
