import Foundation

public enum AwakeDurationValidationError: Error, Equatable, Sendable {
    case unsupportedDuration(Int)
}

/// A timer length in whole minutes. Every value is within `allowedMinutes`, so both the app and
/// the privileged helper reject anything else at the point where they decode it.
public struct AwakeDuration: Hashable, Identifiable, Sendable {
    /// The upper bound covers an overnight job, but stops a mistyped or forgotten timer from
    /// keeping a closed Mac awake for days.
    public static let allowedMinutes = 1...720

    public static let fiveMinutes = AwakeDuration(validatedMinutes: 5)
    public static let thirtyMinutes = AwakeDuration(validatedMinutes: 30)
    public static let sixtyMinutes = AwakeDuration(validatedMinutes: 60)
    public static let oneHundredEightyMinutes = AwakeDuration(validatedMinutes: 180)
    public static let threeHundredSixtyMinutes = AwakeDuration(validatedMinutes: 360)

    public static let presets: [AwakeDuration] = [
        .fiveMinutes,
        .thirtyMinutes,
        .sixtyMinutes,
        .oneHundredEightyMinutes,
        .threeHundredSixtyMinutes,
    ]

    public let minutes: Int

    public var id: Int { seconds }
    public var seconds: Int { minutes * 60 }
    public var isPreset: Bool { Self.presets.contains(self) }

    public var menuTitle: String {
        minutes == 1 ? "1 minute" : "\(minutes) minutes"
    }

    public init(seconds: Int) throws {
        guard seconds.isMultiple(of: 60), Self.allowedMinutes.contains(seconds / 60) else {
            throw AwakeDurationValidationError.unsupportedDuration(seconds)
        }

        self.init(validatedMinutes: seconds / 60)
    }

    /// Parses minutes typed by the user. Returns `nil` unless the text is a whole number within
    /// `allowedMinutes`.
    public init?(minutesText: String) {
        guard
            let minutes = Int(minutesText.trimmingCharacters(in: .whitespacesAndNewlines)),
            Self.allowedMinutes.contains(minutes)
        else {
            return nil
        }

        self.init(validatedMinutes: minutes)
    }

    private init(validatedMinutes minutes: Int) {
        self.minutes = minutes
    }
}
