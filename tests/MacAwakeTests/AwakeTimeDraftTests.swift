import XCTest
@testable import MacAwakeCore

final class AwakeTimeDraftTests: XCTestCase {
    func testStartsAtFortyFiveMinutesAndTwentyHundred() {
        XCTAssertEqual(AwakeTimeDraft().time, .length(minutes: 45))
        XCTAssertEqual(draft(.until).time, .until(minuteOfDay: 20 * 60))
    }

    func testEachKindKeepsItsOwnFields() {
        var draft = draft(.length, "1", "30")
        draft.kind = .until
        draft.fields = .init(hours: "18", minutes: "15")
        draft.kind = .length

        XCTAssertEqual(draft.time, .length(minutes: 90))
    }

    func testTypedTextIsCleanedAndLimited() {
        XCTAssertEqual(draft(.length, "7x", "٣5").fields, .init(hours: "7", minutes: "5"))
        XCTAssertEqual(draft(.until, "99", "75").fields, .init(hours: "23", minutes: "59"))
        XCTAssertEqual(draft(.until, "123", "").fields, .init(hours: "12", minutes: ""))
    }

    func testZeroLengthIsNotATimeButMidnightIs() {
        XCTAssertNil(draft(.length, "0", "0").time)
        XCTAssertNil(draft(.length, "", "").time)
        XCTAssertEqual(draft(.until, "", "").time, .until(minuteOfDay: 0))
    }

    func testMinuteStepsSnapToMultiplesOfFive() {
        XCTAssertEqual(stepped(draft(.length, "0", "42"), 1), .init(hours: "0", minutes: "45"))
        XCTAssertEqual(stepped(draft(.length, "0", "42"), -1), .init(hours: "0", minutes: "40"))
        XCTAssertEqual(stepped(draft(.length, "0", "55"), 1), .init(hours: "1", minutes: "0"))
    }

    func testLengthStepsStopAtTheLimits() {
        XCTAssertEqual(stepped(draft(.length, "0", "5"), -1), .init(hours: "0", minutes: "1"))
        XCTAssertEqual(stepped(draft(.length, "23", "58"), 1), .init(hours: "23", minutes: "59"))
    }

    func testClockStepsWrapAroundMidnight() {
        XCTAssertEqual(stepped(draft(.until, "23", "55"), 1), .init(hours: "00", minutes: "00"))
        XCTAssertEqual(stepped(draft(.until, "00", "00"), -1), .init(hours: "23", minutes: "55"))

        var lateEvening = draft(.until, "23", "30")
        lateEvening.stepHours(1)
        XCTAssertEqual(lateEvening.fields, .init(hours: "00", minutes: "30"))
    }

    private func draft(_ kind: AwakeTimeDraft.Kind, _ hours: String, _ minutes: String) -> AwakeTimeDraft {
        var draft = draft(kind)
        draft.fields = .init(hours: hours, minutes: minutes)
        return draft
    }

    private func draft(_ kind: AwakeTimeDraft.Kind) -> AwakeTimeDraft {
        var draft = AwakeTimeDraft()
        draft.kind = kind
        return draft
    }

    private func stepped(_ draft: AwakeTimeDraft, _ direction: Int) -> AwakeTimeDraft.Fields {
        var draft = draft
        draft.stepMinutes(direction)
        return draft.fields
    }
}
