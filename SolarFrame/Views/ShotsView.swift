import SwiftUI

struct ShotsView: View {
    @EnvironmentObject private var shotList: ShotListStore
    @EnvironmentObject private var location: LocationService
    @EnvironmentObject private var glasses: GlassesDisplayManager

    @State private var title = ""
    @State private var notes = ""
    @State private var targetWindow: TargetWindow = .anytime
    @State private var lightingStyle: LightingStyle?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let currentWindow = currentWindowKey(at: context.date)
            let dueNow = shotList.shotsDueNow(currentWindow: currentWindow)

            NavigationStack {
                Form {
                    Section("Add a shot") {
                        TextField("Shot title", text: $title)
                        TextField("Notes / framing / gear", text: $notes, axis: .vertical)
                        Picker("Target window", selection: $targetWindow) {
                            ForEach(TargetWindow.allCases) { w in
                                Text(w.displayName).tag(w)
                            }
                        }
                        Picker("Lighting style", selection: $lightingStyle) {
                            Text("No style tag").tag(LightingStyle?.none)
                            ForEach(LightingStyle.allCases) { s in
                                Text(s.displayName).tag(LightingStyle?.some(s))
                            }
                        }
                        Button("Add to shot list") {
                            guard !title.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                            shotList.add(title: title, notes: notes, lightingStyle: lightingStyle, targetWindow: targetWindow)
                            title = ""
                            notes = ""
                        }
                    }

                    Section("Due now") {
                        if dueNow.isEmpty {
                            Text("Nothing tagged for the current light window.")
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(dueNow) { shot in
                                shotRow(shot)
                            }
                        }
                    }

                    Section("All shots") {
                        if shotList.shots.isEmpty {
                            Text("No shots yet — add one above.")
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(shotList.shots) { shot in
                                shotRow(shot)
                            }
                        }
                    }

                    Button {
                        Task {
                            glasses.currentScreen = .shots
                            let sun = SunCalculator.currentPosition(date: context.date, latitude: location.latitude, longitude: location.longitude)
                            await glasses.render(sun: sun, recommendation: nil, dueNow: dueNow)
                        }
                    } label: {
                        Label("Show due-now list on glasses", systemImage: "eyeglasses")
                    }
                }
                .navigationTitle("Shots")
            }
        }
    }

    private func shotRow(_ shot: Shot) -> some View {
        HStack {
            VStack(alignment: .leading) {
                Text(shot.title)
                    .strikethrough(shot.status == .done)
                    .foregroundStyle(shot.status == .done ? .secondary : .primary)
                let meta = [shot.targetWindow != .anytime ? shot.targetWindow.displayName : nil, shot.lightingStyle?.displayName, shot.notes.isEmpty ? nil : shot.notes]
                    .compactMap { $0 }
                    .joined(separator: " · ")
                if !meta.isEmpty {
                    Text(meta).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            Button(shot.status == .done ? "Undo" : "Done") {
                shotList.setStatus(id: shot.id, status: shot.status == .done ? .planned : .done)
            }
            .buttonStyle(.bordered)
            .tint(.green)
            Button(role: .destructive) {
                shotList.remove(id: shot.id)
            } label: {
                Image(systemName: "trash")
            }
        }
    }

    private func currentWindowKey(at date: Date) -> TargetWindow {
        let report = SunCalculator.dayReport(date: date, latitude: location.latitude, longitude: location.longitude)
        func within(_ w: SunCalculator.Window) -> Bool {
            guard let s = w.start, let e = w.end else { return false }
            return date >= s && date <= e
        }
        if within(report.morningGoldenHour) { return .morningGoldenHour }
        if within(report.eveningGoldenHour) { return .eveningGoldenHour }
        if within(report.morningBlueHour) { return .morningBlueHour }
        if within(report.eveningBlueHour) { return .eveningBlueHour }
        return .anytime
    }
}

#Preview {
    ShotsView()
        .environmentObject(ShotListStore())
        .environmentObject(LocationService())
        .environmentObject(GlassesDisplayManager())
}
