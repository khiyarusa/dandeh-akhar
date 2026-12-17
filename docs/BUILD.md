# Build, test and release

## Pinned toolchain
- Godot **4.8.stable.official.6b1d9928d**, official Linux x86_64 binary.
  SHA-256 `df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893`.
- Export templates `Godot_v4.8-stable_export_templates.tpz`.
  SHA-256 `b8469c093e25fab3b78c8e3e12474cd962550116ba363eac7bb83adc9c730c78`.
- CI: Temurin JDK 17, runner Android SDK located via `$ANDROID_HOME`/`/usr/local/lib/android/sdk`, `sdkmanager` from the preinstalled cmdline-tools installs `platforms;android-36`, `build-tools;36.1.0`, `platform-tools`. (The `android-actions/setup-android` action is not used: it tries to install the retired `tools` package.)
  Debug APK uses Godot's prebuilt export template (no Gradle/NDK compile). Release AAB (manual only) additionally uses `ndk;28.1.13356709` and `cmake;3.10.2.4988404`.
- Scripts: `scripts/ci/setup_godot.sh editor|templates|all` download and verify the editor/templates.

## Local headless checks
The host has no Android toolchain and never builds APKs. `.local/` holds a disposable, ignored Godot binary for local checks only.

```sh
python3 tools/artgen/verify_assets.py
godot --headless --path . --import
godot --headless --path . --script res://tests/test_runner.gd
godot --headless --path . --script res://tests/ui_smoke.gd
godot --headless --path . --script res://tests/layout_audit.gd
```

`test_runner.gd` covers: data integrity, deterministic simulation (30/60/120 fps), tuning/wear/parts physics, launch and shift penalties, save roundtrip/migration/truncation/corruption/backup recovery/unwritable destination, economy and event rules, full race integration, static checks (forbidden strings, script loads, literal localization keys) and localization/placeholder checks.
`ui_smoke.gd` instantiates every screen, walks all 32 shop part details, all garage systems, tuning sliders, events, modal/toast, drives a complete test-lane race through finish + result screen, checks the save, checks stage scaling at 16:9/20:9/4:3 and asserts no missing localization keys.
`layout_audit.gd` builds every screen and state (menu, 4 garage systems, all 12 shop categories and 32 part details, 3 leagues × events, tuning, settings, about, race countdown + mid-race, result test/win/lose) in a 960×540 stage and fails if any visible control (cars excluded) leaves the stage or if two top-level blocks overlap. It runs in the CI `test` job.
`verify_assets.py` regenerates all art/audio in a temp dir and compares SHA-256 hashes with committed files (currently 201 generated files + 3 preview files), validates manifest references, referenced-part icons, image dimensions and wheel bounds.

## GitHub Actions
1. **CI** (push/PR/manual):
   - `test` job: asset determinism, pinned Godot install, import, logic tests, UI smoke.
   - `android` job (needs test): JDK 17, Android SDK platform 36 / build-tools 36.1.0, debug keystore, pinned editor + templates, import, `--export-debug "Android Debug" build/android/dandeh-akhar-debug.apk`, verifies APK zip entries + `apksigner verify`, uploads `dandeh-akhar-debug-apk` (APK + sha256).
   - `screenshots` job (needs test): Xvfb + Mesa llvmpipe + Godot Compatibility/OpenGL, runs `tests/capture_shots.gd` at 1920×1080, uploads `dandeh-akhar-shots`.
2. **Art preview** (manual): regenerates art into `art-preview/`, re-runs determinism check, uploads `dandeh-akhar-art-preview`.
3. **Release (signed AAB, manual only)**: protected `release` environment. Refuses to run unless all six secrets exist:
   `GODOT_ANDROID_KEYSTORE_RELEASE_BASE64`, `_USER`, `_PASSWORD`, `_ALIAS`, `_KEY_PASSWORD`, `_VERSION_CODE`.
   The workflow decodes the keystore into the ephemeral runner, patches preset 1 (`Android Release AAB`) in the CI workspace only, exports with `--export-release`, uploads the AAB artifact. It never creates a GitHub Release or publishes anywhere and is not exposed to pull requests from forks.

## Verified CI run (final, UI 2.0 + Art 2.0)
- Run [50143107871](https://github.com/khiyarusa/dandeh-akhar/actions/runs/50143107871) on commit `c11f4f7`: all three jobs green (test incl. asset determinism + layout audit, screenshots, Android debug APK).
- `dandeh-akhar-debug-apk` artifact 17159010620 — APK 30,942,236 bytes, SHA-256 `b4c8758994580ef86b71801ea814c40b2ccfe043d5797dcf003041aab6c7e694`; zip check includes AndroidManifest.xml, classes.dex, lib/arm64-v8a/libgodot_android.so; `apksigner verify` passes.
- `dandeh-akhar-shots` artifact 17158731005 — 10 PNGs at 1920×1080, committed in `docs/screenshots/`.
- `docs/` carries a `.gdignore` so committed screenshots are not imported into the Godot project or APK.
- Art preview workflow stays manual; the determinism/validation script already runs in CI test.

## Android specifics
- App label `دنده آخر`; package `com.amin.dandehakhar`; version 0.1.0 (versionCode 1).
- Landscape locked; minSdk 24; targetSdk 36; ARM64 only (`arm64-v8a`), IL2CPP; Compatibility renderer.
- Icon: 192×192 legacy + 432×432 adaptive foreground/background. Three candidates committed; provisional icon is candidate B (gauge) inside the 66dp safe circle.
- Persian font: Vazirmatn Regular/Medium/SemiBold/Bold bundled with SIL OFL 1.1 text.
