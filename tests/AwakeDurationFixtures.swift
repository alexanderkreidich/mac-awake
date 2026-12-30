@testable import MacAwakeCore

extension AwakeDuration {
    static let fiveMinutes = try! AwakeDuration(seconds: 300)
    static let thirtyMinutes = try! AwakeDuration(seconds: 1_800)
    static let sixtyMinutes = try! AwakeDuration(seconds: 3_600)
}
