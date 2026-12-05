# MINGWIT · Android UI

Open this folder in VS Code for Flutter development. The `pubspec.yaml` file identifies the Flutter project.

- [main.dart](lib/main.dart) contains the welcome, sign-in and registration screens.
- [home.dart](lib/home.dart) contains the main navigation.
- [report_form.dart](lib/report_form.dart) collects a fisher’s observation.
- [store.dart](lib/store.dart) submits reports to the Java API in connected mode and supports practice on one device.
- [intro.dart](lib/intro.dart) paints the four-second launch animation using the reference-derived vector outlines in [wordmark_paths.dart](lib/wordmark_paths.dart). No video decoding, image loading, or network work runs inside the animation painter.

## Branding and cold launch

The original assets are retained in [design](design). [generate-icons.ps1](design/generate-icons.ps1) crops the mascot's full silhouette, preserves its aspect ratio and charcoal background, and generates the five Android icon densities plus adaptive foregrounds with safe padding. The 1024px master is [launcher-1024.png](design/launcher-1024.png). The supplied portrait is a small raster image; resizing preserves its artwork but cannot add source detail.

The wordmark is separate from the launcher mascot. The intro fades in during 0–1s, joins the lettering during 1–2s, sways the i-dot during 2–2.5s, completes the charcoal-to-peach transition at 3.5s, and holds until 4s. Vector outlines omit the unwanted line under the j and the vertical seam from the video. Flutter's vsynced animation controller drives the painter; verify frame timing on target hardware in profile mode before release.

Startup validates the secure-storage bearer token with `GET /api/auth/session` while the intro runs. Deploy the updated Spring Boot backend alongside the app. Missing, expired, or revoked tokens lead to the existing login screen; validated tokens lead directly to the existing main screen. A connectivity failure holds the finished logo with a retry action and preserves credentials without granting access. Login and logout reset the navigation stack; background resume does not replay the intro. Local practice mode remains available and does not persist an authenticated session.

Android's native launch background uses the same charcoal in light and dark modes, including Android 12+. The project currently contains only an Android platform target; no iOS runner or signing configuration is present.

## Validation

Run `flutter analyze` and `flutter test` for static checks, session validation, and launch navigation. Run `mvn test` in the backend for token expiry/revocation and endpoint tests. Build Android with `flutter build apk --debug`. The Gradle wrapper uses 9.3.1 because the existing Android Gradle plugin 8.11.1 is incompatible with Gradle 9.6+. Android SDK Build Tools 36.0.0 is explicitly selected to match the installed SDK instead of requesting the absent 35.0.0 default.

The existing Android plugins also require SDK Platforms 34 and 35 and Build Tools 35.0.0, in addition to Flutter's Platform 36. Install these through Android Studio's SDK Manager if absent. The Flutter analysis, 12 mobile tests, and 7 backend tests cover the launch and session changes.

On a device, check a cold launch signed out, a cold launch signed in, an expired token, offline retry, logout from a detail screen, Back, and background/resume. Verify icon masking on circular and rounded-square launchers, the native-to-Flutter handoff, and animation frame timing. The emulator cannot establish 60 FPS performance on physical devices.

With the Flutter Android toolchain installed, start an Android emulator or connect a phone with USB debugging. Run these commands from the folder containing `pubspec.yaml`.

```powershell
flutter pub get
flutter run
```

Choose **Subukan bilang mangingisda** for the local demo. To connect a standard emulator to Spring Boot running on your computer, use the server icon on the welcome screen and enter `http://10.0.2.2:8080` in the debug build. Register a community account and submit a practice report. The release APK uses HTTPS for connected mode.
