import SwiftUI

/// The panel behind "Custom Time…": starts a time once, or edits which times the menu offers.
struct CustomTimeView: View {
    @ObservedObject var store: AwakeTimerStore
    let start: (AwakeTime) -> Void
    let done: () -> Void

    @State private var draft = AwakeTimeDraft()
    @State private var lastSaved: AwakeTime?

    private static let longRunSeconds = 4 * 3_600
    private static let rowHeight: CGFloat = 26
    /// The half row shows that a longer list scrolls.
    private static let visibleRows = 5.5

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            VStack(alignment: .leading, spacing: 12) {
                header
                kindPicker
                HStack(spacing: 8) {
                    TimeField(text: $draft.fields.hours, unit: hoursUnit) { draft.stepHours($0) }
                    TimeField(text: $draft.fields.minutes, unit: minutesUnit) { draft.stepMinutes($0) }
                }
                result(now: timeline.date)
                actions
                Divider()
                savedTimes
            }
            .padding(16)
            .frame(width: 320)
        }
        .onChange(of: draft) { lastSaved = nil }
    }

    private var header: some View {
        HStack {
            Text("Custom time").font(.headline)
            Spacer()
            Button("Done", action: done).keyboardShortcut(.cancelAction)
        }
    }

    private var kindPicker: some View {
        Picker("Stay awake", selection: $draft.kind) {
            Text("For a length").tag(AwakeTimeDraft.Kind.length)
            Text("Until a time").tag(AwakeTimeDraft.Kind.until)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .fillWidth()
    }

    @ViewBuilder
    private func result(now: Date) -> some View {
        let seconds = draft.time?.seconds(from: now) ?? 0

        VStack(alignment: .leading, spacing: 4) {
            switch draft.time {
            case nil:
                Text("Set at least 1 minute.")
            case .length:
                Text("Ends at \(AwakeTime.clockText(now.addingTimeInterval(TimeInterval(seconds)), now: now))")
            case .until:
                Text("\(AwakeTime.lengthText(minutes: (seconds + 59) / 60)) from now")
            }

            if seconds >= Self.longRunSeconds {
                Text("Long runs drain the battery and trap heat. Keep your Mac plugged in and ventilated.")
                    .font(.callout)
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .monospacedDigit()
    }

    private var actions: some View {
        HStack(spacing: 8) {
            Button {
                draft.time.map(start)
            } label: {
                Text("Start Once").frame(maxWidth: .infinity)
            }
            .disabled(draft.time == nil)

            Button {
                draft.time.map(save)
            } label: {
                Text(saveTitle).frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(draft.time == nil || isSaved)
        }
        .controlSize(.large)
    }

    private var savedTimes: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("In your menu").foregroundStyle(.secondary)

            if store.savedTimes.isEmpty {
                Text("No times yet. Add one above.").frame(height: Self.rowHeight)
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(store.savedTimes, id: \.self, content: savedRow)
                    }
                }
                .scrollBounceBehavior(.basedOnSize)
                .frame(height: min(CGFloat(store.savedTimes.count), Self.visibleRows) * Self.rowHeight)
            }

            if store.savedTimes != AwakeTime.defaults {
                Button("Restore 5, 30 and 60 minutes") {
                    lastSaved = nil
                    store.restoreDefaultTimes()
                }
                .buttonStyle(.link)
            }
        }
    }

    private func savedRow(_ time: AwakeTime) -> some View {
        let title = store.title(for: time)

        return HStack {
            Text(title)
            Spacer()
            Button {
                store.removeSaved(time)
            } label: {
                Image(systemName: "minus.circle").imageScale(.large)
            }
            .buttonStyle(.borderless)
            .help("Remove \(title)")
            .accessibilityLabel("Remove \(title)")
        }
        .padding(.horizontal, 6)
        .frame(height: Self.rowHeight)
        .background(time == lastSaved ? AnyShapeStyle(.quaternary) : AnyShapeStyle(.clear), in: .rect(cornerRadius: 6))
    }

    private var isSaved: Bool {
        draft.time.map(store.savedTimes.contains) ?? false
    }

    private var saveTitle: String {
        guard isSaved else {
            return "Add to Menu"
        }

        return draft.time == lastSaved ? "Added" : "Already in Menu"
    }

    private var hoursUnit: String {
        draft.kind == .length && Int(draft.fields.hours) != 1 ? "hours" : "hour"
    }

    private var minutesUnit: String {
        draft.kind == .length && Int(draft.fields.minutes) != 1 ? "minutes" : "minute"
    }

    private func save(_ time: AwakeTime) {
        store.save(time)
        lastSaved = time
    }
}

private struct TimeField: View {
    @Binding var text: String
    let unit: String
    let step: (Int) -> Void

    /// Raw keystrokes. Writing them straight to `text` would leave rejected characters on screen,
    /// because a cleaned value that did not change does not redraw the field.
    @State private var typed = ""

    var body: some View {
        HStack(spacing: 4) {
            TextField(unit, text: $typed)
                .textFieldStyle(.plain)
                .font(.system(size: 28, weight: .semibold))
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
                .frame(width: 40)
            Text(unit).foregroundStyle(.secondary).fixedSize()
            Spacer(minLength: 0)
            Stepper(unit, onIncrement: { step(1) }, onDecrement: { step(-1) }).labelsHidden()
        }
        .padding(.horizontal, 8)
        .frame(height: 50)
        .background(.quaternary.opacity(0.6), in: .rect(cornerRadius: 10))
        .onAppear { typed = text }
        .onChange(of: typed) {
            text = typed
            typed = text
        }
        .onChange(of: text) { typed = text }
    }
}

private extension View {
    /// Segmented controls fill their width by default only before macOS 26.
    @ViewBuilder
    func fillWidth() -> some View {
        if #available(macOS 26, *) {
            buttonSizing(.flexible)
        } else {
            self
        }
    }
}
