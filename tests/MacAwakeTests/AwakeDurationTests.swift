import XCTest
@testable import MacAwakeCore

final class AwakeDurationTests: XCTestCase {
    func testAcceptsAnyLengthUpToADayPlusAClockChange() throws {
        for seconds in [1, 59, 300, 5_400, 86_400, 90_000] {
            XCTAssertEqual(try AwakeDuration(seconds: seconds).seconds, seconds)
        }
    }

    func testRejectsLengthsOutsideTheLimits() {
        for seconds in [Int.min, -300, 0, 90_001, Int.max] {
            XCTAssertThrowsError(try AwakeDuration(seconds: seconds)) { error in
                XCTAssertEqual(error as? AwakeDurationValidationError, .unsupportedDuration(seconds))
            }
        }
    }
}
