import Foundation
import MacAwakeCore

/// A time the user can pick from the menu: a length, or a clock time to stay awake until.
enum AwakeTime: Hashable, Codable, Sendable {
    case length(minutes: Int)
    case until(minuteOfDay: Int)

    static let defaults: [AwakeTime] = [.length(minutes: 5), .length(minutes: 30), .length(minutes: 60)]

    /// Reads a running timer back when the app did not start it itself, such as after a relaunch.
    /// Lengths are whole minutes; the seconds left until a clock time almost never are.
    init(running timer: ActiveTimerSnapshot, calendar: Calendar = .current) {
        if timer.duration.seconds.isMultiple(of: 60) {
            self = .length(minutes: timer.duration.seconds / 60)
        } else {
            let end = calendar.dateComponents([.hour, .minute], from: timer.expiresAt)
            self = .until(minuteOfDay: (end.hour ?? 0) * 60 + (end.minute ?? 0))
        }
    }

    func seconds(from now: Date, calendar: Calendar = .current) -> Int {
        switch self {
        case .length(let minutes):
            return minutes * 60
        case .until(let minuteOfDay):
            let time = DateComponents(hour: minuteOfDay / 60, minute: minuteOfDay % 60, second: 0)
            let end = calendar.nextDate(after: now, matching: time, matchingPolicy: .nextTime) ?? now
            return Int(ceil(end.timeIntervalSince(now)))
        }
    }

    func title(now: Date, calendar: Calendar = .current) -> String {
        switch self {
        case .length(let minutes):
            return Self.lengthText(minutes: minutes)
        case .until:
            let end = now.addingTimeInterval(TimeInterval(seconds(from: now, calendar: calendar)))
            return "Until \(Self.clockText(end, now: now, calendar: calendar))"
        }
    }

    static func lengthText(minutes: Int) -> String {
        func count(_ value: Int, _ unit: String) -> String {
            "\(value) \(unit)\(value == 1 ? "" : "s")"
        }

        guard minutes > 60 else {
            return count(minutes, "minute")
        }

        let hours = count(minutes / 60, "hour")
        return minutes % 60 == 0 ? hours : "\(hours) \(count(minutes % 60, "minute"))"
    }

    static func clockText(_ date: Date, now: Date, calendar: Calendar = .current) -> String {
        let time = calendar.dateComponents([.hour, .minute], from: date)
        let text = String(format: "%02d:%02d", time.hour ?? 0, time.minute ?? 0)
        return calendar.isDate(date, inSameDayAs: now) ? text : "\(text) tomorrow"
    }
}

/// Menu order: lengths from shortest to longest, then clock times from earliest to latest.
extension AwakeTime: Comparable {
    static func < (lhs: AwakeTime, rhs: AwakeTime) -> Bool {
        lhs.sortKey < rhs.sortKey
    }

    private var sortKey: (Int, Int) {
        switch self {
        case .length(let minutes):
            return (0, minutes)
        case .until(let minuteOfDay):
            return (1, minuteOfDay)
        }
    }
}
