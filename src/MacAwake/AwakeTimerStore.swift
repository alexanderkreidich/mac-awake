import AppKit
import Foundation
import MacAwakeCore

@MainActor
protocol SafetyNoticePresenter {
    func confirmFirstRunSafetyNotice() -> Bool
}

struct AppKitSafetyNoticePresenter: SafetyNoticePresenter {
    func confirmFirstRunSafetyNotice() -> Bool {
        let alert = NSAlert()
        alert.messageText = "Mac Awake can keep your Mac running while closed."
        alert.informativeText = "Use it only when the Mac has ventilation and enough battery or power. Normal sleep will be restored when the timer ends or when you cancel it."
        alert.addButton(withTitle: "Continue")
        alert.addButton(withTitle: "Cancel")

        return alert.runModal() == .alertFirstButtonReturn
    }
}

@MainActor
protocol CustomDurationPresenter {
    func requestCustomDuration() -> AwakeDuration?
}

@MainActor
final class AppKitCustomDurationPresenter: NSObject, CustomDurationPresenter, NSTextFieldDelegate {
    private weak var startButton: NSButton?

    func requestCustomDuration() -> AwakeDuration? {
        let allowedMinutes = AwakeDuration.allowedMinutes
        let textField = NSTextField(frame: NSRect(x: 0, y: 0, width: 230, height: 24))
        textField.placeholderString = "Minutes"
        textField.setAccessibilityLabel("Minutes")
        textField.delegate = self

        let alert = NSAlert()
        alert.messageText = "Keep awake for how many minutes?"
        alert.informativeText = "Enter a whole number from \(allowedMinutes.lowerBound) to \(allowedMinutes.upperBound). On a long timer, keep the Mac ventilated and connected to power."
        alert.accessoryView = textField
        startButton = alert.addButton(withTitle: "Start")
        startButton?.isEnabled = false
        alert.addButton(withTitle: "Cancel")
        alert.window.initialFirstResponder = textField

        // A menu bar app is not active after a menu click, so the field would not get keystrokes.
        NSApp.activate(ignoringOtherApps: true)

        guard alert.runModal() == .alertFirstButtonReturn else {
            return nil
        }

        return AwakeDuration(minutesText: textField.stringValue)
    }

    func controlTextDidChange(_ notification: Notification) {
        guard let textField = notification.object as? NSTextField else {
            return
        }

        startButton?.isEnabled = AwakeDuration(minutesText: textField.stringValue) != nil
    }
}

@MainActor
protocol UserAlertPresenter {
    func showError(message: String)
}

struct AppKitUserAlertPresenter: UserAlertPresenter {
    func showError(message: String) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Mac Awake"
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
}

@MainActor
final class AwakeTimerStore: ObservableObject {
    @Published private(set) var status: TimerStatus {
        didSet {
            scheduleStatusPollingIfNeeded()
        }
    }
    @Published var visibleErrorMessage: String?

    private let client: SleepControlClient
    private let safetyNoticePresenter: SafetyNoticePresenter
    private let customDurationPresenter: CustomDurationPresenter
    private let userAlertPresenter: UserAlertPresenter
    private let terminateApplication: () -> Void
    private let now: () -> Date
    private var hasAcceptedSafetyNotice = false
    private var statusPollingTask: Task<Void, Never>?

    init(
        client: SleepControlClient,
        safetyNoticePresenter: SafetyNoticePresenter = AppKitSafetyNoticePresenter(),
        customDurationPresenter: CustomDurationPresenter = AppKitCustomDurationPresenter(),
        userAlertPresenter: UserAlertPresenter = AppKitUserAlertPresenter(),
        terminateApplication: @escaping () -> Void = { NSApplication.shared.terminate(nil) },
        now: @escaping () -> Date = Date.init
    ) {
        self.client = client
        self.safetyNoticePresenter = safetyNoticePresenter
        self.customDurationPresenter = customDurationPresenter
        self.userAlertPresenter = userAlertPresenter
        self.terminateApplication = terminateApplication
        self.now = now
        self.status = (try? client.status()) ?? .inactive
        scheduleStatusPollingIfNeeded()
    }

    deinit {
        statusPollingTask?.cancel()
    }

    var menuBarTitle: String {
        RemainingTimeFormatter.menuBarLabel(for: status, now: now())
    }

