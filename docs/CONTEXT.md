# Working context

## Current milestone
**M3 / MVP complete in code; UI 2.0 visual overhaul shipped and CI-verified** (real-device verification still pending). Owner facts and proposals are in `docs/DECISIONS.md`; build details in `docs/BUILD.md`; design as built in `docs/GDD.md`.

## Implemented
- `data/`: `cars.json` (3 cars + 5 paints), `parts.json` (32 parts, 12 categories), `events.json` (3 leagues, 12 events), `opponents.json` (12 AI builds/traits), `balance/core.json`, `localization/fa.json` (518 strings). Authored deterministically by `tools/data/build_data.py`.
- `scripts/core/`: `game_data.gd`, `drag_sim.gd`, `build_calc.gd`, `game_profile.gd`, `save_system.gd`, `sfx.gd`.
- `scripts/ui/`: `ui_kit.gd` (flat studio theme + builders + ToggleSwitch), `backdrop.gd` (scene/garage/plain backdrops), `slider_bar.gd`, `pixel_bar.gd`, `curve_graph.gd`, `car_view.gd`, `throttle_slider.gd`, `tachometer.gd`.
- `scripts/screens/`: `menu`, `garage`, `shop`, `tuning`, `events`, `race`, `result`, `settings`, `about`.
- `scripts/main.gd` + `scenes/main.tscn`: stage scaling, header, navigation, modals, toast, save/profile/audio wiring.
- `tools/artgen/`: `generate_assets.py`, `verify_assets.py`, `contact_sheet.py`, `cars.py`, `scenes.py`, `uiart.py`, `audio.py`, `lib/pixel.py`; 201 generated files + 3 previews; deterministic hash check passes. UI chrome is now drawn by `ui_kit.gd` with StyleBoxFlat (the old 9-patch set stays in the manifest but is no longer loaded).
- `tests/`: `test_runner.gd` (1173 checks), `ui_smoke.gd` (101 checks incl. full test-lane race + event race vs AI → result, glyph coverage), `layout_audit.gd` (75 checks: every screen/state inside 960×540, no overlapping top-level blocks), `capture_shots.gd` (CI Xvfb screenshots).
- `.github/workflows/`: `ci.yml` (test + Android debug APK + screenshots), `art-preview.yml`, `release.yml` (manual, secret-gated signed AAB).
- Docs: README (Persian + English), GDD, DECISIONS, BUILD, LICENSES, ART_GUIDE, ENVIRONMENT, PERF, this file.

## Visual overhaul (UI 2.0)
Owner feedback: the first MVP interface looked unacceptable. The UI, HUD and layouts were rebuilt inside Godot (no engine change; `cpui` was evaluated and rejected for experimental mobile support + losing the working Android pipeline — see `docs/DECISIONS.md`). New split/kit: flat studio theme in `ui_kit.gd`, three-mode `AppBackdrop`, rebuilt header/modal/toast, new `SliderBar`, redrawn `Tachometer`, `ThrottleSlider`, `CurveGraph`, and all nine screens re-laid out on a 960×540 grid. RTL tab order fixed; signed money/time values render with `+`/`−` on the left of digits. `tests/layout_audit.gd` gates overflow/overlap in CI. `docs/.gdignore` keeps committed screenshots out of the Godot import/APK.

## Final CI verification (UI 2.0)
- Workflow **CI**, run [50078963223](https://github.com/khiyarusa/dandeh-akhar/actions/runs/50078963223), commit `d9aae78`, **success** (all jobs: tests incl. layout audit, in-engine screenshots, Android debug APK).
- APK artifact `dandeh-akhar-debug-apk` (id 17129155663): `dandeh-akhar-debug.apk` = 29,556,590 bytes; SHA-256 `2857dec32de04c2ecc7e07791eae794d8585b13f331dfd14a86f30d27db127fa`.
- Screenshots artifact `dandeh-akhar-shots` (id 17127069714); the same 10 PNGs are committed under `docs/screenshots/`.
- Art preview workflow (`art-preview.yml`) is manual; it was not run as a separate job because `verify_assets.py` runs on every CI test job and passes.

## Verified locally
- `python3 tools/artgen/verify_assets.py` → 201 generated + 3 preview files match committed hashes; manifest/icon/dimension checks pass.
- `godot --headless --path . --import` → clean.
- `tests/test_runner.gd` → 1173 passed, 0 failed.
- `tests/ui_smoke.gd` → 101 checks, 0 failed (headless; all screens, all 32 shop details, full test-lane race → result, full event race vs AI → payout/result, stage scaling, missing-key check, Vazirmatn glyph coverage).
- `tests/layout_audit.gd` → 75 checks, 0 failed (all screens/states within the stage, no overlapping top-level blocks).
- No Android build or device test has run locally (by design). CI runs the Android build and the screenshot capture; both are green on run 50078963223.

## Facts to retain
- Godot 4.8 stable; checksums in `docs/BUILD.md`; `scripts/ci/setup_godot.sh` handles editor/templates.
- Save format version 3; corrupt saves preserved as `save.corrupt.json`; backup rotation `save.json` → `save.bak`.
- `GameData.tr_key` records missing keys; UI smoke fails if `GameData.missing_keys` is non-empty. All glyphs used by `fa.json` exist in Vazirmatn (checked with `Font.has_char`).
- Provisional launcher icon = candidate B (gauge); owner may choose another candidate.
- Owner credit only in About footer + README.
- Keep heavy tools serialized on the dev host; Android work is CI-only.

## Known remaining work / risks
- Real-device testing not done: install, Persian shaping on device, multi-touch slider, background/resume, frame timings, memory.
- Atlas packing and draw-call profiling are follow-ups.
- Release workflow is untested end-to-end until keystore secrets exist; it is manual and refused without all six secrets.
