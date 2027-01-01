import XCTest
@testable import TaskMgrCore

final class NettopParserTests: XCTestCase {
    private func feed(_ parser: inout NettopParser, _ lines: [String]) {
        for line in lines { parser.handle(line) }
    }

    func testBaselineBlockIsSkipped() {
        var p = NettopParser()
        let h = "time,,bytes_in,bytes_out,"
        feed(&p, [h, "12:00:00.1,Safari.100,5000,5000,"])            // cumulative baseline
        feed(&p, [h, "12:00:01.1,Safari.100,1000,500,"])             // first real sample
        XCTAssertFalse(p.hasData)
        XCTAssertTrue(p.latest.isEmpty)
        feed(&p, [h])                                                // header closes the real sample
        XCTAssertTrue(p.hasData)
        XCTAssertEqual(p.latest[100], 1500)
    }

    func testSumsInAndOutAndSeparatePids() {
        var p = NettopParser()
        feed(&p, ["time,,bytes_in,bytes_out,", "time,,bytes_in,bytes_out,", "time,,bytes_in,bytes_out,",
                  "t,curl.7,10,20,", "t,ssh.8,1,2,", "time,,bytes_in,bytes_out,"])
        XCTAssertEqual(p.latest[7], 30)
        XCTAssertEqual(p.latest[8], 3)
    }

    func testProcessNamesContainingDotsAndSpaces() {
        var p = NettopParser()
        feed(&p, ["time,,bytes_in,bytes_out,", "time,,bytes_in,bytes_out,", "time,,bytes_in,bytes_out,",
                  "t,Google Chrome Helper.v2.4242,100,0,", "time,,bytes_in,bytes_out,"])
        XCTAssertEqual(p.latest[4242], 100)
    }

    func testHeaderWithoutTimeColumn() {
        var p = NettopParser()
        let header = ",bytes_in,bytes_out,"
        feed(&p, [header, header, header, "Safari.5,3,4,", header])
        XCTAssertEqual(p.latest[5], 7)
    }

    func testIgnoresMalformedRows() {
        var p = NettopParser()
        feed(&p, ["time,,bytes_in,bytes_out,", "time,,bytes_in,bytes_out,", "time,,bytes_in,bytes_out,",
                  "garbage", "t,noPid,1,2,", "t,x.abc,1,2,", "t,x.9,notanumber,2,", "time,,bytes_in,bytes_out,"])
        XCTAssertTrue(p.latest.isEmpty)
    }

    func testResetForgetsEverything() {
        var p = NettopParser()
        feed(&p, ["time,,bytes_in,bytes_out,", "time,,bytes_in,bytes_out,", "time,,bytes_in,bytes_out,",
                  "t,a.1,1,1,", "time,,bytes_in,bytes_out,"])
        XCTAssertTrue(p.hasData)
        p.reset()
        XCTAssertFalse(p.hasData)
        XCTAssertTrue(p.latest.isEmpty)
        XCTAssertEqual(p.blocksSeen, 0)
    }

    func testInvalidCountersAndNonProcessRowsAreIgnored() {
        var parser = NettopParser()
        let header = " time , , bytes_out , bytes_in ,"
        feed(&parser, [header, header, "t,a.0,1,2,", "t,b.4,-1,5,", "t,c.5,nan,3,",
                       "t,进程.助手.9, 5, 8 ,", "t,进程.助手.9,1,1,", header])
        XCTAssertEqual(parser.latest, [9: 15])
    }
}
