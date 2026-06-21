import Foundation
import MWDATCore
import MWDATDisplay

/// Wraps the Meta Wearables Device Access Toolkit (DAT) display
/// capability so the rest of the app can just call `show(...)` with the
/// current sun/placement/shot-list state, without worrying about
/// session lifecycle.
///
/// API surface here matches Meta's documented iOS Display integration
/// guide (MWDATCore + MWDATDisplay, SDK 0.7) as of June 2026:
/// https://wearables.developer.meta.com/docs/develop/dat/display-ios/
/// https://wearables.developer.meta.com/docs/develop/dat/build-integration-ios/
///
/// Before this will run on real glasses you must:
///  1. Add the `meta-wearables-dat-ios` Swift package (see ios/README.md).
///  2. Register an app + bundle ID in the Wearables Developer Center and
///     fill in `MetaAppID` / `ClientToken` / `TeamID` in Info.plist.
///  3. Run on a physical device paired with Meta Ray-Ban Display glasses
///     (Display sessions are not supported in the iOS Simulator).
@MainActor
final class GlassesDisplayManager: ObservableObject {

    enum Screen: Equatable {
        case sun
        case frame
        case shots
    }

    @Published private(set) var sessionState: String = "idle"
    @Published private(set) var displayState: String = "idle"
    @Published private(set) var lastError: String?
    @Published var currentScreen: Screen = .sun

    private var wearables: WearablesInterface?
    private var session: DeviceSession?
    private var display: Display?

    /// Call once at app launch.
    func configure() {
        do {
            try Wearables.configure()
            wearables = Wearables.shared
        } catch {
            lastError = "Failed to configure Wearables SDK: \(error)"
        }
    }

    /// Starts a device session and attaches the display capability.
    /// Safe to call again if the session was previously stopped.
    func connect() async {
        guard let wearables else {
            lastError = "Wearables SDK not configured — call configure() first."
            return
        }
        do {
            let newSession = try wearables.createSession()
            session = newSession

            Task {
                for await state in newSession.stateStream() {
                    sessionState = "\(state)"
                }
            }

            try newSession.start()

            let newDisplay = try newSession.addDisplay()
            display = newDisplay

            Task {
                for await state in newDisplay.statePublisher.stream {
                    displayState = "\(state)"
                }
            }

            await newDisplay.start()
        } catch {
            lastError = "Failed to connect to glasses display: \(error)"
        }
    }

    func disconnect() async {
        await display?.stop()
        session?.stop()
        display = nil
        session = nil
    }

    /// Pushes the current app state to the lens as a single screen.
    /// Each `send()` call replaces the whole display (no incremental
    /// diffing), so we rebuild the full FlexBox tree every time.
    func render(sun: SolarMath.Position, recommendation: PlacementAdvisor.Recommendation?, dueNow: [Shot]) async {
        guard let display else { return }
        let view = buildView(sun: sun, recommendation: recommendation, dueNow: dueNow)
        do {
            try await display.send(view)
        } catch let error as DisplayError {
            handle(error)
        } catch {
            lastError = "Unexpected display error: \(error)"
        }
    }

    private func handle(_ error: DisplayError) {
        switch error {
        case .deviceDisconnected:
            lastError = "Glasses disconnected — reconnect to keep using the display."
        case .connectionNotAvailable:
            lastError = "No connection available to the glasses."
        case .deviceNotFound:
            lastError = "Glasses not found — make sure they're paired and nearby."
        case .invalidVideoURL:
            lastError = "Invalid video URL."
        case .displayError(let message):
            lastError = "Glasses reported a display error: \(message)"
        @unknown default:
            lastError = "Unknown display error."
        }
    }

    // MARK: - View building

    private func buildView(sun: SolarMath.Position, recommendation: PlacementAdvisor.Recommendation?, dueNow: [Shot]) -> FlexBox {
        switch currentScreen {
        case .sun:
            return sunScreen(sun: sun)
        case .frame:
            return frameScreen(recommendation: recommendation)
        case .shots:
            return shotsScreen(dueNow: dueNow)
        }
    }

    // Note: Meta's documented `Button` initializer examples all pass
    // `iconName:`. If your SDK version requires it (rather than
    // defaulting to none), add e.g. `iconName: nil` or a real
    // `IconName` case here — check autocomplete in Xcode against the
    // version of meta-wearables-dat-ios you've pinned.
    private func navRow() -> FlexBox {
        FlexBox(direction: .row, spacing: 8, alignment: .center) {
            Button(label: "Sun", style: currentScreen == .sun ? .primary : .outline) { [weak self] in
                self?.currentScreen = .sun
            }
            Button(label: "Frame", style: currentScreen == .frame ? .primary : .outline) { [weak self] in
                self?.currentScreen = .frame
            }
            Button(label: "Shots", style: currentScreen == .shots ? .primary : .outline) { [weak self] in
                self?.currentScreen = .shots
            }
        }
    }

    private func sunScreen(sun: SolarMath.Position) -> FlexBox {
        let label = SunCalculator.lightLabel(elevation: sun.elevation)
        return FlexBox(direction: .column, spacing: 10, padding: EdgeInsets(all: 16)) {
            Text(label, style: .heading)
            Text("Elevation \(Int(sun.elevation.rounded()))°  ·  Azimuth \(Int(sun.azimuth.rounded()))°", style: .body)
            Text("Point the camera, then check the Frame tab for where to stand.", style: .meta, color: .secondary)
            navRow()
        }
    }

    private func frameScreen(recommendation: PlacementAdvisor.Recommendation?) -> FlexBox {
        guard let recommendation else {
            return FlexBox(direction: .column, spacing: 10, padding: EdgeInsets(all: 16)) {
                Text("Pick a lighting style on your phone", style: .body)
                navRow()
            }
        }
        let headings = recommendation.cameraHeadingOptions.map { "\(Int($0.rounded()))°" }.joined(separator: " or ")
        return FlexBox(direction: .column, spacing: 10, padding: EdgeInsets(all: 16)) {
            Text(recommendation.style.displayName, style: .heading)
            Text("Shoot from \(headings)", style: .body)
            if recommendation.flareRisk {
                Text("⚠ High flare risk — use a lens hood", style: .body, color: .secondary)
            }
            if let firstNote = recommendation.notes.first {
                Text(firstNote, style: .meta, color: .secondary)
            }
            navRow()
        }
    }

    private func shotsScreen(dueNow: [Shot]) -> FlexBox {
        FlexBox(direction: .column, spacing: 8, padding: EdgeInsets(all: 16)) {
            Text("Due now", style: .heading)
            if dueNow.isEmpty {
                Text("Nothing tagged for this light window.", style: .body, color: .secondary)
            } else {
                for shot in dueNow.prefix(4) {
                    FlexBox(direction: .row, spacing: 8, crossAlignment: .center) {
                        Icon(name: .checkmarkCircle, style: .outline)
                        Text(shot.title, style: .body)
                    }
                }
            }
            navRow()
        }
    }
}
