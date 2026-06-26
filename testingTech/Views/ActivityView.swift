import SwiftUI
import SwiftData

struct ActivityView: View {
    @Query(sort: \MatchRecord.timestamp, order: .reverse) private var matchRecords: [MatchRecord]

    var body: some View {
        Group {
            if matchRecords.isEmpty {
                ContentUnavailableView {
                    Label("No matches yet", systemImage: "person.2.slash")
                } description: {
                    Text("Check in to a venue, go open, and start connecting.")
                }
            } else {
                List(matchRecords) { record in
                    MatchHistoryRow(record: record)
                }
            }
        }
        .navigationTitle("Activity")
    }
}

struct MatchHistoryRow: View {
    let record: MatchRecord

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(Color.appPrimary.opacity(0.2))
                .frame(width: 44, height: 44)
                .overlay(
                    Text(String(record.peerName.prefix(1)))
                        .fontWeight(.bold)
                        .foregroundStyle(Color.appPrimary)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(record.peerName)
                    .fontWeight(.semibold)
                if let venue = record.venueName {
                    Text(venue)
                        .font(.caption)
                        .foregroundStyle(Color.appPrimary)
                }
                Text(record.timestamp, style: .relative)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if record.distance > 0 {
                Text(String(format: "%.1fm", record.distance))
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 4)
    }
}
