import SwiftUI

/// Under the iCloud switch: when this device last synced, as "2 min ago", in a "Sync now" row.
public struct SyncStatus: View {
    @ObservedObject var cloud: CloudSync

    public init(cloud: CloudSync) { self.cloud = cloud }

    public var body: some View {
        // Once a minute, so that "1 min ago" moves on.
        TimelineView(.periodic(from: .now, by: 60)) { context in
            Button { cloud.syncNow() } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Sync now").foregroundStyle(.tint)
                    when(context.date).font(.footnote)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .disabled(cloud.isSyncing)
        }
    }

    private func when(_ now: Date) -> some View {
        Group {
            if cloud.isSyncing {
                Text("Syncing…")
            } else if let last = cloud.lastSynced {
                Text("Last synced \(Self.relative(last, now: now))")
            } else {
                Text("Not synced yet")
            }
        }
        .foregroundStyle(.secondary)
    }

    /// "just now" for the first minute, then "2 min ago", "3 hr ago", "5 days ago".
    static func relative(_ date: Date, now: Date) -> String {
        if now.timeIntervalSince(date) < 60 { return String(localized: "just now") }
        let format = RelativeDateTimeFormatter()
        format.unitsStyle = .short
        return format.localizedString(for: date, relativeTo: now)
    }
}
