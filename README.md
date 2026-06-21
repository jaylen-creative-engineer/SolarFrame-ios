# SolarFrame — iOS app

SwiftUI companion app that pushes sun position, camera placement, and
shot-list guidance to Meta Ray-Ban Display glasses via the **Meta
Wearables Device Access Toolkit (DAT)**.

This folder contains source files only — there's no `.xcodeproj`
checked in (Xcode projects don't translate well to plain text files, and
the project needs your bundle ID / signing team anyway). Setup takes
about 10 minutes:

## 1. Create the Xcode project

1. Xcode → File → New → Project → **App**.
2. Product name: `SolarFrame`. Interface: **SwiftUI**. Language: **Swift**.
3. Save it anywhere outside this `ios/` folder (e.g. one level up), or
   delete the auto-generated `ContentView.swift` / `SolarFrameApp.swift`
   and drag in this folder's contents instead.
4. Drag the `SolarFrame/App`, `SolarFrame/Models`, `SolarFrame/Services`,
   and `SolarFrame/Views` groups from this `ios/` folder into your Xcode
   project (check "Copy items if needed").
5. Replace the project's `Info.plist` with `SolarFrame/Resources/Info.plist`
   from this folder (or merge the keys in), and set `$(META_APP_ID)`,
   `$(CLIENT_TOKEN)`, `$(DEVELOPMENT_TEAM)` as build settings or literal
   values (see step 3 below).

## 2. Add the Device Access Toolkit Swift package

1. File → Add Package Dependencies…
2. URL: `https://github.com/facebook/meta-wearables-dat-ios`
3. Pick the latest tagged version, add it to the SolarFrame target.

This gives you the `MWDATCore`, `MWDATCamera`, and `MWDATDisplay`
modules already imported throughout this codebase.

## 3. Register the app in the Wearables Developer Center

1. Go to https://developer.meta.com/wearables and sign in with the org
   you already have set up.
2. Create a project, register `SolarFrame`'s bundle identifier, and copy
   the generated **Meta App ID** and **Client Token**.
3. In Xcode, under Signing & Capabilities, note your **Team ID**.
4. Fill those three values into `Info.plist` (`MetaAppID`, `ClientToken`,
   `TeamID` under the `MWDAT` dict) — either as literal strings or via
   build setting variables (`$(META_APP_ID)` etc. in an `.xcconfig`).

Full reference: https://wearables.developer.meta.com/docs/develop/dat/getting-started-toolkit/

## 4. Run it

- **Without glasses**: the Sun, Frame, and Shots tabs all work standalone
  on the phone — they only need location permission. Use the Mock Device
  Kit (https://wearables.developer.meta.com/docs/develop/dat/testing-mdk-ios/)
  to simulate a paired device if you want to exercise the glasses code
  paths without hardware.
- **With glasses**: build to a physical device (Display sessions aren't
  supported in the Simulator), pair via Settings → Setup tab → "Start
  pairing / registration," then "Connect to glasses." Tapping "Show on
  glasses" on any tab pushes that screen to the lens.

## Where things live

| File | Purpose |
|---|---|
| `Services/SolarMath.swift` | Low-level solar position algorithm (ported from `web/js/sunCalc.js`) |
| `Services/SunCalculator.swift` | Sunrise/sunset/golden/blue hour report + light label |
| `Services/PlacementAdvisor.swift` | Camera placement recommendations given sun + lighting style |
| `Services/LocationService.swift` | Phone GPS + compass heading (CoreLocation) |
| `Services/GlassesDisplayManager.swift` | DAT session/display wiring — connects, renders FlexBox screens to the lens |
| `Models/Shot.swift`, `Models/ShotListStore.swift` | Shot list data model + persistence |
| `Views/*.swift` | SwiftUI screens (Sun / Frame / Shots / Setup) |

The sun math and placement logic are deliberately duplicated between
`web/js/*.js` and `ios/SolarFrame/Services/*.swift` rather than shared
via a binary framework, so each platform stays a single, inspectable
source tree. If you find a bug in one, check the other — see
`docs/architecture.md` for the parity notes.
