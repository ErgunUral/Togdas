import XCTest
@testable import ToqdasCore

final class CloudPollPolicyTests: XCTestCase {
    func testNoCloudPollingInBackground() {
        XCTAssertFalse(CloudPollPolicy.shouldPollLive(appActive: false))
        XCTAssertNil(CloudPollPolicy.climateInterval(appActive: false, climateOn: true, busy: true))
    }

    func testClimateSparseWhenOffFrequentWhenOn() {
        XCTAssertEqual(CloudPollPolicy.climateInterval(appActive: true, climateOn: false, busy: false), 300)
        XCTAssertEqual(CloudPollPolicy.climateInterval(appActive: true, climateOn: true, busy: false), 60)
        XCTAssertTrue(CloudPollPolicy.shouldPollLive(appActive: true))
    }
}
