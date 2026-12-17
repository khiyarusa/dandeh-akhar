"""Contact sheets for owner review (cars, fitted parts, icon grid)."""
from __future__ import annotations
import json, os
from PIL import Image, ImageDraw, ImageFont


def _font(size, bold=True):
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    p = os.path.join(root, "assets", "fonts", "Vazirmatn-Bold.ttf" if bold else "Vazirmatn-Medium.ttf")
    try:
        return ImageFont.truetype(p, size)
    except Exception:
        return ImageFont.load_default()


def _load(gen, rel):
    return Image.open(os.path.join(gen, rel)).convert("RGBA")


def composite_car(gen, manifest, car_id, paint="sunset", overlays=(), sport=False, grime=0.0):
    meta = manifest["cars"][car_id]
    size = tuple(meta["size"])
    out = Image.new("RGBA", size, (0, 0, 0, 0))
    wrel = meta["wheel_sport"] if sport else meta["wheel"]
    wheel = _load(gen, wrel)
    ws = meta["wheel_size"]
    for (wx, wy) in meta["wheel_positions"]:
        out.alpha_composite(wheel, (int(wx - ws[0] // 2), int(wy - ws[1] // 2)))
    out.alpha_composite(_load(gen, meta["body"].format(paint=paint)))
    for layer in overlays:
        rel = meta["overlay"].format(layer=layer, paint=paint)
        p = os.path.join(gen, rel)
        if os.path.exists(p):
            out.alpha_composite(_load(gen, rel))
    if grime > 0:
        g = _load(gen, meta["grime"])
        a = g.getchannel("A").point(lambda v: int(v * grime))
        g.putalpha(a)
        out.alpha_composite(g)
    return out


def make_car_sheet(gen, out_path):
    with open(os.path.join(gen, "manifest.json"), encoding="utf-8") as f:
        m = json.load(f)
    cars = list(m["cars"].keys())
    cw, ch = 480, 200
    row_h = 252
    sheet_w = 1480
    sheet_h = 58 + row_h * len(cars)
    sheet = Image.new("RGBA", (sheet_w, sheet_h), (13, 16, 22, 255))
    d = ImageDraw.Draw(sheet, "RGBA")
    f_title = _font(26)
    f_lbl = _font(15)
    f_small = _font(12, bold=False)
    d.text((18, 12), "DANDEH AKHAR  /  PIXEL GARAGE  /  CAR CONTACT SHEET", fill=(242, 234, 216, 255), font=f_title)
    d.text((sheet_w - 300, 20), "1x sprites + 4x detail  /  generated, no AI images", fill=(140, 150, 166, 255), font=f_small)
    variants = [
        ("sunset", ("light_hood", "aero", "wing", "stripes"), True, 0.0, "all visual parts + sport wheels"),
        ("teal", (), True, 0.35, "stock + grime 35%"),
        ("crimson", ("aero", "stripes"), True, 0.0, "aero + stripes"),
        ("ivory", ("wing", "light_hood"), True, 0.55, "wing + carbon hood + grime 55%"),
    ]
    for i, cid in enumerate(cars):
        y = 58 + i * row_h
        d.rectangle([0, y, sheet_w, y + row_h - 6], fill=(18, 22, 30, 255))
        d.line([(0, y), (sheet_w, y)], fill=(42, 50, 64, 255))
        d.text((18, y + 8), cid, fill=(255, 179, 71, 255), font=f_lbl)
        # main composite
        main = composite_car(gen, m, cid, "sunset", variants[0][1], True, 0.0)
        sheet.alpha_composite(main, (18, y + 32))
        # second composite
        c2 = composite_car(gen, m, cid, "teal", (), True, 0.35)
        sheet.alpha_composite(c2, (512, y + 32))
        # third smaller? 4x detail crop around front wheel + lights (100x52 -> 400x208)
        detail_src = composite_car(gen, m, cid, "sunset", variants[0][1], True, 0.0)
        prof_wheels = m["cars"][cid]["wheel_positions"]
        fx, fy = prof_wheels[1]
        x0 = max(0, fx - 58)
        y0 = max(0, fy - 56)
        crop = detail_src.crop((x0, y0, x0 + 100, y0 + 52)).resize((400, 208), Image.NEAREST)
        sheet.alpha_composite(crop, (1012, y + 28))
        d.rectangle([1011, y + 27, 1412, y + 236], outline=(58, 68, 84, 255))
        d.text((1016, y + 6), "4x detail  /  " + variants[0][4], fill=(160, 170, 186, 255), font=f_small)
        d.text((18, y + 232), "480x200 body + 96x96 wheels  /  layered body, overlays, grime", fill=(120, 130, 148, 255), font=f_small)
    sheet.convert("RGB").save(out_path, "PNG", optimize=True)


def make_parts_sheet(gen, out_path):
    with open(os.path.join(gen, "manifest.json"), encoding="utf-8") as f:
        m = json.load(f)
    # fitted combinations per car
    combos = [
        ("sunset", ("aero",), True, 0.0, "stock + aero + sport wheels"),
        ("teal", ("stripes", "wing", "aero"), True, 0.0, "stripes + wing + aero"),
        ("crimson", ("light_hood", "stripes", "wing", "aero"), True, 0.0, "carbon hood + race livery"),
        ("ivory", ("aero", "wing", "light_hood"), True, 0.6, "worn build (grime 60%)"),
    ]
    cars = list(m["cars"].keys())
    sheet_w = 1500
    top = 52
    row_h = 436
    parts_h = 4 * 86 + 40
    sheet_h = top + row_h * len(cars) + parts_h + 20
    sheet = Image.new("RGBA", (sheet_w, sheet_h), (13, 16, 22, 255))
    d = ImageDraw.Draw(sheet, "RGBA")
    f_title = _font(24); f_lbl = _font(14); f_small = _font(11, bold=False); f_id = _font(11, bold=False)
    d.text((16, 10), "DANDEH AKHAR  /  PARTS FITTED ON EACH CHASSIS  /  32 UPGRADE ICONS", fill=(242, 234, 216, 255), font=f_title)
    for i, cid in enumerate(cars):
        y = top + i * row_h
        d.rectangle([0, y, sheet_w, y + row_h - 4], fill=(18, 22, 30, 255))
        d.line([(0, y), (sheet_w, y)], fill=(42, 50, 64, 255))
        d.text((14, y + 6), cid, fill=(255, 179, 71, 255), font=f_lbl)
        for j, (paint, ov, sport, grime, label) in enumerate(combos):
            car = composite_car(gen, m, cid, paint, ov, sport, grime)
            cx = 14 + (j % 2) * 742
            cy = y + 28 + (j // 2) * 204
            sheet.alpha_composite(car, (cx, cy))
            d.text((cx + 488, cy + 86), label, fill=(170, 180, 196, 255), font=f_small)
    # icons grid
    gy = top + row_h * len(cars) + 8
    d.text((16, gy), "PART ICONS (64x64, 1x)", fill=(242, 234, 216, 255), font=f_lbl)
    d.line([(0, gy - 4), (sheet_w, gy - 4)], fill=(42, 50, 64, 255))
    names = list(m["parts"].keys())
    cols = 8
    for i, n in enumerate(names):
        x = 16 + (i % cols) * 184
        y = gy + 30 + (i // cols) * 86
        ic = _load(gen, m["parts"][n])
        sheet.alpha_composite(ic, (x, y))
        d.text((x + 70, y + 20), n, fill=(200, 208, 220, 255), font=f_id)
    sheet.convert("RGB").save(out_path, "PNG", optimize=True)


if __name__ == "__main__":
    import sys
    gen = sys.argv[1] if len(sys.argv) > 1 else os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "assets", "generated"))
    out = sys.argv[2] if len(sys.argv) > 2 else os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "assets", "previews"))
    os.makedirs(out, exist_ok=True)
    make_car_sheet(gen, os.path.join(out, "contact_sheet.png"))
    make_parts_sheet(gen, os.path.join(out, "contact_parts.png"))
    print("sheets written")
