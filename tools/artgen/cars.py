"""Procedural pixel-art cars: body, overlays, wheels, grime.

All cars are authored in a 480x200 canvas, facing right. Wheels are separate
96x96 sprites drawn behind the body so the game can spin them.
"""
from __future__ import annotations
import math, random, zlib
from PIL import Image, ImageDraw
from .lib.pixel import rgb, rgba, mix, mul, clamp, lerp, bayer, top_profile, poly_mask, alpha_mask, paste_masked, catmull

W, H = 480, 200
WHEEL_R = 40
WHEEL_HOLE_R = 45
WHEEL_SIZE = 96
GROUND_Y = 184
BOTTOM_Y = 167

PAINTS = {
    "sunset": "#e8642c",
    "teal": "#1fa6a0",
    "crimson": "#b3202e",
    "ivory": "#d9d2bf",
    "midnight": "#26325c",
}

PROFILES = {
    "coupe_01": {
        "top": [(26, 150), (30, 126), (46, 108), (82, 93), (128, 86), (164, 83), (190, 66),
                (214, 50), (242, 39), (290, 35), (316, 42), (336, 62), (353, 80), (379, 86),
                (418, 93), (446, 104), (460, 120), (466, 138), (463, 160)],
        "wheels": [(118, 142), (372, 142)],
        "belt_y": 87, "door_x": 250, "handle": (257, 99), "fuel": (70, 99),
        "windows": [
            [(176, 85), (188, 71), (206, 57), (228, 47), (258, 43), (258, 80), (252, 85)],
            [(266, 85), (266, 43), (288, 40), (308, 46), (327, 64), (340, 81), (342, 85)],
        ],
        "headlight": (441, 103, 17, 9), "taillight": (28, 101, 12, 10),
        "exhaust": (34, 168), "vent_x": 300, "hood": (379, 448, 15),
        "wing": {"x0": 30, "x1": 148, "y": 60, "deck": 81},
        "stripe": (44, 444),
        "ramp_shift": 0.0,
    },
    "hatch_01": {
        "top": [(30, 156), (26, 132), (32, 106), (42, 80), (58, 56), (82, 39), (108, 30),
                (170, 27), (228, 30), (254, 48), (277, 72), (297, 86), (338, 92), (380, 102),
                (408, 116), (420, 136), (425, 158)],
        "wheels": [(112, 142), (326, 142)],
        "belt_y": 86, "door_x": 214, "handle": (220, 99), "fuel": (58, 102),
        "windows": [
            [(62, 102), (68, 80), (82, 58), (100, 44), (120, 36), (178, 34), (186, 36), (186, 82), (140, 86), (100, 94)],
            [(196, 84), (196, 34), (226, 32), (246, 44), (266, 64), (286, 84)],
        ],
        "headlight": (381, 104, 16, 10), "taillight": (28, 94, 10, 24),
        "exhaust": (36, 168), "vent_x": 270, "hood": (297, 400, 14),
        "wing": {"x0": 74, "x1": 128, "y": 14, "deck": 29, "roof": True},
        "stripe": (40, 404),
        "ramp_shift": 0.03,
    },
    "muscle_01": {
        "top": [(20, 152), (22, 128), (38, 108), (78, 90), (122, 84), (156, 82), (186, 66),
                (214, 48), (244, 38), (286, 35), (306, 36), (326, 50), (344, 76), (362, 88),
                (404, 92), (440, 100), (460, 114), (468, 134), (466, 160)],
        "wheels": [(120, 142), (384, 142)],
        "belt_y": 84, "door_x": 296, "handle": (302, 97), "fuel": (62, 92),
        "windows": [
            [(170, 82), (182, 66), (200, 52), (222, 42), (250, 39), (250, 82)],
            [(260, 82), (260, 40), (284, 38), (302, 42), (318, 56), (333, 73), (341, 82)],
        ],
        "headlight": (438, 101, 18, 9), "taillight": (21, 98, 26, 11),
        "exhaust": (26, 168), "vent_x": 312, "hood": (362, 450, 17),
        "wing": {"x0": 32, "x1": 156, "y": 58, "deck": 82},
        "stripe": (36, 446),
        "ramp_shift": 0.02,
    },
}

