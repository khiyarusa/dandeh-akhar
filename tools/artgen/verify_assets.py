#!/usr/bin/env python3
"""Asset pipeline gate: regenerate everything in a temp dir and compare hashes
with the committed assets. Also validates manifest references and dimensions."""
from __future__ import annotations
import hashlib, json, os, shutil, subprocess, sys, tempfile
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
GEN = os.path.join(ROOT, "assets", "generated")
PREV = os.path.join(ROOT, "assets", "previews")


def tree_hashes(root):
    out = {}
    for dp, dn, fn in os.walk(root):
        dn[:] = sorted(d for d in dn if d != "__pycache__")
        for f in sorted(fn):
            if f.endswith((".png", ".wav", ".json")):
                p = os.path.join(dp, f)
                h = hashlib.sha256(open(p, "rb").read()).hexdigest()
                out[os.path.relpath(p, root).replace("\\", "/")] = h
    return out


def validate():
    errors = []
    mpath = os.path.join(GEN, "manifest.json")
    if not os.path.exists(mpath):
        return ["manifest.json missing"]
    m = json.load(open(mpath, encoding="utf-8"))
    refs = []
    for cid, meta in m["cars"].items():
        for key in ["body", "overlay", "grime", "wheel", "wheel_sport"]:
            refs.append(meta[key])
        if meta["size"] != [480, 200]:
            errors.append("car %s size unexpected" % cid)
    refs += list(m["parts"].values()) + list(m["ui_icons"].values()) + [v for k, v in m["icons"].items() if k != "provisional" and isinstance(v, str)] + list(m["icons"].get("candidates", [])) + list(m["bg"].values())
    refs += ["ui/" + f for f in m["ui"]]
    refs += list(m["audio"].values())
    files = set(m["files"])
    for rel in sorted(set(refs)):
        if "{" in rel:
            # template pattern: verify at least the sunset variant exists
            rel = rel.format(paint="sunset", layer="stripes")
        if not os.path.exists(os.path.join(GEN, rel)):
            errors.append("missing referenced asset: " + rel)
        elif rel not in files:
            errors.append("referenced asset not listed in manifest.files: " + rel)
    for rel in m["files"]:
        p = os.path.join(GEN, rel)
        if not os.path.exists(p):
            errors.append("manifest file missing on disk: " + rel)
            continue
        if rel.endswith(".png"):
            im = Image.open(p)
            w, h = im.size
            if w > 2048 or h > 2048 or w == 0 or h == 0:
                errors.append("image dimension out of bounds: %s (%dx%d)" % (rel, w, h))
        if os.path.getsize(p) == 0:
            errors.append("zero-byte asset: " + rel)
    # every part icon referenced by the game data must exist
    parts_doc = json.load(open(os.path.join(ROOT, "data", "parts.json"), encoding="utf-8"))
    for p in parts_doc["parts"]:
        if p["icon"] not in m["parts"]:
            errors.append("data part %s references missing icon %s" % (p["id"], p["icon"]))
    # atlas/sprite bounds: wheel positions inside body
    for cid, meta in m["cars"].items():
        for (x, y) in meta["wheel_positions"]:
            if not (0 <= x <= meta["size"][0] and 0 <= y <= meta["size"][1]):
                errors.append("wheel position out of bounds for " + cid)
    return errors


def main():
    errs = validate()
    if errs:
        print("ASSET VALIDATION FAILED:")
        for e in errs:
            print("  -", e)
        return 1
    tmp = tempfile.mkdtemp(prefix="dandeh_assets_")
    try:
        out = os.path.join(tmp, "generated")
        prev = os.path.join(tmp, "previews")
        r = subprocess.run([sys.executable, os.path.join(HERE, "generate_assets.py"), "--out", out, "--previews", prev],
                           cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        if r.returncode != 0:
            print(r.stdout[-4000:])
            return 1
        for name, committed, fresh in [("generated", GEN, out), ("previews", PREV, prev)]:
            a = tree_hashes(committed)
            b = tree_hashes(fresh)
            only_a = sorted(set(a) - set(b))
            only_b = sorted(set(b) - set(a))
            diff = sorted(k for k in set(a) & set(b) if a[k] != b[k])
            if only_a or only_b or diff:
                print("DETERMINISM FAILED in %s:" % name)
                for k in only_a[:10]:
                    print("  missing from fresh output:", k)
                for k in only_b[:10]:
                    print("  unexpected new file:", k)
                for k in diff[:20]:
                    print("  changed:", k)
                return 2
        print("assets deterministic: generated %d files, previews %d files (committed hashes match)" % (len(tree_hashes(GEN)), len(tree_hashes(PREV))))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print("asset validation ok")
    return 0


if __name__ == "__main__":
    sys.exit(main())
