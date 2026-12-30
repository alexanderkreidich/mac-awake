import Foundation

/// What is typed in the Custom Time panel. The fields stay text so they can be empty while editing.
struct AwakeTimeDraft: Equatable {
    enum Kind {
        case length
        case until
    }

    struct Fields: Equatable {
        var hours: String
        var minutes: String

        fileprivate var totalMinutes: Int {
            (Int(hours) ?? 0) * 60 + (Int(minutes) ?? 0)
        }
    }

    private static let minutesPerDay = 24 * 60

    var kind = Kind.length
    private var length = Fields(hours: "0", minutes: "45")
    private var until = Fields(hours: "20", minutes: "00")

    var fields: Fields {
        get { kind == .length ? length : until }
        set {
            let cleaned = Fields(
                hours: Self.clean(newValue.hours, max: 23),
                minutes: Self.clean(newValue.minutes, max: 59)
            )

            if kind == .length {
                length = cleaned
            } else {
                until = cleaned
            }
        }
    }

    /// `nil` while the length is zero.
    var time: AwakeTime? {
        switch kind {
        case .length:
            return length.totalMinutes > 0 ? .length(minutes: length.totalMinutes) : nil
        case .until:
            return .until(minuteOfDay: until.totalMinutes)
        }
    }

    mutating func stepHours(_ direction: Int) {
        setTotalMinutes(fields.totalMinutes + direction * 60)
    }

    /// Moves to the next or previous multiple of five minutes.
    mutating func stepMinutes(_ direction: Int) {
        let total = fields.totalMinutes
        let step = direction > 0 ? total / 5 + 1 : (total + 4) / 5 - 1
        setTotalMinutes(step * 5)
    }

    private mutating func setTotalMinutes(_ total: Int) {
        switch kind {
        case .length:
            let total = min(max(total, 1), Self.minutesPerDay - 1)
            length = Fields(hours: String(total / 60), minutes: String(total % 60))
        case .until:
            let total = (total + Self.minutesPerDay) % Self.minutesPerDay
            until = Fields(
                hours: String(format: "%02d", total / 60),
                minutes: String(format: "%02d", total % 60)
            )
        }
    }

    private static func clean(_ text: String, max: Int) -> String {
        let digits = String(text.filter { $0.isASCII && $0.isNumber }.prefix(2))

        guard let value = Int(digits), value > max else {
            return digits
        }

        return String(max)
    }
}