TRIM_DARK = "#0c0e13"
TRIM_MID = "#1b1f27"
TRIM_LIGHT = "#343c49"
CHROME = "#aab4bd"
CHROME_HI = "#eef5f8"
GLASS_FRAME = "#0d1117"
LIGHT_CREAM = "#fff4cf"
AMBER = "#ff9a2e"
RED = "#d92f2a"
RED_HI = "#ff7466"


def _ramp(hex_color, shift=0.0):
    base = rgb(hex_color)
    lum = (base[0] * 0.3 + base[1] * 0.59 + base[2] * 0.11) / 255.0
    k = clamp(lum + shift, 0.0, 1.0)
    hi = mix(base, "#fff3da", 0.58 if k < 0.72 else 0.35)
    light = mix(base, "#ffe8c6", 0.30)
    base_hi = mix(base, "#ffffff", 0.10)
    dark = mix(base, "#1b1826", 0.36)
    deep = mix(base, "#0b0b14", 0.62)
    darker = mix(base, "#05060a", 0.80)
    return [hi, light, base_hi, base, dark, deep, darker]


def _profile_masks(prof):
    sm, lut = top_profile(prof["top"], 8)
    front_x = sm[-1][0]
    rear_x = sm[0][0]
    outline = sm + [(front_x, BOTTOM_Y), (rear_x, BOTTOM_Y)]
    size = (W, H)
    body_mask = poly_mask(size, [outline])
    win_mask = poly_mask(size, prof["windows"])
    return sm, lut, outline, body_mask, win_mask


def _fill_glass(img, size, poly, y_top, y_bot):
    mask = poly_mask(size, [poly])
    glass = Image.new("RGBA", size, (0, 0, 0, 0))
    px = glass.load()
    ramp = [rgb("#47727f"), rgb("#345662"), rgb("#223a45"), rgb("#15262e"), rgb("#0b1219")]
    h = max(1.0, y_bot - y_top)
    for y in range(max(0, int(y_top)), min(size[1], int(y_bot) + 1)):
        t = (y - y_top) / h
        f = clamp(t, 0.0, 1.0) * (len(ramp) - 1)
        i0 = int(f)
        i1 = min(len(ramp) - 1, i0 + 1)
        frac = f - i0
        for x in range(0, size[0]):
            c = ramp[i1] if bayer(x, y) < frac else ramp[i0]
            px[x, y] = c + (255,)
    alpha_mask(glass, mask)
    img.alpha_composite(glass)
    # reflected light streaks clipped to the window
    refl = Image.new("RGBA", size, (0, 0, 0, 0))
    rd = ImageDraw.Draw(refl, "RGBA")
    x0 = min(p[0] for p in poly)
    x1 = max(p[0] for p in poly)
    w = max(1.0, x1 - x0)
    for frac, wd, a in [(0.24, 0.10, 70), (0.36, 0.035, 110), (0.70, 0.06, 46)]:
        sx = x0 + frac * w
        ww = wd * w
        rd.polygon([(sx, y_top), (sx + ww, y_top), (sx + ww - 20, y_bot), (sx - 20, y_bot)], fill=(196, 238, 244, a))
    alpha_mask(refl, mask)
    img.alpha_composite(refl)
    # faint horizontal reflection band near the belt line
    band = Image.new("RGBA", size, (0, 0, 0, 0))
    bd = ImageDraw.Draw(band, "RGBA")
    bd.rectangle([x0, y_bot - 10, x1, y_bot - 5], fill=(120, 180, 195, 30))
    alpha_mask(band, mask)
    img.alpha_composite(band)


