import SwiftUI
import MWDATCore

struct SettingsView: View {
    @EnvironmentObject private var location: LocationService
    @EnvironmentObject private var glasses: GlassesDisplayManager

    var body: some View {
        NavigationStack {
            Form {
                Section("Location") {
                    LabeledContent("Latitude", value: String(format: "%.4f", location.latitude))
                    LabeledContent("Longitude", value: String(format: "%.4f", location.longitude))
                    LabeledContent("Heading", value: "\(Int(location.heading.rounded()))°")
                    Button("Request location permission") {
                        location.requestPermission()
                    }
                    Text("Location and compass heading come from this iPhone's own sensors (CoreLocation) — the Wearables Device Access Toolkit does not currently expose GPS/compass from the glasses themselves, only camera and audio.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Glasses display") {
                    LabeledContent("Session state", value: glasses.sessionState)
                    LabeledContent("Display state", value: glasses.displayState)
                    if let error = glasses.lastError {
                        Text(error).font(.caption).foregroundStyle(.red)
                    }
                    Button("Connect to glasses") {
                        Task { await glasses.connect() }
                    }
                    Button("Disconnect", role: .destructive) {
                        Task { await glasses.disconnect() }
                    }
                    Button("Start pairing / registration") {
                        try? Wearables.shared.startRegistration()
                    }
                }

                Section {
                    Text("SolarFrame v1 · Sun position, camera placement, and shot list, mirrored between this app and the standalone web build in /web for Meta's web SDK path.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Setup")
        }
    }
}

#Preview {
    SettingsView()
        .environmentObject(LocationService())
        .environmentObject(GlassesDisplayManager())
}
