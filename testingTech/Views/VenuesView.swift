import SwiftUI
import CoreLocation

struct VenuesView: View {
    @Environment(RealVenueService.self) private var venueService

    var body: some View {
        List {
            if venueService.locationAuthStatus == .notDetermined {
                Section {
                    Button("Allow location access") {
                        venueService.requestPermission()
                    }
                    .foregroundStyle(Color.appPrimary)
                }
            }

            if let venue = venueService.currentVenue {
                Section("Checked in") {
                    VenueRowView(venue: venue, isCurrentVenue: true) {
                        Task { await venueService.checkOut() }
                    }
                }
            }

            Section("Nearby venues") {
                if venueService.nearbyVenues.isEmpty {
                    Text("No venues found nearby")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(venueService.nearbyVenues) { venue in
                        VenueRowView(
                            venue: venue,
                            isCurrentVenue: venueService.currentVenue?.id == venue.id
                        ) {
                            Task { try? await venueService.checkIn(to: venue) }
                        }
                    }
                }
            }
        }
        .navigationTitle("Venues")
        .onAppear {
            venueService.startUpdating()
        }
    }
}

struct VenueRowView: View {
    let venue: Venue
    let isCurrentVenue: Bool
    let action: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: categoryIcon)
                .font(.title2)
                .foregroundStyle(Color.appPrimary)
                .frame(width: 36)

            VStack(alignment: .leading, spacing: 3) {
                Text(venue.name)
                    .fontWeight(.semibold)
                Text(venue.category.rawValue.capitalized)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let prompt = venue.currentPrompt {
                    Text(prompt.text)
                        .font(.caption)
                        .italic()
                        .foregroundStyle(Color.appPrimary)
                        .padding(.top, 2)
                }
            }

            Spacer()

            Button(isCurrentVenue ? "Check out" : "Check in", action: action)
                .buttonStyle(.bordered)
                .tint(isCurrentVenue ? .red : Color.appPrimary)
                .controlSize(.small)
        }
        .padding(.vertical, 4)
    }

    private var categoryIcon: String {
        switch venue.category {
        case .cafe: "cup.and.saucer"
        case .coworking: "laptopcomputer"
        case .library: "books.vertical"
        case .other: "mappin"
        }
    }
}