def render_body(car_id, paint_id, overlays=()):
    prof = PROFILES[car_id]
    base = PAINTS[paint_id]
    ramp = _ramp(base, prof.get("ramp_shift", 0.0))
    sm, lut, outline, body_mask, win_mask = _profile_masks(prof)
    size = (W, H)
    img = Image.new("RGBA", size, (0, 0, 0, 0))
    body = Image.new("RGBA", size, (0, 0, 0, 0))
    px = body.load()
    bm = body_mask.load()
    xs = sorted(lut.keys())
    # ---- dithered vertical shading following the silhouette
    for x in xs:
        top = lut[x]
        for y in range(max(0, int(top)), BOTTOM_Y + 1):
            if bm[x, y] == 0:
                continue
            depth = (y - top) / max(1.0, BOTTOM_Y - top)
            idx = int(round(clamp(depth, 0.0, 1.0) * 5.6 + (bayer(x, y) - 0.5) * 1.05))
            idx = int(clamp(idx, 0, len(ramp) - 1))
            px[x, y] = ramp[idx] + (255,)
    d = ImageDraw.Draw(body, "RGBA")

    # ---- side crease and reflection line
    belt = prof["belt_y"]
    rear_x = prof["wheels"][0][0]
    front_x = prof["wheels"][1][0]
    d.line([(rear_x + 8, belt + 7), (front_x - 6, belt + 5)], fill=ramp[1] + (90,), width=1)
    d.line([(rear_x + 8, belt + 8), (front_x - 6, belt + 6)], fill=ramp[5] + (120,), width=1)

    # ---- windows
    for poly in prof["windows"]:
        ys = [p[1] for p in poly]
        _fill_glass(body, size, poly, min(ys) + 2, max(ys))
        # frame
        d.line(poly + [poly[0]], fill=GLASS_FRAME, width=2, joint="curve")
        # inner top highlight
        top_edge = poly[: max(2, len(poly) - 2)]
        d.line(top_edge, fill=(168, 214, 226, 90), width=1)

    # ---- door seam, handle, fuel cap, vent
    dx = prof["door_x"]
    d.line([(dx, belt + 3), (dx - 1, belt + 34), (dx - 4, 159)], fill=(8, 9, 12, 200), width=2)
    d.line([(dx + 2, belt + 4), (dx + 1, belt + 34)], fill=ramp[1] + (80,), width=1)
    hx, hy = prof["handle"]
    d.rounded_rectangle([hx, hy, hx + 24, hy + 5], radius=2, fill=CHROME, outline=TRIM_DARK)
    d.line([(hx + 2, hy + 1), (hx + 21, hy + 1)], fill=CHROME_HI)
    fx, fy = prof["fuel"]
    d.ellipse([fx, fy, fx + 9, fy + 9], fill=ramp[4], outline=(8, 9, 12, 200))
    d.line([(fx + 2, fy + 2), (fx + 7, fy + 7)], fill=(200, 205, 210, 90))
    vx = prof["vent_x"]
    for k in range(3):
        x = vx + k * 7
        d.line([(x, belt + 19), (x - 5, belt + 30)], fill=(8, 9, 12, 210), width=2)
        d.line([(x + 2, belt + 19), (x - 3, belt + 30)], fill=ramp[1] + (110,), width=1)

    # ---- rocker panel between wheels
    d.polygon([(rear_x + 50, 159), (front_x - 50, 159), (front_x - 54, 168), (rear_x + 54, 168)], fill=TRIM_DARK)
    d.line([(rear_x + 50, 159), (front_x - 50, 159)], fill=TRIM_LIGHT, width=1)
    # lower bumper bands, clipped to silhouette
    low = Image.new("RGBA", size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(low, "RGBA")
    ld.rectangle([0, 158, W, 170], fill=(10, 11, 15, 190))
    ld.rectangle([0, 155, W, 156], fill=(60, 68, 80, 70))
    paste_masked(body, low, body_mask)

    # ---- lights
    hlx, hly, hlw, hlh = prof["headlight"]
    d.rounded_rectangle([hlx - 2, hly - 2, hlx + hlw + 2, hly + hlh + 2], radius=3, fill=TRIM_DARK, outline=(8, 9, 12, 255))
    d.rounded_rectangle([hlx, hly, hlx + hlw, hly + hlh], radius=2, fill=mix(LIGHT_CREAM, AMBER, 0.25))
    d.rounded_rectangle([hlx + 2, hly + 1, hlx + hlw - 2, hly + 4], radius=1, fill="#ffffff")
    d.line([(hlx + 3, hly + 6), (hlx + hlw - 3, hly + 6)], fill=AMBER)
    d.point((hlx + hlw - 5, hly + 2), fill="#ffffff")
    tlx, tly, tlw, tlh = prof["taillight"]
    d.rounded_rectangle([tlx - 2, tly - 2, tlx + tlw + 2, tly + tlh + 2], radius=3, fill=TRIM_DARK, outline=(8, 9, 12, 255))
    d.rounded_rectangle([tlx, tly, tlx + tlw, tly + tlh], radius=2, fill=RED)
    d.rounded_rectangle([tlx + 2, tly + 2, tlx + tlw - 2, tly + max(3, tlh - 3)], radius=1, fill=RED_HI)
    d.line([(tlx + 2, tly + 3), (tlx + tlw - 3, tly + 3)], fill="#ffd1c8")
    if car_id == "muscle_01":
        d.line([(tlx + 9, tly + 1), (tlx + 9, tly + tlh - 1)], fill=TRIM_DARK)
        d.line([(tlx + 17, tly + 1), (tlx + 17, tly + tlh - 1)], fill=TRIM_DARK)
    # chrome bumper accents
    d.line([(rear_x + 44, 157), (front_x - 44, 157)], fill=(170, 180, 190, 120), width=1)
    d.line([(hlx - 16, hly + hlh + 6), (hlx + 10, hly + hlh + 4)], fill=(220, 230, 235, 120), width=1)

    # ---- front fender badge
    bx = 382 if car_id == "coupe_01" else (352 if car_id == "hatch_01" else 386)
    d.polygon([(bx, belt - 2), (bx + 5, belt + 1), (bx, belt + 4), (bx - 5, belt + 1)], fill=CHROME, outline=(8, 9, 12, 220))
    d.point((bx, belt), fill=CHROME_HI)

    # ---- exhaust tip
    ex, ey = prof["exhaust"]
    d.rounded_rectangle([ex, ey, ex + 20, ey + 6], radius=2, fill="#5d646d", outline=TRIM_DARK)
    d.rounded_rectangle([ex + 12, ey + 1, ex + 20, ey + 5], radius=1, fill="#08090c")

    # ---- top rim light (roof + hood)
    roof_zone = [(x, y) for x, y in sm if 130 <= x <= 444]
    d.line(roof_zone, fill=ramp[0] + (230,), width=1)
    # shadow line under the roof rail
    d.line([(x, y + 2) for x, y in sm if 236 <= x <= 320], fill=ramp[5] + (110,), width=1)

    # ---- wheel arch holes
    holes = ImageDraw.Draw(body)
    for wx, wy in prof["wheels"]:
        holes.ellipse([wx - WHEEL_HOLE_R, wy - WHEEL_HOLE_R, wx + WHEEL_HOLE_R, wy + WHEEL_HOLE_R], fill=(0, 0, 0, 0))
    # arch lips (outside the hole)
    for wx, wy in prof["wheels"]:
        r = WHEEL_HOLE_R + 1
        d.arc([wx - r, wy - r, wx + r, wy + r], 180, 360, fill=ramp[5] + (255,), width=2)
        d.arc([wx - r - 2, wy - r - 2, wx + r + 2, wy + r + 2], 195, 345, fill=ramp[0] + (170,), width=1)
        d.arc([wx - r, wy - r, wx + r, wy + r], 15, 165, fill=ramp[6] + (200,), width=2)

    # ---- composite body over a soft ground shadow
    shadow = Image.new("RGBA", size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow, "RGBA")
    for i, (a, grow) in enumerate([(70, 14), (88, 6), (120, 0)]):
        sd.ellipse([30 - grow, GROUND_Y + 6 - grow * 0.4, 452 + grow, GROUND_Y + 12 + grow * 0.6], fill=(0, 0, 0, a))
    img.alpha_composite(shadow)
    img.alpha_composite(body)

    # ---- overlays (stripes / carbon hood / aero / wing)
    for layer in overlays:
        ov = render_overlay(car_id, layer, paint_id)
        if ov is not None:
            img.alpha_composite(ov)
    return img


def _carbon_fill(img, mask, poly, base="#11141a", alt="#262f3d", hi="#6e7c90", density=0.5, seed=0):
    tmp = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    td = ImageDraw.Draw(tmp, "RGBA")
    td.polygon(poly, fill=base)
    x0 = int(max(0, min(p[0] for p in poly)))
    x1 = int(min(W - 1, max(p[0] for p in poly)))
    y0 = int(max(0, min(p[1] for p in poly)))
    y1 = int(min(H - 1, max(p[1] for p in poly)))
    px = tmp.load()
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if px[x, y][3] == 0:
                continue
            if ((x // 3 + y // 3) & 1) == 0 and bayer(x + seed, y) < 0.62:
                px[x, y] = rgb(alt) + (255,)
    m = poly_mask((W, H), [poly])
    if mask is not None:
        from PIL import ImageChops
        m = ImageChops.multiply(m, mask)
    alpha_mask(tmp, m)
    img.alpha_composite(tmp)


def render_overlay(car_id, layer, paint_id=None):
    prof = PROFILES[car_id]
    size = (W, H)
    base = PAINTS.get(paint_id or "sunset", "#e8642c")
    ramp = _ramp(base)
    sm, lut, outline, body_mask, win_mask = _profile_masks(prof)
    from PIL import ImageChops
    allowed = ImageChops.subtract(body_mask, win_mask)
    ov = Image.new("RGBA", size, (0, 0, 0, 0))
    d = ImageDraw.Draw(ov, "RGBA")
    front_x = sm[-1][0]
    rear_x = sm[0][0]

    if layer == "stripes":
        x0, x1 = prof["stripe"]
        bands = []
        for off, wdt in [(6, 8), (17, 8)]:
            top_line = []
            bot_line = []
            for x in range(int(x0), int(x1) + 1, 2):
                if x in lut:
                    top_line.append((x, lut[x] + off))
                    bot_line.append((x, lut[x] + off + wdt))
            if len(top_line) > 2:
                bands.append((top_line, bot_line))
                poly = top_line + bot_line[::-1]
                d.polygon(poly, fill=(242, 234, 214, 255))
                d.line(top_line, fill="#fff8ea", width=1)
                d.line(bot_line, fill=(60, 54, 50, 150), width=1)
        # clip stripes away from windows and outside the body
        alpha_mask(ov, allowed)
        return ov

    if layer == "light_hood":
        hx0, hx1, depth = prof["hood"]
        top_line = []
        bot_line = []
        for x in range(int(hx0), int(hx1) + 1, 2):
            if x in lut:
                top_line.append((x, lut[x] + 1))
                bot_line.append((x, min(158, lut[x] + depth + (x - hx0) * 0.03)))
        if len(top_line) > 2:
            poly = top_line + bot_line[::-1]
            _carbon_fill(ov, allowed, poly, seed=3)
            d.line(top_line, fill=(132, 146, 164, 150), width=1)
            # hood pins
            for px_ in (hx0 + 12, hx1 - 24):
                py_ = lut.get(int(px_), top_line[0][1]) + 5
                d.rectangle([px_, py_, px_ + 3, py_ + 3], fill=CHROME, outline=TRIM_DARK)
        alpha_mask(ov, allowed)
        return ov

    if layer == "aero":
        rx = prof["wheels"][0][0]
        fx = prof["wheels"][1][0]
        # side skirt
        skirt = [(rx + 48, 160), (fx - 46, 160), (fx - 50, 172), (rx + 52, 172)]
        _carbon_fill(ov, None, skirt, seed=5)
        d.line([(rx + 48, 160), (fx - 46, 160)], fill=(120, 134, 152, 170), width=1)
        d.line([(rx + 52, 171), (fx - 50, 171)], fill="#07080b", width=1)
        # front splitter lip
        lip = [(front_x - 34, 160), (front_x + 7, 152), (front_x + 9, 159), (front_x - 30, 170), (front_x - 40, 168)]
        _carbon_fill(ov, None, lip, seed=7)
        d.line([(front_x - 34, 160), (front_x + 7, 152)], fill=(130, 142, 158, 190), width=1)
        # rear diffuser
        diff = [(rear_x - 3, 150), (rear_x + 30, 158), (rear_x + 30, 170), (rear_x - 5, 170)]
        _carbon_fill(ov, None, diff, seed=9)
        d.line([(rear_x - 3, 150), (rear_x + 30, 158)], fill=(130, 142, 158, 170), width=1)
        # canard
        d.polygon([(front_x - 52, 103), (front_x - 34, 106), (front_x - 36, 109), (front_x - 54, 106)], fill=rgb("#1a1e26") + (255,))
        d.line([(front_x - 52, 103), (front_x - 34, 106)], fill=(120, 134, 152, 160), width=1)
        return ov

    if layer == "wing":
        w = prof["wing"]
        x0, x1, wy, deck = w["x0"], w["x1"], w["y"], w["deck"]
        if w.get("roof"):
            # roof spoiler lip
            poly = [(x0, wy + 6), (x1, wy - 2), (x1 + 10, wy + 2), (x1 - 2, wy + 7), (x0 + 2, wy + 10)]
            d.polygon(poly, fill=TRIM_DARK)
            d.line([(x0, wy + 6), (x1, wy - 2), (x1 + 10, wy + 2)], fill=ramp[0], width=2)
            d.line([(x0 + 2, wy + 10), (x1 - 2, wy + 7)], fill="#05060a", width=1)
            return ov
        # struts
        for sx in (x0 + 22, x1 - 24):
            d.rectangle([sx, wy + 9, sx + 6, deck + 5], fill=TRIM_DARK)
            d.line([(sx + 1, wy + 10), (sx + 1, deck + 4)], fill=(88, 99, 114, 255))
        # airfoil plane
        plane = [(x0, wy + 4), (x1, wy - 2), (x1 + 11, wy + 2), (x1 - 1, wy + 11), (x0 + 4, wy + 13)]
        _carbon_fill(ov, None, plane, seed=11)
        d.line([(x0, wy + 4), (x1, wy - 2), (x1 + 11, wy + 2)], fill=ramp[0] + (240,), width=2)
        d.line([(x0 + 4, wy + 13), (x1 - 1, wy + 11)], fill="#05060a", width=2)
        d.line([(x0 + 8, wy + 8), (x1 - 6, wy + 3)], fill=(70, 82, 98, 150), width=1)
        # painted end plate at the leading end
        d.polygon([(x0 - 4, wy), (x0 + 5, wy - 2), (x0 + 10, wy + 14), (x0 - 2, wy + 16)], fill=ramp[3], outline=TRIM_DARK)
        d.line([(x0 - 3, wy + 1), (x0 + 4, wy - 1)], fill=ramp[0], width=1)
        d.line([(x0 + 2, wy + 4), (x0 + 6, wy + 13)], fill=ramp[1] + (150,), width=1)
        return ov

    return None


def render_grime(car_id, seed=1234):
    """Dust, mud, scratches and chips overlay (RGBA, multiply-ish)."""
    prof = PROFILES[car_id]
    sm, lut, outline, body_mask, win_mask = _profile_masks(prof)
    from PIL import ImageChops
    allowed = ImageChops.subtract(body_mask, win_mask)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    rnd = random.Random(seed + (zlib.crc32(car_id.encode('utf-8')) & 0xFFFF))
    # bottom dust band
    for x in range(0, W):
        top = lut.get(x)
        if top is None:
            continue
        for y in range(138, 170):
            if body_mask.getpixel((x, y)) == 0:
                continue
            t = clamp((y - 138) / 32.0, 0.0, 1.0)
            if bayer(x, y) < t * 0.55:
                d.point((x, y), fill=(92, 74, 54, 70))
    # mud splashes near wheel arches
    for wx, wy in prof["wheels"]:
        for _ in range(26):
            ang = rnd.uniform(0, math.tau)
            rad = rnd.uniform(WHEEL_HOLE_R - 4, WHEEL_HOLE_R + 36)
            x = int(wx + math.cos(ang) * rad)
            y = int(wy + math.sin(ang) * rad * 0.8)
            if 0 <= x < W and 0 <= y < H and allowed.getpixel((x, y)) > 0:
                rr = rnd.randint(1, 4)
                d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=(74, 58, 42, rnd.randint(50, 130)))
    # scratches and chips
    for _ in range(18):
        x = rnd.randint(int(sm[0][0]) + 20, int(sm[-1][0]) - 30)
        y = rnd.randint(60, 155)
        ln = rnd.randint(4, 16)
        dx = rnd.choice([-1, 1]) * rnd.randint(0, 2)
        if allowed.getpixel((x, y)) > 0:
            d.line([(x, y), (x + ln, y + dx)], fill=(220, 214, 200, rnd.randint(35, 80)))
    for _ in range(14):
        x = rnd.randint(int(sm[0][0]) + 16, int(sm[-1][0]) - 16)
        y = rnd.randint(70, 150)
        if allowed.getpixel((x, y)) > 0:
            d.rectangle([x, y, x + rnd.randint(1, 3), y + 1], fill=(30, 28, 28, 110))
    # dust on roof
    for _ in range(280):
        x = rnd.randint(80, 350)
        y = rnd.randint(30, 90)
        if 0 <= x < W and allowed.getpixel((x, y)) > 0:
            d.point((x, y), fill=(160, 146, 122, rnd.randint(16, 42)))
    alpha_mask(img, allowed)
    return img


def _wheel_poly(cx, cy, r0, r1, a, half, samples=1.0):
    pts = []
    n = 4
    for i in range(n + 1):
        t = a - half + (2 * half) * i / n
        pts.append((cx + math.cos(t) * r1, cy + math.sin(t) * r1))
    for i in range(n + 1):
        t = a + half - (2 * half) * i / n
        pts.append((cx + math.cos(t) * r0, cy + math.sin(t) * r0))
    return pts


def render_wheel(sport=False, seed=7):
    s = WHEEL_SIZE
    cx = cy = s / 2.0
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    rnd = random.Random(seed)

    # tire
    d.ellipse([cx - 40, cy - 40, cx + 40, cy + 40], fill="#141519", outline="#07080b")
    d.ellipse([cx - 38, cy - 38, cx + 38, cy + 38], fill="#1b1d22")
    # tread notches
    for i in range(24):
        a = i * math.tau / 24
        x = cx + math.cos(a) * 39
        y = cy + math.sin(a) * 39
        d.line([(x, y), (cx + math.cos(a + 0.06) * 36, cy + math.sin(a + 0.06) * 36)], fill="#0d0e11", width=1)
    # tire highlights
    d.arc([cx - 40, cy - 40, cx + 40, cy + 40], 200, 300, fill="#4a4e58", width=2)
    d.arc([cx - 35, cy - 35, cx + 35, cy + 35], 205, 270, fill="#2e323b", width=2)
    d.arc([cx - 40, cy - 40, cx + 40, cy + 40], 20, 160, fill="#07080a", width=2)
    # sidewall ring
    d.ellipse([cx - 33, cy - 33, cx + 33, cy + 33], outline="#262a31", width=1)

    # brake disc + caliper
    d.ellipse([cx - 19, cy - 19, cx + 19, cy + 19], fill="#3d424a", outline="#1b1e23")
    d.ellipse([cx - 14, cy - 14, cx + 14, cy + 14], fill="#262a30")
    d.arc([cx - 19, cy - 19, cx + 19, cy + 19], 195, 250, fill="#ff8a2a", width=5)
    d.arc([cx - 19, cy - 19, cx + 19, cy + 19], 195, 250, fill="#ffb45a", width=1)

    # rim outer lip
    rim_r = 26
    d.ellipse([cx - rim_r, cy - rim_r, cx + rim_r, cy + rim_r], fill="#0c0e12", outline="#d7dfe5", width=2)
    d.arc([cx - rim_r + 1, cy - rim_r + 1, cx + rim_r - 1, cy + rim_r - 1], 200, 320, fill="#f6fafc", width=1)
    d.arc([cx - rim_r - 1, cy - rim_r - 1, cx + rim_r + 1, cy + rim_r + 1], 20, 160, fill="#3a4049", width=1)

    if sport:
        spokes = 7
        base_col = "#aeb7c0"
        hi_col = "#f2f7fa"
        lo_col = "#5f6873"
        half = 0.055
        r_in, r_out = 6.5, 24.0
    else:
        spokes = 5
        base_col = "#b9c1c8"
        hi_col = "#f4f8fb"
        lo_col = "#6a737d"
        half = 0.085
        r_in, r_out = 7.0, 23.5

    for k in range(spokes):
        a = k * math.tau / spokes + 0.2
        if sport:
            # split spoke
            for sgn in (-1, 1):
                aa = a + sgn * 0.10
                poly = _wheel_poly(cx, cy, r_in, r_out, aa, 0.035)
                d.polygon(poly, fill=base_col)
                d.line([(cx + math.cos(aa - 0.03) * r_in, cy + math.sin(aa - 0.03) * r_in),
                        (cx + math.cos(aa - 0.03) * r_out, cy + math.sin(aa - 0.03) * r_out)], fill=hi_col, width=1)
        else:
            poly = _wheel_poly(cx, cy, r_in, r_out, a, half)
            d.polygon(poly, fill=base_col)
            d.line([(cx + math.cos(a - half) * r_in, cy + math.sin(a - half) * r_in),
                    (cx + math.cos(a - half) * (r_out - 1), cy + math.sin(a - half) * (r_out - 1))], fill=hi_col, width=1)
            d.line([(cx + math.cos(a + half) * r_in, cy + math.sin(a + half) * r_in),
                    (cx + math.cos(a + half) * (r_out - 1), cy + math.sin(a + half) * (r_out - 1))], fill=lo_col, width=1)
    # hub
    d.ellipse([cx - 8, cy - 8, cx + 8, cy + 8], fill="#2a2f37", outline="#d7dfe5", width=1)
    d.ellipse([cx - 4, cy - 4, cx + 4, cy + 4], fill=base_col if sport else "#d6dde3", outline="#1b1e23")
    for k in range(5):
        a = k * math.tau / 5 + 0.55
        d.point((cx + math.cos(a) * 6, cy + math.sin(a) * 6), fill="#0e1014")
    return img


def render_car_composite(car_id, paint_id, overlays=(), sport_wheels=False, grime=None, scale=1):
    """Convenience composite for previews: shadow+body+wheels(+grime) in sprite space."""
    body = render_body(car_id, paint_id, overlays)
    prof = PROFILES[car_id]
    comp = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    wheel = render_wheel(sport=sport_wheels, seed=7)
    # wheels behind the body
    wl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for wx, wy in prof["wheels"]:
        wl.alpha_composite(wheel, (wx - WHEEL_SIZE // 2, wy - WHEEL_SIZE // 2))
    comp.alpha_composite(wl)
    comp.alpha_composite(body)
    if grime is not None:
        g = render_grime(car_id)
        alpha_mask(g, Image.new("L", (W, H), int(clamp(grime, 0.0, 1.0) * 255)))
        comp.alpha_composite(g)
    if scale != 1:
        comp = comp.resize((W * scale, H * scale), Image.NEAREST)
    return comp
