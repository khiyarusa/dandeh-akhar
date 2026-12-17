"""Procedural illustrated car sprites (clean vector-style pixel art).

Each car is authored on a 480x200 canvas, facing right. Geometry is drawn at
4x supersampling and shaded with smooth numpy tone ramps, then composited as
480x200 RGBA layers: body, glass + trim, details and optional part overlays.
Wheels are separate 96x96 sprites drawn behind the body so the game spins them.

Public API (used by generate_assets.py / contact_sheet.py / previews):
    W, H, WHEEL_SIZE, GROUND_Y, PAINTS, PROFILES
    render_body, render_overlay, render_grime, render_wheel, render_car_composite
"""
from __future__ import annotations
import math, random, zlib
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops

W, H = 480, 200
SS = 4
WHEEL_SIZE = 96
GROUND_Y = 183.0
BOTTOM_Y = 166.5
ARCH_R = 42.5
WHEEL_R = 41.0

PAINTS = {
    "sunset": "#e8642c",
    "teal": "#1fa6a0",
    "crimson": "#b3202e",
    "ivory": "#d9d2bf",
    "midnight": "#26325c",
}

# ------------------------------------------------------------------ profiles
PROFILES = {
    "coupe_01": {
        "top": [(23, 158), (23, 143), (28, 127), (41, 112), (63, 101), (96, 93), (132, 88),
                (166, 86), (186, 72), (208, 56), (234, 45), (264, 40), (294, 40), (318, 47),
                (340, 64), (357, 80), (382, 88), (420, 94), (446, 102), (460, 114), (467, 130),
                (467, 147), (460, 160)],
        "wheels": [(118, 141), (372, 141)],
        "glass": [
            [(154, 85), (170, 76), (187, 65), (207, 54), (227, 47), (248, 43), (256, 42), (256, 85)],
            [(262, 42), (286, 41), (306, 45), (325, 58), (340, 72), (350, 84), (351, 86), (262, 86)],
        ],
        "belt": [(56, 104), (140, 92), (250, 91), (360, 94), (446, 103)],
        "door_x": 256, "handle": (268, 99, 22, 5), "fuel": (108, 102, 9),
        "mirror": (350, 74, 16, 10), "vents": (314, 111, 3),
        "headlight": [(428, 100), (449, 103), (459, 104), (460, 112), (446, 113), (430, 111)],
        "taillight": [(23, 99), (50, 99), (53, 103), (53, 110), (23, 110)],
        "rocker": (160, 157.5, 330, 166.0),
        "front_intake": [(441, 148), (462, 147), (466, 156), (460, 163), (446, 162)],
        "rear_valance": [(25, 151), (60, 154), (58, 164), (31, 163), (25, 156)],
        "exhaust": (27, 163, 19, 6),
        "highlights": [(112, 112, 64, 20, 0.16), (330, 106, 82, 18, 0.14), (420, 116, 36, 12, 0.10)],
        "hood": (352, 452), "wing": {"type": "gt", "x0": 28, "x1": 134, "y": 66, "deck": 97},
        "tails": 0,
    },
    "hatch_01": {
        "top": [(24, 152), (21, 136), (24, 116), (30, 98), (40, 78), (52, 56), (70, 42),
                (104, 34), (150, 32), (190, 33), (222, 38), (242, 52), (262, 70), (280, 84),
                (308, 88), (352, 94), (386, 102), (400, 114), (406, 132), (406, 148), (400, 160)],
        "wheels": [(112, 141), (338, 141)],
        "glass": [
            [(56, 82), (66, 62), (82, 47), (102, 38), (128, 35), (186, 35), (186, 84)],
            [(194, 35), (220, 38), (236, 50), (256, 68), (272, 84), (274, 86), (194, 86)],
        ],
        "belt": [(48, 96), (112, 88), (210, 87), (292, 92), (386, 104)],
        "door_x": 190, "handle": (202, 98, 20, 5), "fuel": (62, 98, 8),
        "mirror": (268, 72, 15, 9), "vents": (300, 108, 3),
        "headlight": [(368, 100), (390, 104), (398, 108), (398, 116), (382, 117), (370, 113)],
        "taillight": [(22, 96), (35, 96), (37, 102), (35, 122), (23, 122)],
        "rocker": (156, 157.5, 296, 166.0),
        "front_intake": [(378, 146), (402, 146), (404, 154), (398, 162), (382, 162)],
        "rear_valance": [(24, 148), (52, 152), (50, 163), (28, 162), (23, 154)],
        "exhaust": (28, 163, 17, 6),
        "highlights": [(102, 108, 56, 20, 0.15), (236, 104, 80, 20, 0.15), (352, 114, 32, 12, 0.10)],
        "hood": (292, 396), "wing": {"type": "roof", "x0": 34, "x1": 96, "y": 27, "deck": 42},
        "tails": 0,
    },
    "muscle_01": {
        "top": [(18, 154), (17, 138), (20, 121), (30, 105), (44, 98), (64, 92), (96, 84),
                (130, 72), (160, 56), (184, 45), (214, 37), (250, 34), (278, 37), (294, 48),
                (314, 68), (332, 82), (362, 86), (402, 90), (436, 96), (454, 106), (463, 122),
                (466, 140), (462, 156)],
        "wheels": [(116, 141), (386, 141)],
        "glass": [
            [(152, 82), (170, 70), (188, 58), (210, 47), (238, 40), (250, 39), (250, 82)],
            [(256, 39), (274, 39), (292, 48), (310, 66), (328, 82), (256, 82)],
        ],
        "belt": [(38, 100), (112, 90), (230, 88), (330, 88), (446, 100)],
        "door_x": 248, "handle": (258, 96, 22, 5), "fuel": (78, 94, 9),
        "mirror": (326, 70, 16, 10), "vents": (296, 106, 4),
        "headlight": [(432, 98), (452, 101), (460, 103), (461, 111), (448, 112), (434, 110)],
        "taillight": [(19, 97), (56, 97), (57, 102), (56, 111), (19, 111)],
        "rocker": (160, 157.5, 340, 166.0),
        "front_intake": [(442, 146), (462, 147), (464, 156), (458, 162), (446, 162)],
        "rear_valance": [(20, 150), (56, 154), (54, 164), (26, 163), (19, 156)],
        "exhaust": (22, 162, 22, 7),
        "highlights": [(100, 108, 70, 22, 0.16), (380, 108, 50, 20, 0.12), (410, 102, 44, 10, 0.10)],
        "hood": (352, 452), "wing": {"type": "ducktail", "x0": 12, "x1": 64, "y": 84, "deck": 96},
        "tails": 2,
    },
}


