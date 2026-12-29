# LoopTap

![LoopTap — Record once. Replay on repeat.](docs/images/banner.png)

<p align="center">
  <a href="https://github.com/TanimowoObaloluwaDavid/looptap/releases/latest"><img alt="Download APK" src="https://img.shields.io/badge/download-APK-FF6B3D?style=flat-square&amp;labelColor=15171C"></a>
  <a href="LICENSE"><img alt="License: MIT + Attribution" src="https://img.shields.io/badge/license-MIT%20%2B%20Attribution-FF6B3D?style=flat-square&amp;labelColor=15171C"></a>
  <img alt="Platform: Android 7.0+" src="https://img.shields.io/badge/platform-Android%207.0%2B-F5F1E8?style=flat-square&amp;labelColor=15171C">
  <img alt="Built with Flutter" src="https://img.shields.io/badge/built%20with-Flutter-FF6B3D?style=flat-square&amp;labelColor=15171C">
  <img alt="Version 1.1.0" src="https://img.shields.io/badge/version-1.1.0-F5F1E8?style=flat-square&amp;labelColor=15171C">
  <img alt="No INTERNET permission" src="https://img.shields.io/badge/INTERNET%20permission-none-FF6B3D?style=flat-square&amp;labelColor=15171C">
</p>

> **No-AI notice:** AI systems, models, agents, crawlers, and bots are not permitted to view, read, scrape, ingest, train on, learn from, contribute to, modify, copy, or use this project without prior written permission from Tanimowo Obaloluwa David. See [LICENSE](LICENSE).

LoopTap is an Android gesture recorder and auto-repeater built with Flutter. Record a sequence of one-finger taps, holds, and swipes while using another app, then replay that exact motion on a loop with your own speed, delay, and stop rule.

Current release: **1.1.0** (`versionCode 6`), package `com.looptap.looptap`, minimum Android 7.0 (API 24), target Android 16 (API 36).

