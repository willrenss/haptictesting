import SwiftUI
#if canImport(NearbyInteraction) && os(iOS)
import NearbyInteraction
#endif

struct ProfileView: View {
    @Environment(AuthService.self) private var authService
    @Environment(RealProximityService.self) private var proximity
    @State private var isEditingName = false
    @State private var nameInput = ""

    var body: some View {
        Form {
            Section {
                HStack(spacing: 16) {
                    Circle()
                        .fill(Color.appPrimary.opacity(0.2))
                        .frame(width: 64, height: 64)
                        .overlay(
                            Text(String((authService.currentUser?.displayName ?? "?").prefix(1)))
                                .font(.title.bold())
                                .foregroundStyle(Color.appPrimary)
                        )
                    VStack(alignment: .leading, spacing: 2) {
                        Text(authService.currentUser?.displayName ?? "—")
                            .font(.headline)
                        Text("Member")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Edit") {
                        nameInput = authService.currentUser?.displayName ?? ""
                        isEditingName = true
                    }
                    .font(.caption)
                }
                .padding(.vertical, 4)
            }

            Section("Status") {
                ForEach(OpenStatus.allCases, id: \.self) { status in
                    HStack {
                        Circle()
                            .fill(statusColor(status))
                            .frame(width: 8, height: 8)
                        Text(status.label)
                        Spacer()
                        if proximity.openStatus == status {
                            Image(systemName: "checkmark")
                                .foregroundStyle(Color.appPrimary)
                                .fontWeight(.semibold)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { proximity.openStatus = status }
                }
            }

            Section("Device") {
                LabeledContent("UWB support") {
                    #if canImport(NearbyInteraction) && os(iOS)
                    let supported = NISession.deviceCapabilities.supportsPreciseDistanceMeasurement
                    Text(supported ? "Available" : "Not available")
                        .foregroundStyle(supported ? .green : Color(white: 0.5))
                    #else
                    Text("Not available")
                        .foregroundStyle(Color(white: 0.5))
                    #endif
                }
                LabeledContent("App version", value: "1.0.0")
            }

            Section {
                Button("Sign out", role: .destructive) {
                    authService.signOut()
                }
            }
        }
        .navigationTitle("Profile")
        .alert("Edit name", isPresented: $isEditingName) {
            TextField("Display name", text: $nameInput)
            Button("Save") {
                authService.updateDisplayName(nameInput)
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func statusColor(_ status: OpenStatus) -> Color {
        switch status {
        case .open: .green
        case .closed: Color(white: 0.5)
        case .invisible: .purple
        }
    }
}
