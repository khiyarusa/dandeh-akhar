# Build and release

## Pinned toolchain

- Godot `4.8.stable.official.6b1d9928d`, official Linux x86_64 binary.
- Godot download SHA-256:
  `df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893`.
- Export templates: `Godot_v4.8-stable_export_templates.tpz`, SHA-256
  `b8469c093e25fab3b78c8e3e12474cd962550116ba363eac7bb83adc9c730c78`.
- CI uses Temurin OpenJDK 17 and Android SDK platform 36, build-tools 36.1.0;
  these versions follow the official Godot 4.8 Android guide.

## Local headless checks

The project-local `.local/godot` is disposable and ignored. On a machine with
Godot 4.8 installed:

```sh
godot --headless --path . --import
godot --headless --path . --script res://tests/test_runner.gd
godot --headless --path . --quit-after 3
```

Android export is deliberately CI-only for this project. The Android preset is
in `export_presets.cfg`; it uses Compatibility, arm64-v8a, min SDK 24,
landscape orientation, app label `دنده آخر`, and package id
`com.amin.dandehakhar`.

## CI artifact

The `CI` workflow downloads the pinned Godot editor and matching templates,
verifies both checksums, imports the project, runs the headless suite, then
exports `build/android/dandeh-akhar-debug.apk`. It uploads that APK as
`dandeh-akhar-debug-apk`. No signing secret is needed for the debug artifact.

## Release gate

`release.yml` is manual and refuses to run until the repository owner adds the
release keystore and the six `GODOT_ANDROID_KEYSTORE_RELEASE_*` secrets. The
keystore is never committed and release workflows are not available to forked
pull requests.