# ------------------------------------------------------------------ geometry / mask helpers
def _rgb(h):
    if isinstance(h, str):
        h = h.lstrip("#")
        return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], dtype=float)
    return np.array(h[:3], dtype=float)


def _catmull(points, samples=14):
    pts = []
    n = len(points)
    for i in range(n - 1):
        p0 = points[max(i - 1, 0)]
        p1 = points[i]
        p2 = points[i + 1]
        p3 = points[min(i + 2, n - 1)]
        for s in range(samples):
            t = s / samples
            t2 = t * t
            t3 = t2 * t
            x = 0.5 * ((2 * p1[0]) + (-p0[0] + p2[0]) * t + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2
                       + (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3)
            y = 0.5 * ((2 * p1[1]) + (-p0[1] + p2[1]) * t + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2
                       + (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3)
            pts.append((x, y))
    pts.append(points[-1])
    return pts


def _mask(polys, ellipses=(), ss=SS):
    im = Image.new("L", (W * ss, H * ss), 0)
    d = ImageDraw.Draw(im)
    for p in polys:
        d.polygon([(x * ss, y * ss) for x, y in p], fill=255)
    for e in ellipses:
        d.ellipse([v * ss for v in e], fill=255)
    return im


def _layer():
    return Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))


def _sp(pts, ss=SS):
    return [(x * ss, y * ss) for x, y in pts]


def _down(im):
    return im.resize((W, H), Image.LANCZOS)


def _body_polygon(prof):
    sm = _catmull(prof["top"], 16)
    x0 = sm[0][0]
    x1 = sm[-1][0]
    _, end_y = sm[-1]
    front = [(x1 + 1.5, end_y + 2), (x1 - 2.5, 164.0), (x1 - 12.0, BOTTOM_Y)]
    bottom = [(x1 - 22.0, BOTTOM_Y), (x0 + 22.0, BOTTOM_Y)]
    rear = [(x0 + 8.5, 163.2), (x0 + 1.5, 154.5), (x0, 143.0)]
    return sm + front + bottom + rear


def _geom(prof):
    sm = _catmull(prof["top"], 16)
    px = [p[0] for p in sm]
    py = [p[1] for p in sm]
    xs = np.arange(W)
    top_y = np.interp(xs, px, py, left=np.nan, right=np.nan)
    body_ss = _mask([_body_polygon(prof)])
    ell = [(wx - ARCH_R, wy - ARCH_R, wx + ARCH_R, wy + ARCH_R) for wx, wy in prof["wheels"]]
    arch_ss = _mask([], ellipses=ell)
    glass_ss = _mask(prof["glass"]) if prof.get("glass") else Image.new("L", (W * SS, H * SS), 0)
    body_m = np.asarray(_down(body_ss), dtype=float) / 255.0
    arch_m = np.asarray(_down(arch_ss), dtype=float) / 255.0
    glass_m = np.asarray(_down(glass_ss), dtype=float) / 255.0
    cut = np.clip(body_m - arch_m, 0, 1)
    return {
        "sm": sm, "xs": xs, "top_y": top_y, "px": px, "py": py,
        "body_ss": body_ss, "arch_ss": arch_ss, "glass_ss": glass_ss,
        "body_m": body_m, "arch_m": arch_m, "glass_m": glass_m, "cut": cut,
        "x_min": float(min(px)), "x_max": float(max(px)),
    }


def _paint_ramp(base_hex):
    base = _rgb(base_hex)
    lum = (base[0] * 0.3 + base[1] * 0.59 + base[2] * 0.11) / 255.0
    hi_k = 1.0 if lum < 0.72 else 0.62
    stops_t = [0.0, 0.06, 0.15, 0.29, 0.31, 0.47, 0.67, 0.86, 1.0]
    stops_c = [
        base + (_rgb("#fff8ec") - base) * (0.78 * hi_k),
        base + (_rgb("#fff1de") - base) * (0.52 * hi_k),
        base + (_rgb("#ffe8cf") - base) * (0.27 * hi_k),
        base + (_rgb("#ffffff") - base) * (0.08 * hi_k),
        base + (_rgb("#ffffff") - base) * (0.08 * hi_k),
        base.copy(),
        base + (_rgb("#161524") - base) * 0.36,
        base + (_rgb("#0b0c16") - base) * 0.58,
        base + (_rgb("#06070e") - base) * 0.74,
    ]
    return base, stops_t, stops_c


