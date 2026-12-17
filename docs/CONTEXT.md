# Working context

## Current milestone
**M3 / MVP complete in code** (post-MVP hardening + CI verification in progress). Owner facts and proposals are in `docs/DECISIONS.md`; build details in `docs/BUILD.md`; design as built in `docs/GDD.md`.

## Implemented
- `data/`: `cars.json` (3 cars + 5 paints), `parts.json` (32 parts, 12 categories), `events.json` (3 leagues, 12 events), `opponents.json` (12 AI builds/traits), `balance/core.json`, `localization/fa.json` (510 strings). Authored deterministically by `tools/data/build_data.py`.
- `scripts/core/`: `game_data.gd`, `drag_sim.gd`, `build_calc.gd`, `game_profile.gd`, `save_system.gd`, `sfx.gd`.
- `scripts/ui/`: `ui_kit.gd`, `pixel_bar.gd`, `curve_graph.gd`, `car_view.gd`, `throttle_slider.gd`, `tachometer.gd`.
- `scripts/screens/`: `menu`, `garage`, `shop`, `tuning`, `events`, `race`, `result`, `settings`, `about`.
- `scripts/main.gd` + `scenes/main.tscn`: stage scaling, header, navigation, modals, toast, save/profile/audio wiring.
- `tools/artgen/`: `generate_assets.py`, `verify_assets.py`, `contact_sheet.py`, `cars.py`, `scenes.py`, `uiart.py`, `audio.py`, `lib/pixel.py`; 201 generated files + 3 previews; deterministic hash check passes.
- `tests/`: `test_runner.gd` (1164 checks), `ui_smoke.gd` (101 checks incl. full test-lane race + event race vs AI → result, glyph coverage), `capture_shots.gd` (CI Xvfb screenshots).
- `.github/workflows/`: `ci.yml` (test + Android debug APK + screenshots), `art-preview.yml`, `release.yml` (manual, secret-gated signed AAB).
- Docs: README (Persian + English), GDD, DECISIONS, BUILD, LICENSES, ART_GUIDE, ENVIRONMENT, PERF, this file.

## Final CI verification
- Workflow **CI**, run [50063273131](https://github.com/khiyarusa/dandeh-akhar/actions/runs/50063273131), commit `34f1025`, **success** (all jobs: test, Android debug APK, in-engine screenshots).
- APK artifact `dandeh-akhar-debug-apk` (id 17120588643): `dandeh-akhar-debug.apk` = 29,519,253 bytes; SHA-256 `27aed21e2dd3e33b10768c2010a60a13821da9ae315a68d76022375644b290ef`.
- Screenshots artifact `dandeh-akhar-shots` (id 17122010980); the same 10 PNGs are committed under `docs/screenshots/`.
- Art preview workflow (`art-preview.yml`) is manual; it was not run as a separate job because `verify_assets.py` runs on every CI test job and passes.

## Verified locally
- `python3 tools/artgen/verify_assets.py` → 201 generated + 3 preview files match committed hashes; manifest/icon/dimension checks pass.
- `godot --headless --path . --import` → clean.
- `tests/test_runner.gd` → 1164 passed, 0 failed.
- `tests/ui_smoke.gd` → 101 checks, 0 failed (headless; all screens, all 32 shop details, full test-lane race → result, full event race vs AI → payout/result, stage scaling, missing-key check, Vazirmatn glyph coverage).
- No Android build or device test has run locally (by design). CI runs the Android build and the screenshot capture; both are green on run 50063273131.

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
