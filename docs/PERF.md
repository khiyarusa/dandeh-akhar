# Performance

## Design measures (in place)
- Renderer: Compatibility (OpenGL ES 3 / GL), 2D only, nearest texture filtering, 960×540 reference canvas scaled by Godot's `canvas_items` + `expand` stretch (integer pixel scale at 1080p/1440p; content stage stays 960×540 centred with full-bleed background).
- Texture sizes are small: cars 480×200, wheels 96×96, icons 64×64, backgrounds 960×540; total generated assets ~2.9 MB, audio ~1.5 MB, debug APK size reported by CI.
- Simulation runs fixed 60 Hz steps with a cheap loop; HUD/car updates once per frame; no physics engine, no 3D, no lights/shadows, no particles nodes beyond custom-drawn tree/tach.
- Per-frame redraws are limited to the race background/tree/tach/car controls; menu/garage use static Controls with tiny bob/glow animation.
- Save writes only on meaningful actions (purchase/install/repair/settings/race end), not every frame.
- Audio is mono 22 kHz WAV, one looping engine + one squeal + one music stream at a time.
- Textures are loaded lazily via a cache in `UiKit.tex`; the manifest avoids filesystem scans at runtime.

## Not yet measured / remaining risks
- **No real-device measurements yet**: cold start, peak memory, frame timing (median/p95), thermal throttling, background/resume, multi-touch and Persian shaping on hardware are explicitly **unverified**. Headless test speed and software-GL CI screenshots are not GPU benchmarks.
- runtime draw calls: each CarView draws up to 4–6 layers + 2 wheels; race has two CarViews; UI has many small Controls; atlas packing of icons/UI textures is a follow-up optimisation.
- `RenderingServer` under CI uses Mesa llvmpipe; screenshots verify layout/visuals, not performance.
