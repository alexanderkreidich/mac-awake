import XCTest
@testable import MacAwakeCore

final class AwakeTimeTests: XCTestCase {
    func testLengthTitles() {
        let titles = [1, 5, 60, 61, 90, 120, 1_439].map { AwakeTime.lengthText(minutes: $0) }

        XCTAssertEqual(titles, [
            "1 minute", "5 minutes", "60 minutes", "1 hour 1 minute", "1 hour 30 minutes", "2 hours",
            "23 hours 59 minutes",
        ])
    }

    func testClockTimeLaterTodayEndsToday() {
        let now = date("2026-12-30 16:42:12")
        let time = AwakeTime.until(minuteOfDay: 18 * 60 + 30)

        XCTAssertEqual(time.seconds(from: now, calendar: moscow), 6_468)
        XCTAssertEqual(time.title(now: now, calendar: moscow), "Until 18:30")
    }

    func testClockTimeThatHasPassedEndsTomorrow() {
        let now = date("2026-12-30 18:30:00")

        XCTAssertEqual(AwakeTime.until(minuteOfDay: 18 * 60 + 30).seconds(from: now, calendar: moscow), 86_400)
        XCTAssertEqual(AwakeTime.until(minuteOfDay: 545).title(now: now, calendar: moscow), "Until 09:05 tomorrow")
    }

    func testClockTimeNeverEndsEarly() {
        let now = date("2026-12-30 18:29:00").addingTimeInterval(0.25)

        XCTAssertEqual(AwakeTime.until(minuteOfDay: 18 * 60 + 30).seconds(from: now, calendar: moscow), 60)
    }

    func testLongestWaitAcrossAClockChangeIsAllowed() throws {
        var berlin = Calendar(identifier: .gregorian)
        berlin.timeZone = try XCTUnwrap(TimeZone(identifier: "Europe/Berlin"))
        let now = try XCTUnwrap(berlin.date(from: DateComponents(year: 2026, month: 10, day: 24, hour: 18, minute: 30)))
        let seconds = AwakeTime.until(minuteOfDay: 18 * 60 + 30).seconds(from: now, calendar: berlin)

        XCTAssertEqual(seconds, 90_000)
        XCTAssertNoThrow(try AwakeDuration(seconds: seconds))
    }

    func testRunningTimerIsReadBackAfterRelaunch() throws {
        let start = date("2026-12-30 16:42:12")

        func readBack(seconds: Int) throws -> AwakeTime {
            AwakeTime(
                running: ActiveTimerSnapshot(
                    duration: try AwakeDuration(seconds: seconds),
                    startedAt: start,
                    expiresAt: start.addingTimeInterval(TimeInterval(seconds) + 0.4)
                ),
                calendar: moscow
            )
        }

        XCTAssertEqual(try readBack(seconds: 5_400), .length(minutes: 90))
        XCTAssertEqual(try readBack(seconds: 6_468), .until(minuteOfDay: 18 * 60 + 30))
    }

    func testMenuOrderIsLengthsThenClockTimes() {
        let times: [AwakeTime] = [
            .until(minuteOfDay: 1_110), .length(minutes: 90), .until(minuteOfDay: 545), .length(minutes: 5),
        ]

        XCTAssertEqual(times.sorted(), [
            .length(minutes: 5), .length(minutes: 90), .until(minuteOfDay: 545), .until(minuteOfDay: 1_110),
        ])
    }

    private var moscow: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Moscow")!
        return calendar
    }

    private func date(_ text: String) -> Date {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = moscow.timeZone
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.date(from: text)!
    }
}
