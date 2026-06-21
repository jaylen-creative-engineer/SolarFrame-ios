import SwiftUI
import MWDATCore

@main
struct SolarFrameApp: App {
    @StateObject private var locationService = LocationService()
    @StateObject private var shotListStore = ShotListStore()
    @StateObject private var glassesManager = GlassesDisplayManager()

    init() {
        // Configuring the Wearables SDK is cheap and safe to call even
        // if the user never pairs glasses this session.
    }

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environmentObject(locationService)
                .environmentObject(shotListStore)
                .environmentObject(glassesManager)
                .onAppear {
                    locationService.requestPermission()
                    glassesManager.configure()
                }
                .onOpenURL { url in
                    Task {
                        // Required so the Meta AI app can hand control back
                        // to SolarFrame after the user approves pairing.
                        try? await Wearables.shared.handleUrl(url)
                    }
                }
        }
    }
}
