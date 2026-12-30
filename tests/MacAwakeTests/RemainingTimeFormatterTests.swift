import XCTest
@testable import MacAwakeCore

final class RemainingTimeFormatterTests: XCTestCase {
    func testInactiveMenuBarLabelIsAwake() {
        XCTAssertEqual(RemainingTimeFormatter.menuBarLabel(for: .inactive), "Awake")
    }

    func testActiveMenuBarLabelRoundsUpRemainingMinutes() {
        let now = Date(timeIntervalSince1970: 1_000)
        let snapshot = ActiveTimerSnapshot(
            duration: .thirtyMinutes,
            startedAt: now,
            expiresAt: now.addingTimeInterval(24 * 60 + 12)
        )

        XCTAssertEqual(RemainingTimeFormatter.menuBarLabel(for: snapshot, now: now), "25m")
    }

    func testDropdownRemainingTextUsesMinutesAndTwoDigitSeconds() {
        let now = Date(timeIntervalSince1970: 1_000)
        let snapshot = ActiveTimerSnapshot(
            duration: .thirtyMinutes,
            startedAt: now,
            expiresAt: now.addingTimeInterval(24 * 60 + 12)
        )

        XCTAssertEqual(RemainingTimeFormatter.dropdownRemainingText(for: snapshot, now: now), "24:12 left")
    }

    func testRemainingTimeUpToOneHourStaysInMinutes() {
        XCTAssertEqual(labels(remaining: 3_600).menuBar, "60m")
        XCTAssertEqual(labels(remaining: 3_600).dropdown, "60:00 left")
        XCTAssertEqual(labels(remaining: 3_599).dropdown, "59:59 left")
    }

    func testRemainingTimeOverOneHourUsesHours() {
        XCTAssertEqual(labels(remaining: 3_601).menuBar, "1h 1m")
        XCTAssertEqual(labels(remaining: 3_601).dropdown, "1:00:01 left")
        XCTAssertEqual(labels(remaining: 5_400).menuBar, "1h 30m")
        XCTAssertEqual(labels(remaining: 7_200).menuBar, "2h")
        XCTAssertEqual(labels(remaining: 21_600).menuBar, "6h")
        XCTAssertEqual(labels(remaining: 21_600).dropdown, "6:00:00 left")
        XCTAssertEqual(labels(remaining: 43_200).menuBar, "12h")
        XCTAssertEqual(labels(remaining: 43_199).dropdown, "11:59:59 left")
    }

    func testRemainingTimeClampsAtZeroAfterExpiry() {
        let now = Date(timeIntervalSince1970: 1_000)
        let snapshot = ActiveTimerSnapshot(
            duration: .fiveMinutes,
            startedAt: now.addingTimeInterval(-300),
            expiresAt: now.addingTimeInterval(-1)
        )

        XCTAssertEqual(RemainingTimeFormatter.menuBarLabel(for: snapshot, now: now), "0m")
        XCTAssertEqual(RemainingTimeFormatter.dropdownRemainingText(for: snapshot, now: now), "0:00 left")
    }

    private func labels(remaining: TimeInterval) -> (menuBar: String, dropdown: String) {
        let now = Date(timeIntervalSince1970: 1_000)
        let snapshot = ActiveTimerSnapshot(
            duration: .threeHundredSixtyMinutes,
            startedAt: now,
            expiresAt: now.addingTimeInterval(remaining)
        )

        return (
            RemainingTimeFormatter.menuBarLabel(for: snapshot, now: now),
            RemainingTimeFormatter.dropdownRemainingText(for: snapshot, now: now)
        )
    }
}
