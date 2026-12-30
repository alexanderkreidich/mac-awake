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

    func testAnHourOrMoreIsShownInHours() {
        let now = Date(timeIntervalSince1970: 1_000)

        func labels(remaining: TimeInterval) -> [String] {
            let snapshot = ActiveTimerSnapshot(
                duration: .sixtyMinutes,
                startedAt: now,
                expiresAt: now.addingTimeInterval(remaining)
            )
            return [
                RemainingTimeFormatter.menuBarLabel(for: snapshot, now: now),
                RemainingTimeFormatter.dropdownRemainingText(for: snapshot, now: now),
            ]
        }

        XCTAssertEqual(labels(remaining: 3_540), ["59m", "59:00 left"])
        XCTAssertEqual(labels(remaining: 3_600), ["1h", "1:00:00 left"])
        XCTAssertEqual(labels(remaining: 5_388), ["1h 30m", "1:29:48 left"])
        XCTAssertEqual(labels(remaining: 86_340), ["23h 59m", "23:59:00 left"])
    }
}
