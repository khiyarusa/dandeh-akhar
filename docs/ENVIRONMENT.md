# Environment audit

Audited 2026-12-17 on the development server (Ubuntu 22.04.5, kernel 6.8.0-1073-aws, x86_64):
- 2 CPUs, 1910 MiB RAM (~950 MiB available at audit), 31 GiB free on a 58 GiB volume, uptime 8 days.
- Available: git 2.34.1, Python 3.10.12, Pillow 12.3.0, numpy, curl. No system Godot, JDK, Node, unzip or `gh` on PATH.
- A project-local Godot 4.8 stable binary lives in `.local/` (ignored); Python `zipfile` replaces `unzip`.
- GitHub authentication is read from an out-of-repo credential file; no token is stored in the repo, logs or command output.
- No Android SDK/JDK; APK/AAB builds happen only in GitHub Actions (`ubuntu-latest`). Heavy tools were run one at a time (asset generation ~2.9 MB output; Godot headless tests ~25 MB peak RSS behaviour observed via `ulimit -v` guard).
