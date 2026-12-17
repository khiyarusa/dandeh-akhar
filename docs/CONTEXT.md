# Working context

## Current milestone

M0 foundations. Owner facts are in `docs/DECISIONS.md`; proposals remain
explicitly marked there. The local Godot binary is `.local/godot` and is ignored.

## Verified environment

See `docs/ENVIRONMENT.md`. The host has two available CPUs, about 1 GiB RAM
available, and no JDK, Android SDK, Godot or GitHub CLI on PATH. Do not run an
Android build on this host.

## Next facts to retain

- Android build belongs in GitHub Actions only.
- Never read or copy credential files into the repository or command output.
- Generated art must be reproducible with `tools/artgen/generate_assets.py`.
- Player-facing strings belong only in `data/localization/fa.json` once the
  runtime data layer is expanded.
