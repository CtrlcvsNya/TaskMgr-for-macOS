import Foundation
import XCTest
@testable import TaskMgrCore

final class NettopSnapshotTests: XCTestCase {
    private func sample(_ rows: String, _ time: TimeInterval) -> NettopSnapshot {
        NettopSnapshot("time,,bytes_in,bytes_out,\n" + rows, at: Date(timeIntervalSince1970: time))!
    }

    func testRatesUseActualElapsedTimeAndBothDirections() {
        let old = sample("t,App Helper.v2.31,50000,70000,", 10)
        let new = sample("t,App Helper.v2.31,52000,70500,", 12.5)
        let change = new.change(since: old)
        XCTAssertEqual(change?.rates[31], 1000)
        XCTAssertEqual(change?.bytes[31], 2500)
    }

    func testBackgroundSnapshotAndReorderedColumns() {
        let old = sample("t,Test.45,50,100,", 2)
        let new = NettopSnapshot(",bytes_out,bytes_in,\nTest.45,180,130,", at: Date(timeIntervalSince1970: 10))!
        XCTAssertEqual(new.change(since: old)?.rates[45], 20)
    }

    func testNewReusedAndDisappearedPidsAreNotTraffic() {
        let old = sample("t,A.3,10,20,\nt,B.4,50,60,", 1)
        let new = sample("t,C.3,2000,3000,\nt,D.5,1000,2000,", 3)
        XCTAssertEqual(new.change(since: old)?.bytes, [:])
    }

    func testClosingASocketDoesNotWrapCounters() {
        let old = sample("t,A.3,9000,20,\nt,B.4,50,60,", 1)
        let new = sample("t,A.3,0,40,\nt,B.4,30,40,", 3)
        XCTAssertEqual(new.change(since: old)?.rates, [3: 10])
    }

    func testLongGapsAndNonIncreasingTimeNeedANewBaseline() {
        let old = sample("t,A.3,1,2,", 10)
        for time in [9.0, 10.0, 50.0] {
            XCTAssertNil(sample("t,A.3,20000,20000,", time).change(since: old))
        }
    }

    func testMalformedOutputAndInvalidRows() {
        XCTAssertNil(NettopSnapshot(""))
        XCTAssertNil(NettopSnapshot("time,,bytes_out,\nt,A.3,100,"))
        let old = sample("t,A.3,1,2,", 10)
        let new = sample("t,A.3,100,-1,\nt,A.3,nan,100,", 12)
        XCTAssertEqual(new.change(since: old)?.rates, [:])
    }
}
