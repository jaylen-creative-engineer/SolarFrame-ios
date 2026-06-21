import SwiftUI

struct FrameView: View {
    @EnvironmentObject private var location: LocationService
    @EnvironmentObject private var glasses: GlassesDisplayManager

    @State private var style: LightingStyle = .frontLit
    @State private var subjectFacingText: String = ""

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let sun = SunCalculator.currentPosition(date: context.date, latitude: location.latitude, longitude: location.longitude)
            let subjectFacing = Double(subjectFacingText)
            let recommendation = PlacementAdvisor.recommend(sun: sun, style: style, subjectFacing: subjectFacing)

            NavigationStack {
                ScrollView {
                    VStack(spacing: 20) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Desired lighting style").font(.headline)
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                                ForEach(LightingStyle.allCases) { option in
                                    Button(option.displayName) { style = option }
                                        .buttonStyle(.bordered)
                                        .tint(style == option ? .orange : .gray)
                                }
                            }

                            TextField("Subject facing, optional (°)", text: $subjectFacingText)
                                .keyboardType(.numberPad)
                                .textFieldStyle(.roundedBorder)
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))

                        VStack(alignment: .leading, spacing: 10) {
                            Text("Recommendation").font(.headline)

                            Text("Shoot from \(headingText(recommendation))")
                                .font(.title2).bold().foregroundStyle(.orange)

                            Text("(heading measured from the subject toward the camera) · shadows fall toward \(Int(recommendation.shadowFallsToward.rounded()))°")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            ForEach(recommendation.notes, id: \.self) { note in
                                HStack(alignment: .top, spacing: 6) {
                                    Text("•")
                                    Text(note)
                                        .foregroundStyle(note.localizedCaseInsensitiveContains("flare") ? .red : .primary)
                                }
                                .font(.subheadline)
                            }
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))

                        Button {
                            Task {
                                glasses.currentScreen = .frame
                                await glasses.render(sun: sun, recommendation: recommendation, dueNow: [])
                            }
                        } label: {
                            Label("Show on glasses", systemImage: "eyeglasses")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding()
                }
                .navigationTitle("Frame")
            }
        }
    }

    private func headingText(_ reco: PlacementAdvisor.Recommendation) -> String {
        reco.cameraHeadingOptions.map { "\(Int($0.rounded()))°" }.joined(separator: " or ")
    }
}

#Preview {
    FrameView()
        .environmentObject(LocationService())
        .environmentObject(GlassesDisplayManager())
}
