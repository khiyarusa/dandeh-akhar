#!/usr/bin/env bash
# Downloads and verifies the pinned Godot editor and/or export templates.
# Usage: setup_godot.sh editor|templates|all
set -euo pipefail
MODE="${1:-editor}"
VER="${GODOT_VERSION:-4.8-stable}"
EDITOR_DIR="${GODOT_EDITOR_DIR:-$HOME/.local/share/dandeh-tools/godot}"
TEMPLATE_DIR="${GODOT_TEMPLATE_DIR:-$HOME/.local/share/godot/export_templates/${VER/-stable/.stable}}"
export EDITOR_DIR TEMPLATE_DIR VER
BASE="https://github.com/godotengine/godot/releases/download/${VER}"

if [ "$MODE" = "editor" ] || [ "$MODE" = "all" ]; then
  mkdir -p "$EDITOR_DIR"
  if [ ! -x "$EDITOR_DIR/godot" ]; then
    echo "Downloading Godot ${VER} editor..."
    curl -fsSL --retry 3 -o /tmp/godot-editor.zip "${BASE}/Godot_v${VER}_linux.x86_64.zip"
    echo "${GODOT_SHA256}  /tmp/godot-editor.zip" | sha256sum -c -
    rm -rf /tmp/godot-editor-x && mkdir -p /tmp/godot-editor-x
    python3 - <<'PY'
import glob, os, shutil, zipfile
z = zipfile.ZipFile('/tmp/godot-editor.zip'); z.extractall('/tmp/godot-editor-x')
names = glob.glob('/tmp/godot-editor-x/Godot_v*linux.x86_64')
assert names, 'godot binary not found in zip'
dest = os.path.join(os.environ['EDITOR_DIR'], 'godot')
shutil.copy2(names[0], dest)
os.chmod(dest, 0o755)
print('installed', dest)
PY
    rm -rf /tmp/godot-editor-x /tmp/godot-editor.zip
  fi
  chmod +x "$EDITOR_DIR/godot"
  echo "Godot editor: $("$EDITOR_DIR/godot" --version 2>/dev/null | tail -1 || true)"
fi

if [ "$MODE" = "templates" ] || [ "$MODE" = "all" ]; then
  if [ ! -f "$TEMPLATE_DIR/android_debug.apk" ]; then
    echo "Downloading Godot ${VER} export templates..."
    curl -fsSL --retry 3 -o /tmp/godot-templates.tpz "${BASE}/Godot_v${VER}_export_templates.tpz"
    echo "${GODOT_TEMPLATES_SHA256}  /tmp/godot-templates.tpz" | sha256sum -c -
    rm -rf /tmp/godot-templates-x && mkdir -p /tmp/godot-templates-x
    python3 - <<'PY'
import os, shutil, zipfile
z = zipfile.ZipFile('/tmp/godot-templates.tpz'); z.extractall('/tmp/godot-templates-x')
src = '/tmp/godot-templates-x/templates'
assert os.path.isdir(src), 'templates/ folder missing in tpz'
dest = os.environ['TEMPLATE_DIR']
os.makedirs(dest, exist_ok=True)
for name in os.listdir(src):
    s = os.path.join(src, name); d = os.path.join(dest, name)
    if os.path.isdir(s):
        shutil.copytree(s, d, dirs_exist_ok=True)
    else:
        shutil.copy2(s, d)
with open(os.path.join(dest, 'version.txt'), 'w') as f:
    f.write(os.environ['VER'].replace('-', '.') + '\n')
print('installed templates into', dest)
PY
    rm -rf /tmp/godot-templates-x /tmp/godot-templates.tpz
  fi
  ls "$TEMPLATE_DIR"/version.txt "$TEMPLATE_DIR"/android_debug.apk >/dev/null
fi
