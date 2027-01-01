import XCTest
@testable import TaskMgrCore

final class ProcessorSamplerTests: XCTestCase {
    func testIndependentProcessorsAndSystemShare() {
        var sampler = ProcessorSampler()
        // Mach orders ticks as user, system, idle, nice for each processor.
        XCTAssertNil(sampler.update([1, 2, 3, 4, 10, 20, 30, 40]))
        let result = sampler.update([4, 4, 7, 5, 10, 20, 40, 40])
        XCTAssertEqual(result, [.init(utilization: 60, system: 20), .init(utilization: 0, system: 0)])
    }

    func testWrapAndNoElapsedTicks() {
        var sampler = ProcessorSampler()
        XCTAssertNil(sampler.update([.max, 0, 1, 0]))
        XCTAssertEqual(sampler.update([0, 0, 2, 0]), [.init(utilization: 50, system: 0)])
        XCTAssertEqual(sampler.update([0, 0, 2, 0]), [.init(utilization: 0, system: 0)])
    }

    func testChangedProcessorCountStartsFresh() {
        var sampler = ProcessorSampler()
        XCTAssertNil(sampler.update([1, 0, 1, 0]))
        XCTAssertNil(sampler.update([1, 0, 1, 0, 0, 0, 0, 0]))
        XCTAssertEqual(sampler.update([1, 0, 2, 0, 0, 1, 0, 0])?.map(\.utilization), [0, 100])
    }
}
