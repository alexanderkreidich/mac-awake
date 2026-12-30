import Foundation

public enum AwakeDurationValidationError: Error, Equatable, Sendable {
    case unsupportedDuration(Int)
}

/// How long the helper keeps the Mac awake. The app and the root helper both decode seconds
/// through `init(seconds:)`, so neither can hold a value outside `allowedSeconds`.
public struct AwakeDuration: Hashable, Sendable {
    /// One day, plus the hour that a clock change can add before the same time tomorrow.
    public static let allowedSeconds = 1...(25 * 3_600)

    public let seconds: Int

    public init(seconds: Int) throws {
        guard Self.allowedSeconds.contains(seconds) else {
            throw AwakeDurationValidationError.unsupportedDuration(seconds)
        }

        self.seconds = seconds
    }
}
