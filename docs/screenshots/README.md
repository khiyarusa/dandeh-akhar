# In-engine screenshots

These PNGs are captured from the real Godot game running under Xvfb with the Compatibility renderer (Mesa llvmpipe), at 1920×1080, by `tests/capture_shots.gd` in the `screenshots` CI job. They are not mockups. The set was refreshed after the UI 2.0 + Art 2.0 visual overhaul (run 50143107871, artifact 17158731005).

- `01_menu.png` — menu hero car (teal coupe with aero, wing, stripes, sport wheels) on the workshop stage with floor reflection, spotlight and exhaust wisps.
- `02_garage.png` — garage showroom bay with wear pins, system selector, paint swatches, before/after stats and repair actions.
- `03_shop.png` — turbo category and the big-turbo detail panel with prerequisites/price.
- `04_tuning.png` — live dyno graph with RPM axis, custom sliders (final drive, tire pressure, boost) and performance estimates.
- `05_events.png` — rookie league with 2/4 wins, locked legend league, opponent traits and entry.
- `06_settings.png` — auto-shift, launch assist, left-hand, sound, music, reduce-motion and reset.
- `07_about.png` — about/controls/tuning tips and the discreet creator credit (`ساختهٔ امین — @mozrd`).
- `08_race_countdown.png` — drag tree, launch window on the tach, staged cars on the dusk track with headlight/taillight bloom and the checkered start line.
- `09_race.png` — launch action 0.45 s after GO: launch smoke at the rear tyre, body squat, green tree, launch flash, HUD (event card, tach with shift LEDs, speed/gear), throttle pedal and + / − shift buttons.
- `10_result.png` — win result: ET vs opponent, launch quality, “why” explanation, payout, new best and retry.

Regenerate in CI via the **CI** workflow (`dandeh-akhar-shots` artifact), or locally with a display:

```sh
xvfb-run -a -s "-screen 0 1920x1080x24" env LIBGL_ALWAYS_SOFTWARE=1 godot --path . \
  --rendering-driver opengl3 --audio-driver Dummy --resolution 1920x1080 --script res://tests/capture_shots.gd
```
