# DeepFocus iOS

Block distracting apps from Control Center: a Control Center toggle per Focus Profile
(iOS 18 Controls) + Screen Time (FamilyControls / ManagedSettings / DeviceActivity).

## Layout

| Path | Target | Purpose |
|---|---|---|
| `DeepFocusKit/` | framework | Models, `FocusProfileRepository` (App Group UserDefaults), `FocusManager`, `ManagedSettingsAppBlocker`, `ScreenTimeAuthorization` |
| `DeepFocus/Views/` | app | SwiftUI: onboarding, profile list/editor (FamilyActivityPicker), Activity Log |
| `DeepFocusShield/` | app extension | Custom shield screen for blocked apps |
| `DeepFocusControls/` | widget extension (iOS 18+) | "DeepFocus Profile" control: profile, mode (block / allow only), duration; `ToggleProfileIntent` |
| `DeepFocusMonitor/` | app extension | DeviceActivity monitor: unblocks when a timed session ("Block for") ends |
| `DeepFocusKitTests/` | unit tests | Repository + FocusManager behaviour |

`DeepFocus.xcodeproj` is generated — edit `project.yml`, then run `xcodegen generate`.

## Build & run

```bash
brew install xcodegen
xcodegen generate
open DeepFocus.xcodeproj
```

Signing is configured in `project.yml` (`DEVELOPMENT_TEAM`, bundle IDs, `APP_GROUP_ID`).

### Personal (free) team

Apple does not allow the Family Controls capability on Personal Teams. Build the
variant without it:

```bash
xcodebuild -scheme DeepFocus -destination 'id=<device-udid>' -derivedDataPath build \
  -allowProvisioningUpdates ENTITLEMENTS_SUFFIX=-PersonalTeam build
xcrun devicectl device install app --device <device-udid> build/Build/Products/Debug-iphoneos/DeepFocus.app
```

On the phone: Settings → General → VPN & Device Management → trust your developer certificate.

This variant installs and shows the Control Center control, but Screen Time access can't be
granted, so nothing is blocked. Blocking requires a paid Apple Developer Program team and the
default `ENTITLEMENTS_SUFFIX=""`.

### Tests

```bash
xcodebuild -scheme DeepFocus -destination 'platform=iOS Simulator,name=iPhone 17' test
```

## Blocking lifecycle

- Control Center → **+** → Add a Control → **DeepFocus Profile** → choose profile, mode, duration.
- Tap on → `ToggleProfileIntent` → `FocusManager.setEnabled(true, …)` applies shields (replacing any other active profile).
- Tap off → restrictions lifted only if that profile is the active one.
- Timed sessions: DeviceActivity wakes `DeepFocusMonitor` at the end time to unblock; the app also checks on foreground.
- Any failure (no Screen Time access, missing/empty profile) clears shields so stale restrictions never leak.
- Every transition is logged to the Activity Log.
