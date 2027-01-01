import XCTest
@testable import TaskMgrCore

final class GPUTemperatureSamplerTests: XCTestCase {
    func testHighestValidCurrentReading() {
        let values: [Float] = [0, 66.5, 75.75, .nan, 72, 255, .infinity]
        XCTAssertEqual(GPUTemperatureSampler.hottestCelsius(values.map(\.bitPattern)), 75.75)
        XCTAssertEqual(GPUTemperatureSampler.hottestCelsius([Float(54).bitPattern]), 54)
    }

    func testMissingOrInvalidTemperatures() {
        let values: [Float] = [-1, 0, 128, .nan, -.infinity]
        XCTAssertNil(GPUTemperatureSampler.hottestCelsius(values.map(\.bitPattern)))
        XCTAssertNil(GPUTemperatureSampler.hottestCelsius([]))
    }
}
