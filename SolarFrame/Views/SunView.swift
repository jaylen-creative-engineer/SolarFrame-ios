import SwiftUI

struct SunView: View {
    @EnvironmentObject private var location: LocationService
    @EnvironmentObject private var glasses: GlassesDisplayManager

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let now = context.date
            let sun = SunCalculator.currentPosition(date: now, latitude: location.latitude, longitude: location.longitude)
            let report = SunCalculator.dayReport(date: now, latitude: location.latitude, longitude: location.longitude)

            NavigationStack {
                ScrollView {
                    VStack(spacing: 20) {
                        VStack(spacing: 16) {
                            HStack {
                                stat(title: "Light", value: SunCalculator.lightLabel(elevation: sun.elevation))
                                stat(title: "Elevation", value: "\(Int(sun.elevation.rounded()))°")
                                stat(title: "Azimuth", value: "\(Int(sun.azimuth.rounded()))°")
                            }

                            CompassDialView(sunAzimuth: sun.azimuth, heading: location.heading)
                                .frame(maxWidth: 240)

                            Text("Dial is fixed to the direction you're currently facing — the sun marker shows true compass direction.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding()
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))

                        VStack(alignment: .leading, spacing: 10) {
                            Text("Today's light windows").font(.headline)
                            timeRow("Sunrise", report.sunrise)
                            timeRow("Sunset", report.sunset)
                            timeRangeRow("Morning golden hour", report.morningGoldenHour)
                            timeRangeRow("Evening golden hour", report.eveningGoldenHour)
                            timeRangeRow("Morning blue hour", report.morningBlueHour)
                            timeRangeRow("Evening blue hour", report.eveningBlueHour)
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))

                        Button {
                            Task {
                                glasses.currentScreen = .sun
                                await glasses.render(sun: sun, recommendation: nil, dueNow: [])
                            }
                        } label: {
                            Label("Show on glasses", systemImage: "eyeglasses")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding()
                }
                .navigationTitle("SolarFrame")
            }
        }
    }

    private func stat(title: String, value: String) -> some View {
        VStack {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title3).bold().foregroundStyle(.orange)
        }
        .frame(maxWidth: .infinity)
    }

    private func timeRow(_ label: String, _ date: Date?) -> some View {
        HStack {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text(date.map(formatted) ?? "—").bold()
        }
        .font(.subheadline)
    }

    private func timeRangeRow(_ label: String, _ window: SunCalculator.Window) -> some View {
        HStack {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text("\(window.start.map(formatted) ?? "—")–\(window.end.map(formatted) ?? "—")").bold()
        }
        .font(.subheadline)
    }

    private func formatted(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }
}

#Preview {
    SunView()
        .environmentObject(LocationService())
        .environmentObject(GlassesDisplayManager())
}
