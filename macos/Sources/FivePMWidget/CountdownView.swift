import FivePMCore
import SwiftUI

/// Just the numbers, like the app's window.
struct CountdownView: View {
    let entry: CountdownEntry

    var body: some View {
        GeometryReader { geometry in
            let wide = geometry.size.width > geometry.size.height * 1.5
            TimeLeft(entry: entry, size: wide ? 96 : 50, subtitleSize: wide ? 17 : 13, alignment: .center)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(16)
    }
}

/// The time left as a slice of a 12-hour clock that ends at the target.
struct DialView: View {
    let entry: CountdownEntry
    private let theme = Theme()

    var body: some View {
        let minutes = entry.countdown.hours * 60 + entry.countdown.minutes
        let degrees = min(Double(minutes) / 2, 360)
        let end = Double(entry.target.hour % 12 * 60 + entry.target.minute) / 2
        VStack(spacing: 10) {
            ZStack {
                Circle().fill(theme.faint)
                Slice(start: end - degrees, degrees: degrees).fill(theme.orange).widgetAccentable()
                ForEach(0..<4) { quarter in
                    Capsule().fill(theme.isFullColor ? theme.primary.opacity(0.45) : theme.faint)
                        .frame(width: 2, height: 6)
                        .frame(maxHeight: .infinity, alignment: .top)
                        .padding(.top, 4)
                        .rotationEffect(.degrees(Double(quarter) * 90))
                }
                Circle().fill(theme.background).frame(width: 10)
            }
            .aspectRatio(1, contentMode: .fit)
            TimeLeft(entry: entry, size: 24, subtitleSize: 12, alignment: .center)
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// One dot per hour left; the last one empties minute by minute.
struct HourDotsView: View {
    let entry: CountdownEntry
    private let theme = Theme()

    var body: some View {
        GeometryReader { geometry in
            let wide = geometry.size.width > geometry.size.height * 1.5
            let minutes = entry.countdown.hours * 60 + entry.countdown.minutes
            let count = (minutes + 59) / 60
            let few = count <= 8
            let dot: CGFloat = wide ? (few ? 24 : 18) : (few ? 17 : 12)
            let gap: CGFloat = wide ? (few ? 12 : 8) : (few ? 7 : 5)
            let columns = wide ? (few ? 8 : 12) : (few ? 4 : 8)
            VStack(alignment: .leading, spacing: 0) {
                TimeLeft(entry: entry, size: wide ? 56 : 42, subtitleSize: wide ? 16 : 13)
                Spacer(minLength: 8)
                LazyVGrid(
                    columns: Array(repeating: GridItem(.fixed(dot), spacing: gap), count: columns),
                    alignment: .leading, spacing: gap
                ) {
                    ForEach(0..<count, id: \.self) { index in
                        ZStack {
                            Circle().fill(theme.faint)
                            Slice(degrees: min(Double(minutes - index * 60) / 60, 1) * 360)
                                .fill(theme.orange).widgetAccentable()
                        }
                        .frame(width: dot, height: dot)
                    }
                }
                .fixedSize()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
        .padding(18)
    }
}
