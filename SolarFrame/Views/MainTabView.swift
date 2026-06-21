import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            SunView()
                .tabItem { Label("Sun", systemImage: "sun.max.fill") }

            FrameView()
                .tabItem { Label("Frame", systemImage: "camera.viewfinder") }

            ShotsView()
                .tabItem { Label("Shots", systemImage: "list.bullet.clipboard") }

            SettingsView()
                .tabItem { Label("Setup", systemImage: "gearshape.fill") }
        }
        .tint(.orange)
    }
}

#Preview {
    MainTabView()
        .environmentObject(LocationService())
        .environmentObject(ShotListStore())
        .environmentObject(GlassesDisplayManager())
}
