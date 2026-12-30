import XCTest
@testable import MacAwakeCore

final class AwakeDurationTests: XCTestCase {
    func testPresetsAreFiveThirtySixtyOneHundredEightyAndThreeHundredSixtyMinutes() throws {
        XCTAssertEqual(AwakeDuration.presets.map(\.seconds), [300, 1_800, 3_600, 10_800, 21_600])
        XCTAssertEqual(try AwakeDuration(seconds: 300), .fiveMinutes)
        XCTAssertEqual(try AwakeDuration(seconds: 1_800), .thirtyMinutes)
        XCTAssertEqual(try AwakeDuration(seconds: 3_600), .sixtyMinutes)
        XCTAssertEqual(try AwakeDuration(seconds: 10_800), .oneHundredEightyMinutes)
        XCTAssertEqual(try AwakeDuration(seconds: 21_600), .threeHundredSixtyMinutes)
    }

    func testAcceptsWholeMinutesWithinBounds() throws {
        XCTAssertEqual(try AwakeDuration(seconds: 60).minutes, 1)
        XCTAssertEqual(try AwakeDuration(seconds: 5_400).minutes, 90)
        XCTAssertEqual(try AwakeDuration(seconds: 43_200).minutes, 720)
    }

    func testRejectsUnsupportedDurations() {
        for seconds in [Int.min, -300, 0, 59, 299, 3_601, 43_201, 43_260, Int.max] {
            XCTAssertThrowsError(try AwakeDuration(seconds: seconds)) { error in
                XCTAssertEqual(error as? AwakeDurationValidationError, .unsupportedDuration(seconds))
            }
        }
    }

    func testOnlyListedDurationsArePresets() throws {
        XCTAssertTrue(try AwakeDuration(seconds: 1_800).isPreset)
        XCTAssertFalse(try AwakeDuration(seconds: 5_400).isPreset)
    }

    func testMenuTitles() throws {
        XCTAssertEqual(try AwakeDuration(seconds: 60).menuTitle, "1 minute")
        XCTAssertEqual(AwakeDuration.threeHundredSixtyMinutes.menuTitle, "360 minutes")
    }

    func testParsesTypedMinutes() {
        XCTAssertEqual(AwakeDuration(minutesText: "1")?.minutes, 1)
        XCTAssertEqual(AwakeDuration(minutesText: " 90 ")?.minutes, 90)
        XCTAssertEqual(AwakeDuration(minutesText: "720")?.minutes, 720)
        XCTAssertEqual(AwakeDuration(minutesText: "30"), .thirtyMinutes)
    }

    func testRejectsInvalidTypedMinutes() {
        for text in ["", " ", "0", "-5", "721", "1.5", "1,5", "1h", "ninety", "99999999999999999999"] {
            XCTAssertNil(AwakeDuration(minutesText: text), text)
        }
    }
}