**Download:** [LoopTap-1.1.0.apk from GitHub Releases](https://github.com/TanimowoObaloluwaDavid/looptap/releases/latest). The APK is attached to the release, not stored in Git.

## Preview

![LoopTap demo: record once, tune the loop, replay on repeat](docs/demo/looptap-demo.gif)

*Record → Tune → Replay. [Open the full 1280×720 MP4 demo](docs/demo/looptap-demo.mp4).*

### Real app screens

|  |  |
| :---: | :---: |
| <a href="docs/images/screenshots/studio.png"><img src="docs/images/screenshots/studio.png" width="300" alt="LoopTap Studio tab with the active take and Record and Play buttons"></a> | <a href="docs/images/screenshots/studio-rules.png"><img src="docs/images/screenshots/studio-rules.png" width="300" alt="LoopTap playback rules with Count, Timed, Endless, speed, and gap options"></a> |
| **Studio** — active take, motion map, Record/Re-record, and Play macro | **Playback rules** — Count, Timed, or Endless; speed and repeat gap |
| <a href="docs/images/screenshots/library.png"><img src="docs/images/screenshots/library.png" width="300" alt="LoopTap Library tab listing saved takes"></a> | <a href="docs/images/screenshots/guide.png"><img src="docs/images/screenshots/guide.png" width="300" alt="LoopTap Guide tab with the built-in walkthrough"></a> |
| **Library** — private saved takes; select, rename, or delete | **Guide** — built-in walkthrough of the READY → START → STOP flow |

The screenshots come from the real Flutter widgets, rendered without an emulator. The demo video is a rendered walkthrough of the same screens.

## How it works

![Three steps: Record, Tune, Replay](docs/images/workflow.png)

Record a real sequence once, choose the loop rules, and replay the exact motion over the same screen whenever you need it.

## Features

- **Record over other apps** — a transparent accessibility overlay captures real touches while passing them through to the app underneath.
- **Exact replay** — saves each touch's coordinates, timing, and path shape (tap, hold, or swipe), then re-dispatches it with Android's `dispatchGesture`.
- **Persistent pop-up controller** — Record and Play park a floating pill as **READY** with separate **START** and **STOP** buttons. Stopping playback returns the pill to READY with the same take loaded, so you can replay without reopening LoopTap; close it with the **✕** button when done. The pill shows the take name, speed, and loop progress.
- **Loop rules** — Count (1–999 loops), Timed (15 s / 30 s / 60 s / 5 min), or Endless.
- **Speed and gap** — 0.5×, 1×, 1.5×, or 2× timing scale; 0 s, 0.25 s, 0.5 s, or 1 s gap between loops.
- **Local library** — recordings are auto-named `Take 1`, `Take 2`, and so on; select, rename, or delete takes.
- **Quiet by design** — no INTERNET permission, no ads, no analytics, and no screen-content reading.
- **Dark custom UI** — bundled Space Grotesk and JetBrains Mono fonts, custom adaptive launcher icon, and dark splash screen.

## Android APK

The signed APK is published as a GitHub Release asset: [LoopTap-1.1.0.apk](https://github.com/TanimowoObaloluwaDavid/looptap/releases/latest). The local build stays at `dist/LoopTap-1.1.0.apk` (also produced at `build/app/outputs/flutter-apk/app-release.apk`). `dist/` is ignored by Git, so the APK is not stored in the repository.

| Field | Value |
| --- | --- |
| Package | `com.looptap.looptap` |
| Version | `1.1.0` (versionCode `6`) |
| Min / target SDK | 24 / 36 |
| APK SHA-256 | `5FD63387CA17AC29C5775E333F510CDC950DC1234D7A70C00818CDD1CA730FD1` |

`apksigner verify dist/LoopTap-1.1.0.apk` passes with the project's local release key. The keystore and its passwords are not in the repository.

## Install

### Copy the APK to the phone

1. Download [LoopTap-1.1.0.apk](https://github.com/TanimowoObaloluwaDavid/looptap/releases/latest) on the phone (or copy `dist/LoopTap-1.1.0.apk` over USB, cloud drive, or messaging to yourself).
2. Open it in the phone's file manager.
3. Allow **Install unknown apps** for that file manager or browser if Android asks.
4. Install, then open LoopTap.

### Install over USB with ADB

```powershell
adb install -r dist\LoopTap-1.1.0.apk
```

### If Play Protect blocks the install

Any self-signed app Android has not seen before can trigger a warning:

1. On the warning, tap **More details → Install anyway**.
2. If there is no install-anyway choice, temporarily open **Play Store → profile → Play Protect → gear** and turn off **Scan apps with Play Protect**. Install, then turn scanning back on.
3. On Samsung, temporarily turn off **Auto Blocker**; on Android 16 with **Advanced Protection** enabled, turn that off temporarily too, then re-enable it.
4. If your file manager is not allowed to install apps, allow **Install unknown apps** for it in App info.

## Enable the gesture engine

LoopTap needs Android's accessibility service to watch for touches on the overlay and inject gestures into other apps.

1. Open LoopTap and tap **Open Android accessibility settings** (or go to **Settings → Accessibility → Installed apps / Downloaded apps → LoopTap gesture engine**).
2. Turn the service on and accept the Android warning.
3. Return to LoopTap. The header should read **ENGINE ON**.

### If the accessibility toggle is greyed out

On Android 13 and newer, sideloaded apps must be given permission to use restricted settings:

1. Open **Settings → Apps → LoopTap**.
2. Tap the **⋮** menu in the top-right corner.
3. Choose **Allow restricted settings** and confirm with PIN/biometric.
4. Go back to **Accessibility → LoopTap gesture engine** and turn it on.

> This permission is usually reset after installing an APK update, so repeat this step when updating LoopTap.

## How to use LoopTap

The app has three tabs: **Studio**, **Library**, and **Guide**.

### 1. Record a macro

1. In **Studio**, tap **Record** (it reads **Re-record** if a take is already on the deck).
2. LoopTap drops to the background and shows a floating pill reading **READY TO RECORD** with a **START** button.
3. Open the target app and navigate to the screen you want to record. Take as much time as you need.
4. Drag the pill by its dotted **⋮⋮** grip if it covers anything you need to tap.
5. Tap **START** on the pill. The pill changes to **RECORDING** and the button becomes **STOP**.
6. Perform your one-finger taps, holds, or swipes. Each live touch is counted on the pill and passed through to the app.
7. Tap **STOP** on the pill, or reopen LoopTap and tap **Stop & save recording**. The take is saved, named `Take N`, and selected on the deck.

If you stop without touching the screen, the empty recording is discarded.

### 2. Tune playback rules

Open the **Playback Rules** card in Studio.

| Rule | Options | Default | What it does |
| --- | --- | --- | --- |
| **Loop mode** | Count | Count | Repeats the macro a fixed number of times |
| | Timed | | Runs for a set time, then stops on its own |
| | Endless | | Loops until you tap **STOP** |
| **Loop count** | 1–999 | 3 | Used by Count mode |
| **Duration** | 15 s, 30 s, 60 s, 5 min | 60 s | Used by Timed mode |
| **Speed** | 0.5×, 1×, 1.5×, 2× | 1× | Scales the timing of the whole macro and its loop length |
| **Gap between loops** | None, 0.25 s, 0.5 s, 1 s | 0.25 s | Pause added after each loop in Count and Endless modes |

In Timed mode the gap control is hidden because playback stops at the time limit. Settings are saved privately and restored next time the app opens.

### 3. Play a macro

1. Make sure the take you want is selected in **Library** (or shown on the Studio deck).
2. Tap **Play macro**. LoopTap drops to the background and shows a floating pill reading **READY TO PLAY** with a **START** button.
3. Open the target app and get the screen to the same state and position as when you recorded. Take as long as you need.
4. Drag the pill by its grip if needed, then tap **START**.
5. The pill changes to **PLAYING** and its button becomes **STOP**. It shows the current loop; Timed mode also shows seconds remaining.
6. Tap **STOP** on the pill at any time, or reopen LoopTap and tap **Stop playback**.

### 4. Manage the library

- **Select** a take by tapping it in **Library**. It becomes the active take on the Studio deck.
- **Rename** or **Delete** a take from the **⋯** menu on its library card.
- Deleting removes the take's JSON file from the phone. It cannot be undone.
- A macro recorded for one screen layout, orientation, or scroll position will not line up if the layout changes.

## Floating pill reference

The pill is the small dark control that stays above other apps during a session.

![Floating pill states: READY TO RECORD, START, RECORDING, STOP; READY TO PLAY, START, PLAYING, STOP](docs/images/pill-flow.png)

| Pill title | Button | Meaning |
| --- | --- | --- |
| **READY TO RECORD** | START | Waiting for you to open the app and begin; no timer is running |
| **RECORDING** | STOP | Capturing live touches; the subtitle shows the captured touch count |
| **READY TO PLAY** | START | Waiting for you to line up the target screen; no timer is running |
| **PLAYING** | STOP | Replaying the macro; the title shows the loop number |

- **⋮⋮ grip** — drag the pill anywhere within the screen.
- **START / STOP button** — starts or ends the session.
- The pill keeps the screen awake while a session is active.
- Cancelling from the in-app button discards an active recording or stops playback and reopens LoopTap.

## Recording tips

- **Leave a beat between taps.** Each live touch is forwarded to the app below with a short handoff so LoopTap can record it and step out of the way. Very fast double-taps can lose the second tap.
- **Stay in one orientation.** Coordinates are stored in raw pixels, so rotating the phone changes the target positions.
- **Record one clean cycle.** For repeated tasks, record a single loop including any reset swipe or back step so the next loop begins where the first one did.
- **Keep the layout identical during playback.** Scroll position, screen size, keyboard visibility, and app layout changes all move targets.
- **Use a slower speed and a gap for the first test.** Try Count = 2, speed 0.5× or 1×, and a 1 s gap before switching to Endless.
- **Keep the screen on and the target app in front.** If you leave the target app, the recorded taps will land on whatever is on screen instead.
- **Remove the pill from tap targets.** It sits at the top-left by default; drag it away before pressing START if it covers a button.

## Privacy, permissions, and storage

- **Accessibility service** — declared with `BIND_ACCESSIBILITY_SERVICE` and configured with `canPerformGestures="true"` and `canRetrieveWindowContent="false"`. LoopTap does not read screen text, window contents, notifications, or keyboard input. It listens only for touches on its own overlay and dispatches gestures.
- **No INTERNET permission** — the app has no network access, ads, analytics, or crash-reporting SDKs.
- **Local recordings** — macros and settings are JSON files in the app's private documents directory:
  - `looptap/macros/<id>.json`
  - `looptap/settings.json`
- **Backups** — LoopTap itself sends nothing anywhere, but Android's system backup may include private app data if you have device backup enabled.
- **No screen reading or conditional logic** — LoopTap replays fixed coordinates and timing only; it cannot inspect what is on screen or decide when to stop based on content.
- **Signing secrets** — `android/key.properties`, `android/app/looptap-release.jks`, `dist/`, and `build/` are gitignored and must never be committed or shared.

## Limitations

- **Android only.** There is no iOS or desktop implementation.
- **One finger only.** Multi-touch gestures are not recorded or replayed; secondary fingers are ignored.
- **Exact coordinates only.** Macros are not resolution-independent. The device, screen size, orientation, and layout should match the recording.
- **No app-specific automation.** LoopTap does not know which app is open, what buttons mean, or when a task is finished.
- **Overlay handoff delay.** Live taps during recording are injected into the app after the capture layer steps aside. This can cause slight latency, and very fast consecutive taps may lose one.
- **Some apps reject overlay input.** Apps or screens that block overlays or automated gestures may not respond during recording or playback.
- **Respect app terms and the law.** Only automate actions you are authorized to perform on your own accounts and devices. Some apps prohibit automated interaction.
- **Service can be stopped by Android.** Force-stopping LoopTap, restarting the phone, or some battery managers can disable the accessibility service. Re-enable it in settings if that happens.
- **No conditional or text-based behavior.** Anything requiring reading the screen, detecting names, or branching cannot be done with a recorded macro.

## Troubleshooting

| Problem | What to do |
| --- | --- |
| Play Protect blocks the APK | See [If Play Protect blocks the install](#if-play-protect-blocks-the-install). |
| Accessibility toggle is greyed out | Use **Settings → Apps → LoopTap → ⋮ → Allow restricted settings**, then enable the service. Repeat after APK updates. |
| Record or Play button is disabled | The gesture engine is off. Enable LoopTap in accessibility settings and return to the app. |
| Pill shows READY but nothing happens | You must tap **START** on the pill after lining up the target app. |
| Pill touch count stays at 0 | Make sure you tapped START, are touching the screen (not the pill), and the service is still enabled. Try a simple single tap first. |
| The live app ignores taps while recording | Drag the pill off the target, leave a beat between taps, and avoid screens that block overlays. |
| Playback hits the wrong place | Confirm the target app is on the exact screen and scroll position used during recording, the phone is in the same orientation, and the app layout has not changed. Re-record if needed. |
| Second quick tap is missing | Slow down and leave a short gap between taps while recording. |
| Playback feels too fast or off | Lower Speed to 0.5×, set a 1 s gap, and test with Count = 2 before using Endless. |
| Cannot stop a session | Tap **STOP** on the floating pill, or reopen LoopTap and use the in-app stop button. |
| Nothing was saved after recording | An empty recording (no touches after START) is discarded. Record again with at least one touch. |
| Takes or settings disappeared | Clearing LoopTap's app data or uninstalling it deletes its private JSON files. Recordings are not stored in the cloud. |

## Project structure

- `android/app/src/main/AndroidManifest.xml` — declares the app and the accessibility service.
- `android/app/src/main/kotlin/com/looptap/looptap/AutoClickerService.kt` — accessibility engine, capture overlay, floating pill, and gesture dispatch.
- `android/app/src/main/kotlin/com/looptap/looptap/MainActivity.kt` — Flutter to native method and event channels.
- `android/app/src/main/kotlin/com/looptap/looptap/NativeBridge.kt` — event sink and main-thread handler.
- `android/app/src/main/res/xml/accessibility_service_config.xml` — accessibility service capabilities.
- `android/app/src/main/res/drawable*/` and `mipmap-*/` — required Android launcher icon and splash resources.
- `assets/fonts/` — Space Grotesk and JetBrains Mono fonts used by the app.
- `lib/main.dart` — app entry point and theme.
- `lib/models/macro.dart` — macro, stroke, point, and playback option models.
- `lib/state/app_controller.dart` — app state, recording ingestion, persistence, and playback flow.
- `lib/services/native_bridge.dart` — typed MethodChannel and EventChannel wrapper.
- `lib/services/macro_repository.dart` — private JSON-file library and settings storage.
- `lib/screens/` — Home, Studio, Library, Guide, and rename dialog.
- `lib/theme/app_theme.dart` — colors, typography, and theme.
- `lib/widgets/` — deck, playback rules, preview, cards, and onboarding.
- `test/widget_test.dart` — model round-trips and preview widget tests.
- `test/app_flow_test.dart` — controller and widget flows using fake native and repository layers.
- `tool/screenshots/capture_screens_test.dart` — renders the real app screens to `docs/images/screenshots/` without an emulator.
- `tool/media/build_media.py` — generates the README illustrations, demo video, GIF, and poster under `docs/`.
- `docs/images/` — banner, workflow and pill illustrations, and real app screenshots.
- `docs/demo/` — `looptap-demo.mp4`, `looptap-demo.gif`, and `poster.png`.
- `LICENSE` — MIT + Attribution license covering LoopTap and the owner's other projects.
- `dist/` — local signed APK output, ignored by Git.
- `pubspec.yaml`, `README.md` — project metadata and documentation.

## Architecture

1. **Flutter UI** (Studio, Library, Guide) talks only to `AppController`.
2. **AppController** holds the library, playback rules, and engine status. It persists data through `MacroRepository`.
3. **NativeBridge** sends commands through a MethodChannel and receives status events through an EventChannel.
4. **MainActivity** forwards those calls to the running **AutoClickerService**.
5. **AutoClickerService** is an Android AccessibilityService. It owns the capture overlay, the floating pill, and all gesture injection through `dispatchGesture`.
6. **MacroRepository** stores each take as a private JSON file and keeps settings in `settings.json`.

### Recording flow

1. Flutter calls `startRecording` with `manualStart: true`.
2. The native service adds an invisible, non-touchable `CaptureView` plus the floating pill and emits `countdown_record` with `secondsLeft = 0`.
3. Tapping **START** makes the capture view visible and touchable. Raw touch events are collected as timed strokes.
4. When a stroke ends, it is saved and the capture view becomes invisible and non-touchable for a couple of animation frames.
5. The service dispatches an equivalent synthetic gesture so the app underneath still responds, then restores the capture view for the next touch. A watchdog restores it if Android drops the gesture callback.
6. Tapping **STOP** finalizes the recording, returns it to Flutter as JSON through the event channel, and brings LoopTap back to the front.

### Playback flow

1. Flutter sends the macro JSON and playback options JSON with `manualStart: true`.
2. The service shows the pill as **READY TO PLAY** and keeps the parsed macro and options in memory.
3. Tapping **START** enters `PLAYING`; strokes are rebuilt as paths and scheduled at their recorded times, scaled by speed, with the chosen gap and stop rule.
4. Count mode ends after the configured loops, Timed mode ends at its deadline, and Endless runs until **STOP** or a manual stop from the app.
5. Any stop path removes the overlays, clears pending callbacks, and emits a `playbackFinished` event.

## Development

### Requirements

- Flutter with Dart SDK `^3.13.5` (see `pubspec.yaml`)
- JDK 17
- Android SDK with compile/target SDK 36 and build-tools 36.1.0
- A physical Android device or emulator (the UI and native bridge have only been compile- and unit-tested in this workspace)

### Commands

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

Copy the built APK to the local distribution folder when making a release:

```powershell
Copy-Item build\app\outputs\flutter-apk\app-release.apk dist\LoopTap-1.1.0.apk -Force
```

### Automated checks

- `flutter analyze` — no issues.
- `flutter test` — 8 tests covering macro JSON round-trips, stroke classification, playback option serialization, preview painting, and full controller/widget flows using fake native and repository layers (onboarding, manual READY → START, ingest-once recovery, rename/delete/select, rule changes, playback start, and stop).
- Release build — `flutter build apk --release` produces a v2-signed APK; `apksigner verify` passes and `aapt2` confirms the package, label, SDK levels, accessibility capability, and absence of Internet permission.

Real-device behavior — Android actually delivering touches through the capture overlay and accepting injected gestures in another app — is OS-level behavior that unit tests cannot exercise.

### Regenerating README media

The screenshots and video can be rebuilt without starting an emulator:

```powershell
flutter test tool/screenshots/capture_screens_test.dart
python tool/media/build_media.py all
```

`build_media.py` needs Python 3 with Pillow and NumPy, plus `ffmpeg` on `PATH`. `static` rebuilds the banner, workflow, and pill illustrations; `video` rebuilds the 1280×720 MP4, the README GIF, and the poster. The screenshot test reads `MaterialIcons` from `$env:FLUTTER_ROOT/bin/cache/artifacts/material_fonts`.

### Release signing

`android/app/build.gradle.kts` reads release credentials from `android/key.properties` (gitignored):

```properties
storePassword=<keystore password>
keyPassword=<key password>
keyAlias=<alias>
storeFile=looptap-release.jks
```

The keystore lives at `android/app/looptap-release.jks` (also gitignored). Both files must stay private. If the keystore is lost, future updates cannot be installed over an existing install; users would have to uninstall first. If `android/key.properties` is missing, configure signing locally before building a release APK.

Example keystore generation:

```powershell
keytool -genkeypair -v -keystore android\app\looptap-release.jks -alias looptap -keyalg RSA -keysize 2048 -validity 10000
```

## Version history

| Version | Changes |
| --- | --- |
| **1.1.0** (`+6`) | Persistent playback controller: the pill stays after STOP or natural completion and returns to READY with the same take loaded. Adds a close (✕) button and shows the take name, speed, and loop progress. Updated Guide copy, fixed long library timestamp labels overflowing, and refreshed the in-app version label. |
| **1.0.4** (`+5`) | Split the floating pill's control into separate **START** and **STOP** buttons, each enabled only when the state can act. |
| **1.0.3** (`+4`) | Replaced fixed record/play countdowns with a manual **READY → START / STOP** floating pill. Updated Guide copy and README. |
| **1.0.2** (`+3`) | Made the capture overlay fully invisible during each forwarded live tap so overlay-sensitive apps accept recorded touches. |
| **1.0.1** (`+2`) | Fixed a bug where the capture view never accepted touches, added the forward watchdog, and switched to a project-local release signing key. |
| **1.0.0** (`+1`) | Initial LoopTap release: recording, library, loop rules, accessibility engine, branded icon and splash. |

## License

LoopTap and all projects by Tanimowo Obaloluwa David are covered by the [MIT + Attribution License](LICENSE). Copyright (c) 2026 Tanimowo Obaloluwa David. All rights not expressly granted in that file are reserved.

- **Credit is mandatory.** If you use, copy, modify, distribute, or build on this project or any other project by Tanimowo Obaloluwa David, you must clearly mention **Tanimowo Obaloluwa David** with a link to [github.com/TanimowoObaloluwaDavid](https://github.com/TanimowoObaloluwaDavid) in your README, credits, product "About" screen, or other visible place. Keeping the LICENSE file alone is not enough.
- **Commercial use needs written permission.** Selling a product or service built from these projects, or using them in paid client work or advertising, requires prior written permission and an agreed fee from the owner.
- **Unauthorized use gets billed and pursued.** If you skip the credit or use a project commercially without permission, the owner may invoice you for the unauthorized use (payable within 30 days, plus legal and collection costs) and pursue breach-of-license, copyright, injunctive, takedown, and other available claims. An invoice does not make the use authorized.
- **No AI access, learning, contribution, or use.** AI systems, models, agents, crawlers, and bots may not view, read, scrape, ingest, train on, learn from, contribute to, modify, copy, generate from, or use these projects without prior written permission. Unauthorized AI access may be invoiced and pursued under the same remedies.

This summary is for readability only; the full [LICENSE](LICENSE) controls. It is not legal advice; consult a lawyer for advice specific to your situation.
