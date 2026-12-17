# Foundation audit — 2026-12-13

Ubuntu 22.04.5 LTS x86_64, kernel 6.8.0-1073-aws. Two available CPUs.
At first check: 34 GiB available on a 58 GiB volume; 1910 MiB RAM,
995 MiB available, 4095 MiB swap (1058 MiB used); load 0.45 / 0.25 / 0.14.

Git 2.34.1, Python 3.10.12, Pillow 12.3.0, curl 7.81.0. Godot, Java/JDK,
Node, GitHub CLI and unzip were not on PATH. Use Python zipfile and a
checksum-verified project-local Godot. No local Android toolchain required.
