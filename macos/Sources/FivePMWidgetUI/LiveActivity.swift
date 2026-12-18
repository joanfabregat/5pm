#if os(iOS)
import ActivityKit
import FivePMCore
import SwiftUI
import WidgetKit

/// The day's countdown as a Live Activity: on the Lock Screen and in the Dynamic Island.
public struct CountdownAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable, Sendable {
        /// When the day starts and ends.
        public var start: Date
        public var end: Date
        public var countsOvertime: Bool
        /// "5:00 PM" or "17:00", as the app writes it.
        public var endLabel: String

        public init(start: Date, end: Date, countsOvertime: Bool, endLabel: String) {
            (self.start, self.end, self.countsOvertime, self.endLabel) = (start, end, countsOvertime, endLabel)
        }
    }

    public init() {}
}

/// The time left needs no updates: the system counts down to the end, then up from it in overtime. The activity
/// goes stale at the end, which changes "until" to "since".
public struct CountdownLiveActivity: Widget {
    public init() {}

    public var body: some WidgetConfiguration {
        ActivityConfiguration(for: CountdownAttributes.self) { context in
            LockScreenView(state: context.state, isOver: context.isStale)
                .activityBackgroundTint(Sky.day)
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            let state = context.state
            let isOver = context.isStale
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label("5pm", systemImage: "sun.horizon.fill")
                        .font(.headline)
                        .foregroundStyle(Sky.sun)
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    TimeLeftText(state: state, isOver: isOver, width: 100, alignment: .trailing)
                        .font(SpaceGrotesk.font(size: 28, weight: 700, tabularDigits: true))
                        .foregroundStyle(.white)
                        .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    DayProgress(state: state, isOver: isOver)
                        .padding(.horizontal, 4)
                }
            } compactLeading: {
                Image(systemName: isOver ? "moon.fill" : "sun.horizon.fill")
                    .foregroundStyle(Sky.sun)
            } compactTrailing: {
                TimeLeftText(state: state, isOver: isOver, width: 56, alignment: .trailing)
                    .font(.body.monospacedDigit().weight(.semibold))
                    .foregroundStyle(Sky.sun)
            } minimal: {
                ProgressView(timerInterval: state.start...state.end, countsDown: true) {
                    EmptyView()
                } currentValueLabel: {
                    Image(systemName: "sun.horizon.fill").font(.caption2)
                }
                .progressViewStyle(.circular)
                .tint(Sky.sun)
                .foregroundStyle(Sky.sun)
            }
            .keylineTint(Sky.sun)
        }
    }
}

/// The colours of the Sunset widget.
private enum Sky {
    static let day = Color(red: 0.71, green: 0.27, blue: 0.16)
    static let sun = Color(red: 1, green: 0.89, blue: 0.64)
    static let cream = Color(red: 1, green: 0.945, blue: 0.89)
}

/// "7:19", then "59 min" in the last hour, counting down to the end, then up from it in overtime.
private struct TimeLeftText: View {
    let state: CountdownAttributes.ContentState
    let isOver: Bool
    /// The system picks the longest way to write the time that fits: with more room it writes "7 hr 19 min".
    let width: CGFloat
    let alignment: TextAlignment

    var body: some View {
        if #available(iOS 18, *) {
            Text(.currentDate, format: format)
                .textVariant(.sizeDependent)
                .monospacedDigit()
                .lineLimit(1)
                // The text fills the width it is given.
                .multilineTextAlignment(alignment)
                .frame(width: width)
        } else {
            // Before iOS 18, the system only counts with seconds, which need more room.
            withSeconds
                .monospacedDigit()
                .multilineTextAlignment(alignment)
                .frame(maxWidth: width * 1.25)
        }
    }

    /// In whole minutes, rounded down like the app's own countdown. It stops at 0 without overtime.
    @available(iOS 18, *) private var format: SystemFormatStyle.Timer {
        isOver && state.countsOvertime
            ? .timer(
                countingUpIn: state.end..<state.end.addingTimeInterval(24 * 3600), maxFieldCount: 2,
                maxPrecision: .seconds(60))
            : .timer(countingDownIn: state.start..<state.end, maxFieldCount: 2, maxPrecision: .seconds(60))
    }

    private var withSeconds: Text {
        if isOver, !state.countsOvertime {
            Text("0:00")
        } else if isOver {
            // A timer counts up from a date in the past.
            Text(state.end, style: .timer)
        } else {
            // As digits, where a plain timer may spell "2 hours, 14 minutes" out.
            Text(timerInterval: state.start...state.end, countsDown: true)
        }
    }
}

/// The day so far, as a bar, over "until 5:00 PM".
private struct DayProgress: View {
    let state: CountdownAttributes.ContentState
    let isOver: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ProgressView(timerInterval: state.start...state.end, countsDown: false) {
                EmptyView()
            } currentValueLabel: {
                EmptyView()
            }
            .tint(Sky.sun)
            Text("\(isOver ? "since" : "until") \(state.endLabel)")
                .font(SpaceGrotesk.font(size: 14, weight: 400))
                .foregroundStyle(Sky.cream)
        }
    }
}

/// The banner on the Lock Screen: the time left, and the day's progress.
private struct LockScreenView: View {
    let state: CountdownAttributes.ContentState
    let isOver: Bool

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                TimeLeftText(state: state, isOver: isOver, width: 140, alignment: .leading)
                    .font(SpaceGrotesk.font(size: 40, weight: 700, tabularDigits: true))
                    .foregroundStyle(.white)
                DayProgress(state: state, isOver: isOver)
            }
            Image(systemName: isOver ? "moon.fill" : "sun.horizon.fill")
                .font(.system(size: 34))
                .foregroundStyle(Sky.sun)
        }
        .padding(18)
    }
}
#endif
