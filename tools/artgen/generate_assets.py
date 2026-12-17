#!/usr/bin/env python3
"""Deterministic art pipeline for Dandeh Akhar.

Usage:
    python3 tools/artgen/generate_assets.py [--out DIR] [--previews DIR] [--skip-audio]

Writes every generated image / audio file plus manifest.json. Output depends
only on the committed scripts and fixed seeds; no timestamps, no runtime RNG.
"""
from __future__ import annotations
import argparse, json, os, shutil, sys, hashlib

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
if ROOT not in sys.path:
    sys.path.insert(0, ROOT)

from PIL import Image
from tools.artgen.cars import PROFILES, PAINTS, render_body, render_overlay, render_grime, render_wheel, W as CAR_W, H as CAR_H, WHEEL_SIZE
from tools.artgen import scenes, uiart, audio
from tools.artgen.contact_sheet import make_car_sheet, make_parts_sheet
from tools.artgen.lib.pixel import save_png

OVERLAYS = ["stripes", "light_hood", "aero", "wing"]


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def generate(out_dir, previews_dir, skip_audio=False, car_ids=None):
    out_dir = os.path.abspath(out_dir)
    previews_dir = os.path.abspath(previews_dir)
    if os.path.isdir(out_dir):
        shutil.rmtree(out_dir)
    os.makedirs(out_dir, exist_ok=True)
    os.makedirs(previews_dir, exist_ok=True)

    def P(*parts):
        p = os.path.join(out_dir, *parts)
        os.makedirs(os.path.dirname(p), exist_ok=True)
        return p

    manifest = {"version": 1, "cars": {}, "parts": {}, "ui_icons": {}, "ui": [], "bg": {}, "audio": {}, "icons": {}, "files": []}
    car_ids = car_ids or list(PROFILES.keys())
    for cid in car_ids:
        prof = PROFILES[cid]
        cdir = os.path.join(out_dir, "cars", cid)
        os.makedirs(cdir, exist_ok=True)
        for paint in PAINTS.keys():
            body = render_body(cid, paint, ())
            save_png(body, os.path.join(cdir, "body_%s.png" % paint))
            for layer in OVERLAYS:
                ov = render_overlay(cid, layer, paint)
                if ov is not None:
                    save_png(ov, os.path.join(cdir, "overlay_%s_%s.png" % (layer, paint)))
        save_png(render_grime(cid), os.path.join(cdir, "grime.png"))
        save_png(render_wheel(sport=False), os.path.join(cdir, "wheel.png"))
        save_png(render_wheel(sport=True), os.path.join(cdir, "wheel_sport.png"))
        manifest["cars"][cid] = {
            "size": [CAR_W, CAR_H], "wheel_positions": prof["wheels"], "wheel_size": [WHEEL_SIZE, WHEEL_SIZE],
            "ground_y": 184, "paints": list(PAINTS.keys()), "overlays": OVERLAYS,
            "body": "cars/%s/body_{paint}.png" % cid,
            "overlay": "cars/%s/overlay_{layer}_{paint}.png" % cid,
            "grime": "cars/%s/grime.png" % cid,
            "wheel": "cars/%s/wheel.png" % cid,
            "wheel_sport": "cars/%s/wheel_sport.png" % cid,
        }

    # part icons
    names = uiart.make_part_icons(P("parts"))
    for n in names:
        manifest["parts"][n] = "parts/part_%s.png" % n
    # UI textures + icons
    ui_dir = P("ui")
    uiart.make_ui_textures(ui_dir)
    uiart.make_fx_textures(ui_dir)
    manifest["ui"] = sorted(f for f in os.listdir(ui_dir) if f.endswith(".png"))
    icdir = P("ui")
    for n in uiart.make_ui_icons(icdir):
        manifest["ui_icons"][n] = "ui/ic_%s.png" % n
    # app icons (generated into icons/ and previews/)
    icons_dir = P("icons")
    cands = uiart.make_app_icons(icons_dir, previews_dir)
    manifest["icons"] = {
        "provisional": "B",
        "candidates": ["icons/candidate_1_512.png", "icons/candidate_2_512.png", "icons/candidate_3_512.png"],
        "icon_192": "icons/icon_192.png", "adaptive_foreground": "icons/adaptive_foreground_432.png",
        "adaptive_background": "icons/adaptive_background_432.png",
    }
    # backgrounds
    bgdir = os.path.join(out_dir, "bg")
    os.makedirs(bgdir, exist_ok=True)
    scenes.make_garage(os.path.join(bgdir, "garage.png"))
    scenes.make_bay(os.path.join(bgdir, "bay.png"))
    scenes.make_track(bgdir, save_png)
    manifest["bg"] = {"garage": "bg/garage.png", "bay": "bg/bay.png", "sky": "bg/bg_sky.png", "far": "bg/bg_far.png",
                      "mid": "bg/bg_mid.png", "near": "bg/bg_near.png", "road": "bg/bg_road.png", "fore": "bg/bg_fore.png", "gantry": "bg/gantry.png"}
    # audio
    if not skip_audio:
        adir = os.path.join(out_dir, "audio")
        os.makedirs(adir, exist_ok=True)
        for n in audio.make_audio(adir):
            manifest["audio"][n] = "audio/%s.wav" % n

    # collect file list (relative, sorted)
    files = []
    for dp, dn, fn in os.walk(out_dir):
        for f in fn:
            if f.endswith(".png") or f.endswith(".wav"):
                files.append(os.path.relpath(os.path.join(dp, f), out_dir).replace("\\", "/"))
    files.sort()
    manifest["files"] = files
    with open(os.path.join(out_dir, "manifest.json"), "w", encoding="utf-8") as f:
        json.dump(manifest, f, ensure_ascii=False, indent=1, sort_keys=True)
        f.write("\n")

    # contact sheets (also deterministic)
    make_car_sheet(out_dir, os.path.join(previews_dir, "contact_sheet.png"))
    make_parts_sheet(out_dir, os.path.join(previews_dir, "contact_parts.png"))
    return manifest


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=os.path.join(ROOT, "assets", "generated"))
    ap.add_argument("--previews", default=os.path.join(ROOT, "assets", "previews"))
    ap.add_argument("--skip-audio", action="store_true")
    args = ap.parse_args()
    m = generate(args.out, args.previews, args.skip_audio)
    print("generated %d files (%d cars, %d part icons)" % (len(m["files"]), len(m["cars"]), len(m["parts"])))


if __name__ == "__main__":
    main()