# ------------------------------------------------------------------ body
def render_body(car_id, paint_id, overlays=()):
    prof = PROFILES[car_id]
    g = _geom(prof)
    cut = g["cut"]
    xs = g["xs"]
    top_y = g["top_y"]
    base, stops_t, stops_c = _paint_ramp(PAINTS[paint_id])
    yy = np.arange(H)[:, None]
    xx = np.ones((H, 1)) * xs[None, :]
    yf = yy * np.ones((1, W))
    t = (yy - top_y[None, :]) / np.maximum(1.0, BOTTOM_Y - top_y[None, :])
    t = np.clip(np.nan_to_num(t, nan=0.5), 0, 1)
    col = np.zeros((H, W, 3))
    for c in range(3):
        col[:, :, c] = np.interp(t, stops_t, [float(s[c]) for s in stops_c])
    # glossy shoulder sheen
    sheen = np.exp(-((t - 0.30) / 0.045) ** 2)
    col += sheen[:, :, None] * np.array([255, 246, 228])[None, None, :] * 0.22
    # soft floor-bounce reflection on the lower body
    bounce = np.exp(-((t - 0.74) / 0.065) ** 2)
    col += bounce[:, :, None] * np.array([130, 165, 175])[None, None, :] * 0.06
    # painted-metal specular spots
    for hx, hy, rx, ry, k in prof.get("highlights", []):
        spot = np.exp(-(((xx - hx) / rx) ** 2 + ((yf - hy) / ry) ** 2))
        col += spot[:, :, None] * np.array([255, 248, 236])[None, None, :] * k
    # ambient occlusion around wheel arches + under rocker
    ao = np.ones((H, W))
    for wx, wy in prof["wheels"]:
        d = np.sqrt((xx - wx) ** 2 + (yf - wy) ** 2)
        ao *= 1 - 0.44 * np.clip(1 - (d - ARCH_R) / 12.0, 0, 1)
    ao *= 1 - 0.22 * np.clip((t - 0.87) / 0.13, 0, 1)
    col *= ao[:, :, None]
    arr = np.clip(col, 0, 255)
    body = Image.fromarray(np.dstack([arr, cut * 255.0]).astype(np.uint8), "RGBA")
    # inner edge shading (keeps silhouette readable without a hard black outline)
    er = g["body_ss"].filter(ImageFilter.MinFilter(9))
    edge = np.clip(g["body_m"] - np.asarray(_down(er), dtype=float) / 255.0, 0, 1) * cut
    a = np.asarray(body).astype(float)
    ecol = base * 0.22 + np.array([6, 8, 12]) * 0.78
    a[:, :, :3] = a[:, :, :3] * (1 - edge[:, :, None] * 0.85) + ecol[None, None, :] * edge[:, :, None] * 0.85
    body = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")

    # ---- glass (clipped to body, then frame drawn on top)
    glass = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    frame = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    if prof.get("glass"):
        gh = H * SS
        gy = np.arange(gh) / float(gh)
        r = np.interp(gy, [0.10, 0.30, 0.55, 0.85], [150, 97, 44, 15])
        gg = np.interp(gy, [0.10, 0.30, 0.55, 0.85], [205, 152, 82, 26])
        b = np.interp(gy, [0.10, 0.30, 0.55, 0.85], [220, 168, 104, 40])
        ga = np.zeros((gh, W * SS, 4), dtype=np.uint8)
        ga[:, :, 0] = r[:, None]
        ga[:, :, 1] = gg[:, None]
        ga[:, :, 2] = b[:, None]
        ga[:, :, 3] = 255
        glass = Image.fromarray(ga, "RGBA")
        gd = ImageDraw.Draw(glass, "RGBA")
        for (x0, wd, a_) in [(176, 18, 40), (205, 5, 62), (292, 24, 32), (323, 6, 50), (186, 50, 16)]:
            gd.polygon([(x0 * SS, 32 * SS), ((x0 + wd) * SS, 32 * SS), ((x0 + wd - 46) * SS, 100 * SS), ((x0 - 46) * SS, 100 * SS)],
                       fill=(228, 248, 252, a_))
        # interior hints (seat + headrest + dash line)
        side = 1.0 if car_id != "hatch_01" else 0.92
        gd.ellipse([222 * SS, 68 * SS, 244 * SS, 98 * SS], fill=(8, 16, 22, 105))
        gd.rectangle([247 * SS, 72 * SS, 253 * SS, 98 * SS], fill=(8, 16, 22, 95))
        gd.polygon([(264 * SS, 92 * SS), (296 * SS, 78 * SS), (346 * SS, 88 * SS), (346 * SS, 98 * SS)], fill=(6, 12, 18, 95))
        gd.line([(268 * SS, 62 * SS), (332 * SS * side, 62 * SS)], fill=(190, 230, 238, 20), width=int(3 * SS))
        glass.putalpha(g["glass_ss"])
        glass = _down(glass)
        gaa = np.asarray(glass).astype(float)
        gaa[:, :, 3] *= cut
        glass = Image.fromarray(np.clip(gaa, 0, 255).astype(np.uint8), "RGBA")
        # frame on top of glass
        fr = _layer()
        fd = ImageDraw.Draw(fr)
        for p in prof["glass"]:
            closed = p + [p[0]]
            fd.line(_sp(closed), fill=(13, 17, 23, 255), width=int(4.6 * SS), joint="curve")
        gx0 = min(p[0] for p in prof["glass"][0])
        gx1 = max(p[0] for p in prof["glass"][-1])
        fd.line([(gx0 * SS, 86.6 * SS), ((gx1 + 1) * SS, 86.6 * SS)], fill=(13, 17, 23, 255), width=int(3.6 * SS))
        if len(prof["glass"]) > 1:
            xr = max(p[0] for p in prof["glass"][0])
            xl = min(p[0] for p in prof["glass"][1])
            fd.polygon([((xr - 1) * SS, 38 * SS), ((xl + 3) * SS, 38 * SS), ((xl + 2) * SS, 88 * SS), ((xr - 1) * SS, 88 * SS)],
                       fill=(13, 17, 23, 255))
        frame = _down(fr)
        fa = np.asarray(frame).astype(float)
        fa[:, :, 3] *= cut
        frame = Image.fromarray(np.clip(fa, 0, 255).astype(np.uint8), "RGBA")
    glass_a = np.asarray(glass)[:, :, 3] / 255.0
    frame_a = np.asarray(frame)[:, :, 3] / 255.0
    allowed = np.clip(cut - glass_a - frame_a, 0, 1)

    # ---- detail layer clipped to painted body
    det = _layer()
    d = ImageDraw.Draw(det, "RGBA")
    S = SS
    dark = tuple(int(v) for v in (base * 0.22 + np.array([8, 10, 15]) * 0.78)) + (255,)
    # rocker panel
    rx0, ry0, rx1, ry1 = prof["rocker"]
    d.rounded_rectangle([rx0 * S, ry0 * S, rx1 * S, ry1 * S], radius=int(3 * S), fill=(12, 15, 21, 238))
    d.line([(rx0 * S + 4, (ry0 + 1.2) * S), (rx1 * S - 4, (ry0 + 1.2) * S)], fill=(76, 88, 104, 190), width=int(1.2 * S))
    # belt crease highlight + shadow
    belt = _catmull(prof["belt"], 10)
    d.line(_sp([(x, y - 1.4) for x, y in belt]), fill=(255, 250, 240, 58), width=int(1.5 * S), joint="curve")
    d.line(_sp([(x, y + 1.2) for x, y in belt]), fill=(8, 10, 16, 88), width=int(1.6 * S), joint="curve")
    # door seam
    dx = prof["door_x"]
    d.line([(dx * S, 89 * S), ((dx - 1.5) * S, 128 * S), ((dx - 2.5) * S, 158 * S)], fill=(8, 10, 15, 178), width=int(1.5 * S), joint="curve")
    d.line([((dx + 1.6) * S, 90 * S), ((dx + 0.2) * S, 128 * S), ((dx - 0.8) * S, 157 * S)], fill=(255, 250, 240, 52), width=int(1.0 * S), joint="curve")
    # handle
    hx, hy, hw, hh = prof["handle"]
    d.rounded_rectangle([hx * S, hy * S, (hx + hw) * S, (hy + hh) * S], radius=int(2.2 * S), fill=(198, 208, 216, 255), outline=(18, 21, 27, 255), width=int(0.9 * S))
    d.line([((hx + 2) * S, (hy + 1.2) * S), ((hx + hw - 3) * S, (hy + 1.2) * S)], fill=(255, 255, 255, 220), width=int(0.9 * S))
    # fuel cap
    fx, fy, fr = prof["fuel"]
    d.ellipse([(fx - fr / 2) * S, (fy - fr / 2) * S, (fx + fr / 2) * S, (fy + fr / 2) * S], outline=(14, 17, 22, 200), width=int(1.4 * S))
    d.arc([(fx - fr / 2 + 1) * S, (fy - fr / 2 + 1) * S, (fx + fr / 2 - 1) * S, (fy + fr / 2 - 1) * S], 190, 290, fill=(255, 250, 240, 105), width=int(1.0 * S))
    # side vents
    vx, vy, cnt = prof["vents"]
    for k in range(cnt):
        x = vx + k * 7.5
        d.line([(x * S, vy * S), ((x - 5) * S, (vy + 20) * S)], fill=(8, 10, 15, 235), width=int(2.2 * S))
        d.line([((x + 1.9) * S, vy * S), ((x - 3.1) * S, (vy + 20) * S)], fill=(255, 250, 240, 82), width=int(0.9 * S))
    # mirror (body-colored cap on a dark stem)
    mx, my, mw, mh = prof["mirror"]
    d.polygon(_sp([(mx + 2, my + mh * 0.72), (mx + mw - 2, my + mh * 0.62), (mx + mw - 4, my + mh * 1.15), (mx, my + mh * 1.05)]), fill=(12, 15, 21, 255))
    d.polygon(_sp([(mx, my + mh * 0.5), (mx + 2.5, my), (mx + mw - 3, my + 0.5), (mx + mw, my + 3.4), (mx + mw - 1.5, my + mh * 0.84), (mx + 4.5, my + mh * 0.86)]),
              fill=tuple(int(v) for v in (base * 0.95)) + (255,), outline=(12, 15, 21, 255))
    d.line(_sp([(mx + 3, my + 1.4), (mx + mw - 4, my + 1.8)]), fill=(255, 250, 240, 170), width=int(1.0 * S))
    d.line(_sp([(mx + 4, my + mh * 0.8), (mx + mw - 3, my + mh * 0.78)]), fill=(8, 10, 16, 170), width=int(1.3 * S))
    # bumpers / intakes
    fi = prof["front_intake"]
    d.polygon(_sp(fi), fill=(11, 14, 20, 242))
    for k in range(1, 3):
        x0 = fi[0][0] + k * 6.3
        d.line([(x0 * S, (fi[0][1] + 2) * S), ((x0 - 3) * S, (fi[-1][1] - 1) * S)], fill=(92, 104, 120, 88), width=int(0.9 * S))
    rv = prof["rear_valance"]
    d.polygon(_sp(rv), fill=(11, 14, 20, 242))
    d.line([(rv[0][0] * S, (rv[0][1] + 1) * S), ((rv[0][0] + 3) * S, (rv[-1][1] - 1) * S)], fill=(92, 104, 120, 95), width=int(0.9 * S))
    # exhaust tip
    ex, ey, ew, eh = prof["exhaust"]
    d.rounded_rectangle([ex * S, ey * S, (ex + ew) * S, (ey + eh) * S], radius=int(2 * S), fill=(158, 167, 177, 255), outline=(15, 18, 23, 255), width=int(0.9 * S))
    d.rounded_rectangle([(ex + ew - 6) * S, (ey + 1) * S, (ex + ew) * S, (ey + eh - 1) * S], radius=int(1.5 * S), fill=(8, 9, 12, 255))
    d.line([((ex + 2) * S, (ey + 1.3) * S), ((ex + ew - 7) * S, (ey + 1.3) * S)], fill=(244, 248, 252, 210), width=int(0.9 * S))
    # headlight
    hl = prof["headlight"]
    d.polygon(_sp(hl), fill=(16, 20, 26, 255))
    hx0, hy0 = hl[0]
    hl_in = [(hx0 + 2, hy0 + 1.6), (hl[1][0] + 1.5, hl[1][1] + 1.2), (hl[2][0] - 2, hl[2][1] + 1.4),
             (hl[3][0] - 1, hl[3][1] - 1.6), (hl[4][0] + 1, hl[4][1] - 2), (hl[5][0] + 1, hl[5][1] - 1.6)]
    d.polygon(_sp(hl_in), fill=(255, 236, 186, 255))
    d.polygon(_sp([(hl[0][0] + 4, hy0 + 2), (hl[1][0], hl[1][1] + 1.6), (hl[1][0] + 1, hl[1][1] + 4.2), (hl[0][0] + 7, hy0 + 4.4)]),
              fill=(255, 255, 255, 245))
    d.line([((hl[4][0]) * S, (hl[4][1] - 1.2) * S), ((hl[3][0] - 1) * S, (hl[3][1] - 2.2) * S)], fill=(255, 160, 60, 235), width=int(1.6 * S))
    # taillight
    tl = prof["taillight"]
    d.polygon(_sp(tl), fill=(20, 22, 28, 255))
    ti = [(tl[0][0] + 1.5, tl[0][1] + 1.8), (tl[1][0] - 2.5, tl[1][1] + 1.8), (tl[2][0] - 2.2, tl[2][1] + 1.0),
          (tl[3][0] - 2.2, tl[3][1] - 2.2), (tl[4][0] + 1.5, tl[4][1] - 2.2)]
    d.polygon(_sp(ti), fill=(224, 44, 42, 255))
    d.rectangle([(tl[0][0] + 3) * S, (tl[0][1] + 3.2) * S, (tl[1][0] - 5) * S, (tl[0][1] + 5.6) * S], fill=(255, 120, 104, 245))
    d.rectangle([(tl[0][0] + 3) * S, (tl[0][1] + 7.2) * S, (tl[1][0] - 9) * S, (tl[0][1] + 8.6) * S], fill=(150, 24, 26, 220))
    if prof.get("tails", 0):
        tw = tl[1][0] - tl[0][0]
        for k in range(1, prof["tails"] + 1):
            xdiv = tl[0][0] + tw * k / (prof["tails"] + 1.0)
            d.line([(xdiv * S, (tl[0][1] + 1) * S), (xdiv * S, (tl[4][1] - 1) * S)], fill=(20, 22, 28, 255), width=int(1.8 * S))
    # wheel arch lips
    for wx, wy in prof["wheels"]:
        r = ARCH_R
        d.arc([(wx - r - 1.2) * S, (wy - r - 1.2) * S, (wx + r + 1.2) * S, (wy + r + 1.2) * S], 182, 358, fill=dark, width=int(3.0 * S))
        d.arc([(wx - r - 2.4) * S, (wy - r - 2.4) * S, (wx + r + 2.4) * S, (wy + r + 2.4) * S], 206, 336, fill=(255, 246, 230, 78), width=int(1.2 * S))
        d.arc([(wx - r + 0.6) * S, (wy - r + 0.6) * S, (wx + r - 0.6) * S, (wy + r - 0.6) * S], 186, 355, fill=(8, 10, 15, 225), width=int(1.4 * S))
    det = _down(det)
    da = np.asarray(det).astype(float)
    da[:, :, 3] *= allowed
    det = Image.fromarray(np.clip(da, 0, 255).astype(np.uint8), "RGBA")

    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    out.alpha_composite(body)
    out.alpha_composite(glass)
    out.alpha_composite(frame)
    out.alpha_composite(det)
    for layer in overlays:
        ov = render_overlay(car_id, layer, paint_id)
        if ov is not None:
            out.alpha_composite(ov)
    return out