    /// The running timer's duration when it is not one of the presets.
    var activeCustomDuration: AwakeDuration? {
        guard let duration = status.activeTimer?.duration, !duration.isPreset else {
            return nil
        }

        return duration
    }

    func isActiveDuration(_ duration: AwakeDuration) -> Bool {
        status.isActiveDuration(duration)
    }

    func dropdownRemainingText(for duration: AwakeDuration) -> String? {
        guard let activeTimer = status.activeTimer, activeTimer.duration == duration else {
            return nil
        }

        return RemainingTimeFormatter.dropdownRemainingText(for: activeTimer, now: now())
    }

    func select(_ duration: AwakeDuration) {
        if status.isActiveDuration(duration) {
            cancel()
        } else {
            start(duration)
        }
    }

    /// Always starts a new timer: entering the active duration restarts it instead of cancelling it.
    func startCustomDuration() {
        guard let duration = customDurationPresenter.requestCustomDuration() else {
            return
        }

        start(duration)
    }

    func quit() {
        if status.isActive {
            cancel()

            guard !status.isActive else {
                return
            }
        }

        terminateApplication()
    }

    func refreshForTimerTick() {
        guard let activeTimer = status.activeTimer else {
            stopStatusPolling()
            return
        }

        objectWillChange.send()

        guard now() >= activeTimer.expiresAt else {
            return
        }

        refreshStatusAfterExpiry()
    }

    private func start(_ duration: AwakeDuration) {
        guard hasAcceptedSafetyNotice || safetyNoticePresenter.confirmFirstRunSafetyNotice() else {
            return
        }

        hasAcceptedSafetyNotice = true

        do {
            status = try client.start(duration: duration)
            visibleErrorMessage = nil
        } catch {
            showError(UserVisibleSleepControlMessage.startFailure(error))
        }
    }

    private func cancel() {
        do {
            status = try client.cancel()
            visibleErrorMessage = nil
        } catch {
            showError(UserVisibleSleepControlMessage.restoreFailure(error))
        }
    }

    private func refreshStatusAfterExpiry() {
        do {
            status = try client.status()
            visibleErrorMessage = nil
        } catch {
            stopStatusPolling()
            showError(UserVisibleSleepControlMessage.restoreFailure(error))
        }
    }

    private func scheduleStatusPollingIfNeeded() {
        guard status.activeTimer != nil else {
            stopStatusPolling()
            return
        }

        guard statusPollingTask == nil else {
            return
        }

        statusPollingTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)

                guard !Task.isCancelled else {
                    return
                }

                self?.refreshForTimerTick()
            }
        }
    }

    private func stopStatusPolling() {
        statusPollingTask?.cancel()
        statusPollingTask = nil
    }

    private func showError(_ message: String) {
        visibleErrorMessage = message
        userAlertPresenter.showError(message: message)
    }
}

private enum UserVisibleSleepControlMessage {
    private static let recoveryCommand = "sudo pmset -a disablesleep 0"

    static func startFailure(_ error: Error) -> String {
        switch error as? SleepControlClientError {
        case .invalidRemoteProxy, .timedOut, .transport(_):
            return "Mac Awake helper is not installed or could not be reached. Install the helper and grant admin permission before starting a timer."
        case .invalidResponse:
            return "The Mac Awake helper returned an invalid response. Try reinstalling the helper."
        case .outdatedHelper:
            return SleepControlClientError.outdatedHelper.localizedDescription
        case .helper(let message):
            return message
        case nil:
            return "Could not start Mac Awake: \(error.localizedDescription)"
        }
    }

    static func restoreFailure(_ error: Error) -> String {
        let message: String

        switch error as? SleepControlClientError {
        case .invalidRemoteProxy, .timedOut, .transport(_):
            message = "Could not reach the Mac Awake helper to restore normal sleep behavior."
        case .invalidResponse:
            message = "The Mac Awake helper returned an invalid response while restoring normal sleep behavior."
        case .outdatedHelper:
            message = SleepControlClientError.outdatedHelper.localizedDescription
        case .helper(let helperMessage):
            message = helperMessage
        case nil:
            message = "Could not restore normal sleep behavior: \(error.localizedDescription)"
        }

        if message.contains(recoveryCommand) {
            return message
        }

        return "\(message) Run: \(recoveryCommand)"
    }
}