# ------------------------------------------------------------------ overlays
def _overlay_ctx(prof):
    g = _geom(prof)
    return g, np.clip(g["cut"] - g["glass_m"], 0, 1)


def _carbonize(im):
    arr = np.asarray(im).astype(float)
    yy, xx = np.mgrid[0:H, 0:W]
    weave = ((xx // 2 + yy // 2) & 1).astype(float)
    mask = (arr[:, :, 3] > 170).astype(float) * 0.10
    arr[:, :, :3] = arr[:, :, :3] * (1 - weave[:, :, None] * mask[:, :, None]) + np.array([70, 82, 100])[None, None, :] * (weave[:, :, None] * mask[:, :, None])
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")


def _clip_alpha(im, allowed):
    a = np.asarray(im).astype(float)
    a[:, :, 3] *= allowed
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")


def render_overlay(car_id, layer, paint_id=None):
    prof = PROFILES[car_id]
    g, allowed = _overlay_ctx(prof)
    base = _rgb(PAINTS.get(paint_id or "sunset", "#e8642c"))
    S = SS
    if layer == "stripes":
        # clean two-tone side stripe package (breaks naturally at wheel arches)
        lay = _layer()
        d = ImageDraw.Draw(lay, "RGBA")
        x0 = int(g["x_min"]) - 8
        x1 = int(g["x_max"]) - 2

        def sl(x):
            return -0.012 * (x - 110)

        def band(ya, yb, col):
            top = [(x, ya + sl(x)) for x in range(x0, x1, 2)]
            bot = [(x, yb + sl(x)) for x in range(x0, x1, 2)]
            d.polygon(_sp(top + bot[::-1]), fill=col)
        band(117, 130, (242, 233, 210, 255))
        band(133, 138, (242, 233, 210, 225))
        d.line(_sp([(x, 116.4 + sl(x)) for x in range(x0, x1, 2)]), fill=(255, 252, 244, 225), width=int(1.1 * S))
        d.line(_sp([(x, 138.6 + sl(x)) for x in range(x0, x1, 2)]), fill=(40, 34, 32, 155), width=int(1.2 * S))
        return _clip_alpha(_down(lay), allowed)
    if layer == "light_hood":
        hx0, hx1 = prof["hood"]
        top_y = g["top_y"]

        def draw_hood(d):
            top = []
            bot = []
            for x in range(int(hx0), int(hx1), 2):
                ty = top_y[x]
                if math.isnan(ty):
                    continue
                top.append((x, ty + 1.5))
                bot.append((x, ty + 13.0))
            if len(top) > 2:
                d.polygon(_sp(top + bot[::-1]), fill=(17, 21, 28, 252))
                d.line(_sp(top), fill=(142, 158, 178, 200), width=int(1.2 * S))
                d.line(_sp(bot), fill=(4, 6, 10, 230), width=int(1.3 * S))
                span = hx1 - hx0
                for frac in (0.22, 0.5, 0.76):
                    vx = int(hx0 + span * frac)
                    vy = top_y[vx] + 5.2
                    d.line(_sp([(vx, vy + 1), (vx + 11, vy + 2.4)]), fill=(4, 6, 10, 235), width=int(2.2 * S))
                    d.line(_sp([(vx, vy + 3.2), (vx + 11, vy + 4.6)]), fill=(110, 126, 148, 150), width=int(0.9 * S))
                for px_ in (int(hx0) + 9, int(hx1) - 14):
                    py_ = top_y[px_] + 8.0
                    d.ellipse([(px_ - 1.8) * S, (py_ - 1.8) * S, (px_ + 1.8) * S, (py_ + 1.8) * S], fill=(210, 218, 226, 255), outline=(10, 12, 16, 255))
        return _clip_alpha(_carbonize(_down(lay_for(draw_hood))), allowed)
    if layer == "aero":
        rx, fx = prof["wheels"][0][0], prof["wheels"][1][0]
        x0, x1 = g["x_min"], g["x_max"]

        def draw_aero(d):
            # side skirt between the arches
            d.rounded_rectangle([(rx + ARCH_R + 2) * S, 159.5 * S, (fx - ARCH_R - 1) * S, 170 * S], radius=int(2.4 * S), fill=(16, 20, 27, 255))
            d.line(_sp([(rx + ARCH_R + 5, 160.8), (fx - ARCH_R - 4, 160.8)]), fill=(150, 164, 184, 190), width=int(1.1 * S))
            d.line(_sp([(rx + ARCH_R + 4, 168.8), (fx - ARCH_R - 3, 168.8)]), fill=(4, 6, 10, 235), width=int(1.5 * S))
            # front splitter
            d.polygon(_sp([(x1 - 27, 160), (x1 + 4, 157), (x1 + 6, 162), (x1 - 8, 170), (x1 - 25, 169)]), fill=(16, 20, 27, 255))
            d.line(_sp([(x1 - 26, 160.2), (x1 + 3.5, 157.2)]), fill=(160, 174, 194, 200), width=int(1.2 * S))
            # rear diffuser
            d.polygon(_sp([(x0 - 3, 152), (x0 + 36, 158), (x0 + 36, 170), (x0 - 3, 169.5), (x0 - 6, 160)]), fill=(16, 20, 27, 255))
            for k in range(4):
                d.line(_sp([(x0 + 2 + k * 8, 156), (x0 + 2 + k * 8, 169.2)]), fill=(70, 82, 100, 190), width=int(1.3 * S))
            d.line(_sp([(x0 - 3, 152.4), (x0 + 36, 158.2)]), fill=(150, 164, 184, 190), width=int(1.1 * S))
            # front canard
            d.polygon(_sp([(x1 - 36, 118), (x1 - 17, 122), (x1 - 19, 127), (x1 - 38, 122)]), fill=(18, 22, 30, 255))
            d.line(_sp([(x1 - 36, 118.4), (x1 - 17, 122.2)]), fill=(160, 174, 194, 190), width=int(1.0 * S))
        return _carbonize(_down(lay_for(draw_aero)))
    if layer == "wing":
        w = prof["wing"]
        x0, x1, wy, deck = w["x0"], w["x1"], w["y"], w["deck"]
        kind = w.get("type", "gt")
        if kind == "roof":
            # hatch roof spoiler lip (extends the roofline rearwards)
            def draw_roof(d):
                poly = [(x0 - 2, wy + 14), (x0 + 4, wy + 5), (x0 + 24, wy), (x1 + 4, wy + 6), (x1 - 2, wy + 13), (x0 + 24, wy + 11)]
                d.polygon(_sp(poly), fill=(18, 22, 30, 255))
                d.line(_sp([(x0 + 4, wy + 5), (x0 + 24, wy), (x1 + 4, wy + 6)]), fill=(150, 164, 184, 210), width=int(1.3 * S))
                d.line(_sp([(x0 - 2, wy + 14), (x0 + 24, wy + 11), (x1 - 2, wy + 13)]), fill=(4, 6, 10, 240), width=int(1.6 * S))
                d.line(_sp([(x0 + 10, wy + 8), (x1 - 8, wy + 8)]), fill=tuple(int(v) for v in base * 0.9) + (190,), width=int(1.2 * S))
            return _carbonize(_down(lay_for(draw_roof)))
        if kind == "ducktail":
            # body-colored ducktail spoiler lip on the rear deck
            def draw_duck(d):
                poly = [(x0 + 2, 99), (x0 + 6, 91), (x0 + 28, 86), (x0 + 46, 88), (x0 + 44, 94), (x0 + 26, 95), (x0 + 10, 103), (x0 + 2, 104)]
                fill = tuple(int(v) for v in (base * 0.9)) + (255,)
                d.polygon(_sp(poly), fill=fill)
                d.line(_sp([(x0 + 6, 91), (x0 + 28, 86), (x0 + 46, 88)]), fill=tuple(int(v) for v in base + (255 - base) * 0.55) + (255,), width=int(1.5 * S))
                d.line(_sp([(x0 + 2, 99), (x0 + 10, 103), (x0 + 26, 95), (x0 + 44, 94)]), fill=(8, 10, 16, 225), width=int(1.7 * S))
                d.line(_sp([(x0 + 10, 94), (x0 + 38, 91)]), fill=(255, 250, 240, 86), width=int(1.2 * S))
            cx = _down(lay_for(draw_duck))
            return _clip_alpha(cx, np.ones((H, W)))

        def draw_gt(d):
            for sx in (x0 + 28, x1 - 26):
                d.line(_sp([(sx, wy + 7), (sx + 4, deck + 6)]), fill=(15, 19, 25, 255), width=int(4.0 * S))
                d.line(_sp([(sx + 1.2, wy + 7), (sx + 4.8, deck + 5)]), fill=(120, 136, 156, 190), width=int(1.0 * S))
            plane = [(x0, wy + 5), (x0 + 16, wy + 1), (x1, wy - 4), (x1 + 14, wy - 1), (x1 + 8, wy + 5), (x0 + 10, wy + 10)]
            d.polygon(_sp(plane), fill=(18, 22, 30, 255))
            d.line(_sp(plane[:4]), fill=(190, 204, 222, 220), width=int(1.5 * S))
            d.line(_sp([(x0 + 10, wy + 9.4), (x1 + 8, wy + 4.6)]), fill=(4, 6, 10, 240), width=int(1.6 * S))
            ep = [(x0 - 5, wy - 1), (x0 + 5, wy - 3), (x0 + 10, wy + 11), (x0 - 2, wy + 13)]
            d.polygon(_sp(ep), fill=tuple(int(v) for v in base) + (255,))
            d.line(_sp([(x0 - 5, wy - 1), (x0 + 5, wy - 3)]), fill=tuple(int(v) for v in (base + (255 - base) * 0.55)) + (255,), width=int(1.0 * S))
            d.line(_sp([(x0 - 2, wy + 13), (x0 + 10.6, wy + 11.6)]), fill=(8, 10, 16, 235), width=int(1.1 * S))
        return _carbonize(_down(lay_for(draw_gt)))
    return None


def lay_for(draw_fn):
    lay = _layer()
    draw_fn(ImageDraw.Draw(lay, "RGBA"))
    return lay


# ------------------------------------------------------------------ grime
def render_grime(car_id, seed=1234):
    """Dust, mud splashes and scratches overlay (subtle, lower-body weighted)."""
    prof = PROFILES[car_id]
    g = _geom(prof)
    allowed = np.clip(g["cut"] - g["glass_m"], 0, 1)
    rnd = random.Random(seed + (zlib.crc32(car_id.encode("utf-8")) & 0xFFFF))
    yy, xx = np.mgrid[0:H, 0:W]
    top_y = g["top_y"]
    ty = np.nan_to_num(top_y[None, :], nan=90.0)
    band = np.clip((yy - (ty + 62.0)) / 44.0, 0, 1)
    noise = np.array([rnd.random() for _ in range(H * W)]).reshape(H, W)
    noise = (noise * 0.55 + 0.45 * ((xx + yy) % 2 * 0.5 + 0.25))
    dirt = band * (0.28 + 0.34 * noise)
    for wx, wy in prof["wheels"]:
        dd = np.sqrt((xx - wx) ** 2 + (yy - wy) ** 2)
        dirt += np.clip(1 - (dd - ARCH_R) / 34.0, 0, 1) * 0.28
    alpha = np.clip(dirt * allowed, 0, 0.62)
    rgb = np.zeros((H, W, 3))
    rgb[:, :, 0] = 92
    rgb[:, :, 1] = 72
    rgb[:, :, 2] = 52
    arr = np.dstack([rgb, alpha * 255.0])
    img = Image.fromarray(arr.astype(np.uint8), "RGBA")
    d = ImageDraw.Draw(img, "RGBA")
    # scratches / chips
    for _ in range(12):
        x = rnd.randint(int(g["x_min"]) + 30, int(g["x_max"]) - 40)
        y = rnd.randint(70, 150)
        if allowed[y, x] > 0.5:
            ln = rnd.randint(4, 14)
            d.line([(x, y), (x + ln, y + rnd.choice([-1, 0, 1]))], fill=(224, 216, 200, rnd.randint(26, 56)))
    for _ in range(10):
        x = rnd.randint(int(g["x_min"]) + 24, int(g["x_max"]) - 30)
        y = rnd.randint(76, 148)
        if allowed[y, x] > 0.5:
            d.rectangle([x, y, x + rnd.randint(1, 3), y + 1], fill=(30, 28, 28, 92))
    return _clip_alpha(img, allowed)


# ------------------------------------------------------------------ wheels
def render_wheel(sport=False, seed=7):
    s = WHEEL_SIZE * SS
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    c = s / 2.0

    def E(r, fill=None, outline=None, width=1):
        d.ellipse([c - r, c - r, c + r, c + r], fill=fill, outline=outline, width=width)
    R = WHEEL_R
    E(R * SS, fill=(17, 18, 22, 255))
    E((R - 1.3) * SS, fill=(27, 29, 35, 255))
    for i in range(36):
        a = i * math.tau / 36
        d.line([(c + math.cos(a) * (R - 1.0) * SS, c + math.sin(a) * (R - 1.0) * SS),
                (c + math.cos(a + 0.035) * (R - 4.2) * SS, c + math.sin(a + 0.035) * (R - 4.2) * SS)],
               fill=(10, 11, 14, 255), width=int(1.6 * SS))
    E((R - 5.2) * SS, outline=(58, 63, 74, 255), width=int(1.0 * SS))
    d.arc([c - (R - 0.8) * SS, c - (R - 0.8) * SS, c + (R - 0.8) * SS, c + (R - 0.8) * SS], 195, 300, fill=(96, 104, 118, 235), width=int(2.0 * SS))
    d.arc([c - (R - 2.6) * SS, c - (R - 2.6) * SS, c + (R - 2.6) * SS, c + (R - 2.6) * SS], 212, 268, fill=(58, 64, 76, 200), width=int(1.6 * SS))
    d.arc([c - (R - 0.8) * SS, c - (R - 0.8) * SS, c + (R - 0.8) * SS, c + (R - 0.8) * SS], 20, 160, fill=(5, 6, 9, 255), width=int(2.6 * SS))
    # brake disc + caliper
    E(21.5 * SS, fill=(66, 72, 82, 255))
    E(20.2 * SS, fill=(92, 99, 110, 255))
    E(13.5 * SS, fill=(36, 40, 48, 255))
    for k in range(10):
        a = k * math.tau / 10 + 0.3
        px_, py_ = c + math.cos(a) * 16.6 * SS, c + math.sin(a) * 16.6 * SS
        d.ellipse([px_ - 1.2 * SS, py_ - 1.2 * SS, px_ + 1.2 * SS, py_ + 1.2 * SS], fill=(30, 34, 40, 255))
    d.arc([c - 21.5 * SS, c - 21.5 * SS, c + 21.5 * SS, c + 21.5 * SS], 196, 252, fill=(240, 116, 32, 255), width=int(5.2 * SS))
    d.arc([c - 21.5 * SS, c - 21.5 * SS, c + 21.5 * SS, c + 21.5 * SS], 200, 246, fill=(255, 176, 92, 235), width=int(1.6 * SS))
    # rim
    rim_r = 27.5 if not sport else 29.5
    E((rim_r + 1.6) * SS, fill=(8, 10, 14, 255))
    E(rim_r * SS, fill=(22, 26, 33, 255))
    E((rim_r - 2.4) * SS, fill=(12, 15, 20, 255))
    d.arc([c - (rim_r + 0.6) * SS, c - (rim_r + 0.6) * SS, c + (rim_r + 0.6) * SS, c + (rim_r + 0.6) * SS], 198, 318, fill=(232, 240, 246, 240), width=int(1.7 * SS))
    d.arc([c - (rim_r + 0.6) * SS, c - (rim_r + 0.6) * SS, c + (rim_r + 0.6) * SS, c + (rim_r + 0.6) * SS], 20, 160, fill=(88, 98, 114, 220), width=int(1.5 * SS))
    r_out = rim_r - 2.2
    r_in = 7.0
    if sport:
        spokes = 7
        base, hi, lo = (176, 186, 198, 255), (246, 251, 255, 255), (80, 90, 104, 255)
        for k in range(spokes):
            a = k * math.tau / spokes + 0.22
            for sgn in (-1, 1):
                aa = a + sgn * 0.13
                w0 = 0.045
                pts = [(c + math.cos(aa - w0) * r_in * SS, c + math.sin(aa - w0) * r_in * SS),
                       (c + math.cos(aa - w0 * 0.7) * r_out * SS, c + math.sin(aa - w0 * 0.7) * r_out * SS),
                       (c + math.cos(aa + w0 * 0.7) * r_out * SS, c + math.sin(aa + w0 * 0.7) * r_out * SS),
                       (c + math.cos(aa + w0) * r_in * SS, c + math.sin(aa + w0) * r_in * SS)]
                d.polygon(pts, fill=base)
                d.line([pts[0], pts[1]], fill=hi, width=int(1.3 * SS))
                d.line([pts[3], pts[2]], fill=lo, width=int(1.1 * SS))
    else:
        spokes = 5
        base, hi, lo = (192, 200, 208, 255), (250, 253, 255, 255), (96, 105, 116, 255)
        for k in range(spokes):
            a = k * math.tau / spokes + 0.32
            w0 = 0.10
            pts = [(c + math.cos(a - w0) * r_in * SS, c + math.sin(a - w0) * r_in * SS),
                   (c + math.cos(a - w0 * 0.55) * r_out * SS, c + math.sin(a - w0 * 0.55) * r_out * SS),
                   (c + math.cos(a + w0 * 0.55) * r_out * SS, c + math.sin(a + w0 * 0.55) * r_out * SS),
                   (c + math.cos(a + w0) * r_in * SS, c + math.sin(a + w0) * r_in * SS)]
            d.polygon(pts, fill=base)
            d.line([pts[0], pts[1]], fill=hi, width=int(1.5 * SS))
            d.line([pts[3], pts[2]], fill=lo, width=int(1.2 * SS))
    # hub
    E(9.2 * SS, fill=(30, 34, 42, 255))
    E(8.0 * SS, fill=(70, 78, 90, 255))
    E(5.4 * SS, fill=(base[0], base[1], base[2], 255) if not sport else (214, 222, 230, 255))
    E(2.6 * SS, fill=(18, 21, 27, 255))
    for k in range(5):
        a = k * math.tau / 5 + 0.6
        px_, py_ = c + math.cos(a) * 6.6 * SS, c + math.sin(a) * 6.6 * SS
        d.ellipse([px_ - 0.9 * SS, py_ - 0.9 * SS, px_ + 0.9 * SS, py_ + 0.9 * SS], fill=(12, 14, 19, 255))
    return img.resize((WHEEL_SIZE, WHEEL_SIZE), Image.LANCZOS)


# ------------------------------------------------------------------ composite helper
def _shadow_sprite():
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    for grow, a in [(10, 60), (4, 80), (0, 110)]:
        sd.ellipse([28 - grow, 176 - grow * 0.2, 454 + grow, 190 + grow * 0.3], fill=(0, 0, 0, a))
    return sh.filter(ImageFilter.GaussianBlur(3))


def render_car_composite(car_id, paint_id, overlays=(), sport_wheels=False, grime=None, scale=1):
    """Convenience composite for previews: shadow + wheels + body (+grime) in sprite space."""
    prof = PROFILES[car_id]
    comp = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    comp.alpha_composite(_shadow_sprite())
    wheel = render_wheel(sport=sport_wheels, seed=7)
    for wx, wy in prof["wheels"]:
        comp.alpha_composite(wheel, (wx - WHEEL_SIZE // 2, wy - WHEEL_SIZE // 2))
    comp.alpha_composite(render_body(car_id, paint_id, overlays))
    if grime is not None and grime > 0.0:
        g = render_grime(car_id)
        ga = np.asarray(g).astype(float)
        ga[:, :, 3] *= max(0.0, min(1.0, grime))
        comp.alpha_composite(Image.fromarray(np.clip(ga, 0, 255).astype(np.uint8), "RGBA"))
    if scale != 1:
        comp = comp.resize((W * scale, H * scale), Image.LANCZOS)
    return comp
