"""Atmospheric pixel-art backgrounds: garage workshop, dusk drag strip layers, gantry."""
from __future__ import annotations
import math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from .lib.pixel import rgb, rgba, mix, clamp, lerp, bayer, vgrad, save_png

W, H = 960, 540


def glow_layer(size, cx, cy, rx, ry, color, max_alpha):
    w, h = size
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    d = np.sqrt(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2)
    a = np.clip(1.0 - d, 0.0, 1.0) ** 2.2 * max_alpha
    arr = np.zeros((h, w, 4), dtype=np.uint8)
    arr[..., 0], arr[..., 1], arr[..., 2] = rgb(color)
    arr[..., 3] = np.clip(a, 0, 255).astype(np.uint8)
    return Image.fromarray(arr, "RGBA")


def vignette(img, strength=0.55, power=1.4):
    arr = np.asarray(img).astype(np.float32)
    h, w = arr.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    nx = (xx - w / 2) / (w / 2)
    ny = (yy - h / 2) / (h / 2)
    v = 1.0 - strength * np.clip((nx * nx + ny * ny) - 0.30, 0.0, 1.0) ** power
    arr[..., :3] *= v[..., None]
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")


def _wall_bricks(d, rnd, x0, y0, x1, y1, palette, mortar, bw=34, bh=14):
    d.rectangle([x0, y0, x1, y1], fill=mortar)
    row = 0
    y = y0
    while y < y1:
        off = (bw // 2) if (row % 2) else 0
        x = x0 - off
        while x < x1:
            c = rnd.choice(palette)
            bx0 = max(x0, x + 1)
            bx1 = min(x1, x + bw - 1)
            if bx1 > bx0:
                d.rectangle([bx0, y + 1, bx1, min(y1, y + bh - 1)], fill=c)
                if rnd.random() < 0.35:
                    d.line([(bx0, y + 1), (bx1, y + 1)], fill=mix(c, "#ffffff", 0.08) + (90,))
                if rnd.random() < 0.18:
                    d.line([(bx0, min(y1, y + bh - 2)), (bx1, min(y1, y + bh - 2))], fill=(0, 0, 0, 90))
            x += bw
        y += bh
        row += 1


def make_garage(path):
    rnd = random.Random(7717)
    img = Image.new("RGBA", (W, H), rgba("#0b0e14"))
    d = ImageDraw.Draw(img, "RGBA")

    # ---------------- back wall bricks
    _wall_bricks(d, rnd, 0, 0, W, 352, ["#1a2029", "#1d2430", "#171c25", "#202834", "#1b222c"], "#0c1016")
    # wall gradient: darker ceiling / warmer near door
    grad = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(grad, "RGBA")
    for y in range(0, 352):
        a = int(140 * (1 - y / 352.0) + 20)
        gd.line([(0, y), (W, y)], fill=(4, 6, 10, a))
    img.alpha_composite(grad)
    img.alpha_composite(glow_layer((W, H), 290, 250, 420, 260, "#ff9540", 46))

    # ---------------- open garage door: dusk skyline
    dx0, dy0, dx1, dy1 = 66, 28, 520, 352
    sky = vgrad((dx1 - dx0, dy1 - dy0), "#231a45", "#f2a04a", steps=9, dither=True)
    mid = Image.new("RGBA", sky.size, (0, 0, 0, 0))
    md = ImageDraw.Draw(mid, "RGBA")
    # stars in the upper sky
    srnd = random.Random(42)
    for _ in range(60):
        sx, sy = srnd.randint(0, sky.width - 1), srnd.randint(0, int(sky.height * 0.42))
        md.point((sx, sy), fill=(255, 240, 210, srnd.randint(80, 200)))
    # sunset clouds
    for _ in range(16):
        cx, cy = srnd.randint(0, sky.width), srnd.randint(int(sky.height * 0.25), int(sky.height * 0.70))
        cw, ch = srnd.randint(50, 150), srnd.randint(4, 12)
        col = mix("#5a2a5e", "#e8754a", (cy / sky.height))
        md.ellipse([cx - cw, cy - ch, cx + cw, cy + ch], fill=rgb(col) + (110,))
    sky.alpha_composite(mid)
    img.alpha_composite(sky, (dx0, dy0))
    # sun
    img.alpha_composite(glow_layer((W, H), 432, 312, 130, 110, "#ffd68e", 150))
    d.ellipse([432 - 24, 318 - 24, 432 + 24, 318 + 24], fill="#ffe3a3")
    d.ellipse([432 - 18, 318 - 20, 432 + 16, 318 + 16], fill="#fff2c8")
    # far skyline inside the door
    bx = dx0 + 4
    while bx < dx1 - 8:
        bw = rnd.randint(14, 34)
        bh = rnd.randint(16, 76)
        base_y = dy1 - 16
        top = base_y - bh
        d.rectangle([bx, top, min(dx1 - 2, bx + bw), base_y], fill=rnd.choice(["#2a2145", "#33274f", "#241d3c"]))
        for wy in range(top + 5, base_y - 6, 7):
            for wx in range(bx + 4, min(dx1 - 4, bx + bw - 2), 6):
                if rnd.random() < 0.34:
                    d.point((wx, wy), fill=rnd.choice(["#ffd27d", "#ffb05c", "#f6e3b0", "#7fe4d6"]))
        if rnd.random() < 0.25:
            d.line([(bx + bw // 2, top), (bx + bw // 2, top - rnd.randint(6, 16))], fill="#1e1830", width=2)
        bx += bw + rnd.randint(2, 8)
    # horizon haze + utility poles in doorway
    d.rectangle([dx0, dy1 - 26, dx1, dy1], fill=(240, 150, 70, 60))
    for px_ in (170, 370):
        d.line([(px_, dy1 - 92), (px_, dy1)], fill="#1b1630", width=3)
        d.line([(px_ - 18, dy1 - 80), (px_ + 18, dy1 - 80)], fill="#1b1630", width=2)
        d.line([(px_ - 12, dy1 - 88), (px_ + 12, dy1 - 88)], fill="#1b1630", width=2)
    d.line([(166, dy1 - 84), (300, dy1 - 72)], fill="#141126", width=1)
    d.line([(300, dy1 - 72), (374, dy1 - 84)], fill="#141126", width=1)

    # roll-up shutter (half lowered) + frame
    sh_y1 = 100
    for y in range(dy0 - 6, sh_y1, 7):
        d.rectangle([dx0 - 4, y, dx1 + 4, y + 6], fill="#2f3743")
        d.line([(dx0 - 4, y), (dx1 + 4, y)], fill="#4a5666", width=1)
        d.line([(dx0 - 4, y + 6), (dx1 + 4, y + 6)], fill="#181d25", width=1)
    d.rectangle([dx0 - 4, sh_y1 - 4, dx1 + 4, sh_y1 + 4], fill="#1c222b", outline="#5b6879")
    d.rectangle([dx0 + 150, sh_y1 + 1, dx1 - 150, sh_y1 + 2], fill="#77859a")
    # side rails and door frame
    for rx in (dx0 - 14, dx1 + 2):
        d.rectangle([rx, 14, rx + 12, dy1 + 4], fill="#343d4a")
        d.line([(rx + 2, 16), (rx + 2, dy1)], fill="#637082", width=1)
        d.line([(rx + 11, 16), (rx + 11, dy1)], fill="#161b23", width=2)
        for by in range(30, dy1, 44):
            d.rectangle([rx + 4, by, rx + 7, by + 3], fill="#0d1117")
    d.rectangle([dx0 - 18, 8, dx1 + 18, 22], fill="#232a35", outline="#4a5667")
    d.line([(dx0 - 16, 10), (dx1 + 16, 10)], fill="#657387", width=1)
    # hazard chevrons at door base
    for i, hx in enumerate(range(dx0, dx1, 28)):
        col = "#d9a12e" if i % 2 == 0 else "#15181e"
        d.polygon([(hx, dy1 - 6), (hx + 14, dy1 - 6), (hx + 22, dy1), (hx + 8, dy1)], fill=col)
    # warm rim light on frame
    d.line([(dx1 + 14, dy1 - 250), (dx1 + 14, dy1)], fill=(255, 160, 80, 40), width=3)

    # ---------------- floor
    floor = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    fd = ImageDraw.Draw(floor, "RGBA")
    for y in range(352, H):
        t = (y - 352) / (H - 352.0)
        c = mix("#1c2028", "#0b0d12", t ** 0.8)
        fd.line([(0, y), (W, y)], fill=rgb(c) + (255,))
    # perspective seams
    vp = (470, 318)
    for i in range(-8, 20):
        x_bottom = vp[0] + (i - 4) * 130
        fd.line([vp, (x_bottom, H)], fill=(8, 10, 14, 80), width=1)
    for y in (372, 398, 432, 474, 516):
        fd.line([(0, y), (W, y)], fill=(8, 10, 14, 110), width=1)
        fd.line([(0, y + 1), (W, y + 1)], fill=(70, 78, 92, 26), width=1)
    # concrete speckle
    for _ in range(1400):
        x, y = rnd.randint(0, W - 1), rnd.randint(352, H - 1)
        fd.point((x, y), fill=(170, 180, 195, rnd.randint(8, 26)))
    # oil stains
    for (ox, oy, ow, oh) in [(600, 470, 90, 22), (360, 500, 120, 26), (840, 430, 60, 16)]:
        fd.ellipse([ox - ow, oy - oh, ox + ow, oy + oh], fill=(4, 6, 9, 110))
        fd.ellipse([ox - ow + 18, oy - oh + 6, ox + ow - 12, oy + oh - 6], fill=(30, 32, 40, 70))
    # sunset light spill from the door
    fd.polygon([(dx0, dy1), (dx1, dy1), (dx1 + 190, H), (dx0 - 120, H)], fill=(255, 150, 70, 22))
    fd.polygon([(dx0 + 70, dy1), (dx1 - 60, dy1), (dx1 + 40, H), (dx0 + 10, H)], fill=(255, 176, 96, 18))
    # reflected sun streak on the floor
    for i in range(46):
        y = 356 + i * 4
        wdt = 16 + i * 3
        cx = 430 - i * 0.8
        fd.line([(cx - wdt, y), (cx + wdt, y)], fill=(255, 170, 90, 16 if i % 2 else 28))
    # yellow car-bay parking lines
    fd.line([(40, 500), (520, 500)], fill=(214, 168, 58, 110), width=3)
    fd.line([(40, 497), (520, 497)], fill=(255, 230, 150, 40), width=1)
    img.alpha_composite(floor)
    # warm pool of light where the car sits
    img.alpha_composite(glow_layer((W, H), 280, 410, 360, 130, "#ffb060", 34))

    # ---------------- right wall: pegboard, tools, shelves
    px0, py0, px1, py1 = 626, 58, 936, 242
    d.rectangle([px0 - 4, py0 - 4, px1 + 4, py1 + 4], fill="#2c3440", outline="#11151b")
    d.rectangle([px0, py0, px1, py1], fill="#202731")
    d.line([(px0, py0), (px1, py0)], fill="#4d5a6c", width=2)
    for gy in range(py0 + 8, py1, 9):
        for gx in range(px0 + 8, px1, 9):
            d.point((gx, gy), fill=(8, 11, 15, 180))
    # wrench
    def wrench(x, y, ln, vertical=False):
        if vertical:
            d.line([(x, y), (x, y + ln)], fill="#aeb8c2", width=5)
            d.line([(x - 1, y + 2), (x - 1, y + ln - 2)], fill="#eef4f8", width=1)
            d.ellipse([x - 7, y - 6, x + 7, y + 8], fill="#96a1ac", outline="#1b2028")
            d.arc([x - 7, y - 6, x + 7, y + 8], 300, 60, fill="#0d1117", width=3)
            d.ellipse([x - 6, y + ln - 7, x + 6, y + ln + 7], fill="#aeb8c2", outline="#1b2028")
            d.arc([x - 6, y + ln - 7, x + 6, y + ln + 7], 120, 240, fill="#0d1117", width=3)
        else:
            d.line([(x, y), (x + ln, y)], fill="#aeb8c2", width=5)
            d.line([(x + 2, y - 1), (x + ln - 2, y - 1)], fill="#eef4f8", width=1)
            d.ellipse([x - 7, y - 7, x + 7, y + 7], fill="#96a1ac", outline="#1b2028")
            d.arc([x - 7, y - 7, x + 7, y + 7], 120, 240, fill="#0d1117", width=3)
            d.ellipse([x + ln - 7, y - 6, x + ln + 7, y + 8], fill="#aeb8c2", outline="#1b2028")
            d.arc([x + ln - 7, y - 6, x + ln + 7, y + 8], 300, 60, fill="#0d1117", width=3)
    wrench(660, 92, 70, vertical=True)
    wrench(690, 100, 54, vertical=False)
    wrench(700, 128, 68, vertical=True)
    wrench(650, 150, 40, vertical=False)
    # hammer
    d.line([(770, 86), (792, 154)], fill="#8a5a34", width=5)
    d.line([(771, 88), (791, 150)], fill="#c08a56", width=1)
    d.polygon([(752, 82), (784, 70), (790, 92), (760, 100)], fill="#9aa6b2", outline="#1b2028")
    d.line([(754, 83), (782, 73)], fill="#eef4f8", width=2)
    # screwdrivers
    for sx, col in [(830, "#e0a03a"), (848, "#c84a3a"), (866, "#3d9c98")]:
        d.line([(sx, 82), (sx, 132)], fill="#cfd8df", width=3)
        d.rectangle([sx - 4, 126, sx + 5, 156], fill=col, outline="#1b2028")
        d.line([(sx - 2, 129), (sx - 2, 152)], fill=(255, 255, 255, 70))
    # saw
    d.polygon([(890, 86), (930, 92), (900, 128)], fill="#8793a0", outline="#1b2028")
    for k in range(6):
        d.polygon([(895 + k * 5, 124 - k * 4), (899 + k * 5, 123 - k * 4), (897 + k * 5, 131 - k * 4)], fill="#4a5563")
    d.rounded_rectangle([884, 78, 902, 96], radius=3, fill="#c05a2e", outline="#1b2028")
    # small shelf + cans/bottles
    d.rectangle([640, 190, 930, 196], fill="#3e4857")
    d.line([(640, 190), (930, 190)], fill="#75839a")
    for bx_ in range(650, 920, 26):
        h = rnd.randint(16, 30)
        col = rnd.choice(["#c55a2e", "#2b7d86", "#b08a3a", "#8d9299", "#7a3a5a"])
        d.rounded_rectangle([bx_, 186 - h, bx_ + 14, 186], radius=3, fill=col, outline="#12161c")
        d.line([(bx_ + 3, 188 - h), (bx_ + 3, 182)], fill=(255, 255, 255, 70))
    # coiled hose
    for r in range(22, 8, -4):
        d.arc([726 - r, 206 - r, 726 + r, 206 + r], 0, 360, fill="#c8962f" if r != 14 else "#1b2028", width=2)

    # ---------------- ceiling pipes, lamps
    d.rectangle([0, 0, W, 10], fill="#0a0c11")
    d.rectangle([0, 10, W, 18], fill="#1a2029")
    d.line([(0, 10), (W, 10)], fill="#2e3744")
    for x_ in range(60, W, 140):
        d.rectangle([x_, 8, x_ + 8, 22], fill="#39424f")
    def lamp(cx, top, cord, shade_w, glow_r):
        d.line([(cx, 0), (cx, top + cord)], fill="#0a0c10", width=2)
        d.polygon([(cx - shade_w * 0.35, top + cord), (cx + shade_w * 0.35, top + cord), (cx + shade_w * 0.5, top + cord + 26), (cx - shade_w * 0.5, top + cord + 26)], fill="#222a35", outline="#0b0e13")
        d.line([(cx - shade_w * 0.3, top + cord + 2), (cx - shade_w * 0.42, top + cord + 24)], fill="#4a5768", width=2)
        d.rectangle([cx - shade_w * 0.5, top + cord + 24, cx + shade_w * 0.5, top + cord + 29], fill="#11151c")
        d.rectangle([cx - shade_w * 0.32, top + cord + 26, cx + shade_w * 0.32, top + cord + 31], fill="#ffe4a8")
    lamp(300, 26, 14, 120, 150)
    lamp(690, 20, 10, 96, 120)
    img.alpha_composite(glow_layer((W, H), 300, 84, 190, 150, "#ffd08a", 70))
    img.alpha_composite(glow_layer((W, H), 690, 64, 150, 120, "#ffcf8a", 50))
    # volumetric cones
    cone = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    cd = ImageDraw.Draw(cone, "RGBA")
    cd.polygon([(262, 86), (338, 86), (520, 470), (80, 470)], fill=(255, 196, 120, 12))
    cd.polygon([(654, 66), (726, 66), (880, 420), (520, 420)], fill=(255, 196, 120, 9))
    img.alpha_composite(cone)

    # ---------------- right floor props: tire stack, tool chest, jack
    # tire stack
    for i, ty in enumerate([452, 428, 404]):
        d.ellipse([556, ty - 20, 648, ty + 18], fill="#14161b", outline="#07080b")
        d.ellipse([576, ty - 12, 628, ty + 8], fill="#20242b", outline="#3b4350")
        d.arc([556, ty - 20, 648, ty + 18], 190, 320, fill="#4e5561", width=2)
        d.arc([556, ty - 20, 648, ty + 18], 20, 150, fill="#06070a", width=2)
    d.arc([556, 386, 648, 426], 200, 300, fill="#c8872c", width=2)
    # red tool chest
    cx0, cy0, cx1, cy1 = 774, 372, 916, 502
    d.rectangle([cx0 + 6, cy1 - 4, cx1 + 6, cy1 + 4], fill=(0, 0, 0, 110))
    d.rectangle([cx0, cy0, cx1, cy1], fill="#8f2a24", outline="#1a0d0c")
    d.rectangle([cx0, cy0, cx1, cy0 + 12], fill="#b53a30")
    d.line([(cx0, cy0), (cx1, cy0)], fill="#e0705e", width=2)
    d.line([(cx0, cy0 + 1), (cx0 + 80, cy0 + 1)], fill="#ffb09e", width=1)
    for i in range(5):
        dy = cy0 + 24 + i * 21
        d.rectangle([cx0 + 6, dy, cx1 - 6, dy + 16], fill="#a6322b", outline="#3c1110")
        d.line([(cx0 + 8, dy + 1), (cx1 - 8, dy + 1)], fill="#d85c4c")
        d.rectangle([cx0 + 42, dy + 6, cx1 - 42, dy + 9], fill="#cfd6dd", outline="#20252c")
        d.line([(cx0 + 44, dy + 6), (cx1 - 44, dy + 6)], fill="#ffffff")
    d.rectangle([cx0 + 10, cy0 - 14, cx1 - 10, cy0], fill="#6e201c", outline="#1a0d0c")
    d.line([(cx0 + 12, cy0 - 13), (cx1 - 12, cy0 - 13)], fill="#c24e40")
    # floor jack
    d.line([(684, 494), (744, 480)], fill="#3a4350", width=6)
    d.line([(686, 492), (742, 479)], fill="#7e8b9c", width=1)
    d.ellipse([674, 486, 700, 506], fill="#15181d", outline="#4d5867")
    d.ellipse([736, 476, 756, 492], fill="#15181d", outline="#4d5867")
    d.rectangle([698, 470, 720, 486], fill="#b23a2d", outline="#24100e")
    d.line([(718, 472), (736, 436)], fill="#909ba8", width=3)
    # oil bottle
    d.rounded_rectangle([748, 476, 766, 504], radius=3, fill="#2a7f88", outline="#0e1c1f")
    d.rectangle([753, 466, 761, 478], fill="#d9c06a")
    d.line([(751, 480), (751, 500)], fill=(255, 255, 255, 70))
    # cable on wall
    d.arc([880, 260, 980, 350], 90, 250, fill="#0c0f14", width=3)
    d.arc([600, 250, 660, 330], 180, 360, fill="#0d1015", width=2)

    # wall sign plate "service" as abstract neon wrench/bars (no text)
    sign = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sign, "RGBA")
    sd.rectangle([560, 56, 612, 62], fill=(255, 180, 70, 230))
    sd.rectangle([560, 68, 596, 72], fill=(90, 220, 215, 210))
    sd.rectangle([560, 78, 604, 82], fill=(255, 120, 70, 200))
    img.alpha_composite(glow_layer((W, H), 586, 70, 46, 34, "#ffb35a", 90))
    img.alpha_composite(sign)

    # ---------------- final grading
    img = vignette(img, 0.55)
    # dust motes / warm specks
    arr = np.asarray(img).astype(np.uint8).copy()
    img = Image.fromarray(arr, "RGBA")
    d2 = ImageDraw.Draw(img, "RGBA")
    for _ in range(70):
        x, y = rnd.randint(40, 620), rnd.randint(40, 420)
        d2.point((x, y), fill=(255, 226, 176, rnd.randint(18, 70)))
    save_png(img, path)
    return img


# ------------------------------------------------------------------ track layers
def _wrap(draw_fn, W_):
    """Call draw_fn(dx) for dx in (-W, 0, W) so shapes tile across the edge."""
    for dx in (-W_, 0, W_):
        draw_fn(dx)


def make_track(out_dir, save_fn=save_png):
    import os
    os.makedirs(out_dir, exist_ok=True)
    # ---- sky
    sky = vgrad((W, H), "#080c22", "#f6a052", steps=16, dither=True)
    arr = np.asarray(sky).astype(np.uint8).copy()
    # remap vertical stops for a sunset: dark top, purple mid, orange horizon
    stops = [(0.0, "#080c22"), (0.28, "#171a44"), (0.48, "#3b2558"), (0.63, "#7c325a"), (0.74, "#cf5b46"), (0.82, "#f39a4e"), (0.90, "#ffc46a"), (1.0, "#ffd98a")]
    b = np.array(sky)
    for y in range(H):
        t = y / (H - 1)
        for i in range(len(stops) - 1):
            t0, c0 = stops[i]
            t1, c1 = stops[i + 1]
            if t <= t1:
                f = (t - t0) / max(1e-6, t1 - t0)
                col = mix(c0, c1, clamp(f, 0, 1))
                break
        else:
            col = rgb(stops[-1][1])
        for x in range(W):
            # bayer dithering between two vertical stops
            f2 = clamp((t - t0) / max(1e-6, t1 - t0), 0, 1)
            c = col
            if 0.03 < f2 < 0.97:
                c = mix(c0, c1, clamp(f2 + (bayer(x, y) - 0.5) * 0.16, 0, 1))
            b[y, x, 0], b[y, x, 1], b[y, x, 2] = rgb(c)
    sky = Image.fromarray(b, "RGBA")
    d = ImageDraw.Draw(sky, "RGBA")
    rnd = random.Random(9001)
    # stars
    for _ in range(170):
        x, y = rnd.randint(0, W - 1), rnd.randint(0, 190)
        a = rnd.randint(70, 220)
        d.point((x, y), fill=(255, 240, 215, a))
        if a > 190 and rnd.random() < 0.3:
            d.point((x + 1, y), fill=(255, 240, 215, 110)); d.point((x - 1, y), fill=(255, 240, 215, 110))
    # sun
    sky.alpha_composite(glow_layer((W, H), 742, 386, 250, 170, "#ffd083", 150))
    d = ImageDraw.Draw(sky, "RGBA")
    d.ellipse([742 - 58, 386 - 58, 742 + 58, 386 + 58], fill="#ffd88c")
    d.ellipse([742 - 46, 386 - 50, 742 + 46, 386 + 46], fill="#fff0bd")
    # sun stripes
    for k in range(4):
        yy = 398 + k * 12
        d.rectangle([742 - 60, yy, 742 + 60, yy + 4], fill=(240, 126, 74, 200))
    # clouds
    for _ in range(22):
        cx, cy = rnd.randint(-40, W + 40), rnd.randint(150, 350)
        cw, ch = rnd.randint(70, 190), rnd.randint(5, 14)
        col = mix("#51306a", "#f08c55", (cy - 150) / 220.0)
        d.ellipse([cx - cw, cy - ch, cx + cw, cy + ch], fill=rgb(col) + (90,))
        d.ellipse([cx - cw * 0.6, cy - ch * 1.6, cx + cw * 0.5, cy - ch * 0.2], fill=mix(col, "#ffc98a", 0.35) + (80,))
    # distant sea/haze band
    d.rectangle([0, 398, W, 450], fill=(255, 165, 100, 22))
    save_fn(sky, os.path.join(out_dir, "bg_sky.png"))

    # ---- far skyline (tileable)
    far = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    fd = ImageDraw.Draw(far, "RGBA")
    frnd = random.Random(101)
    buildings = []
    x = 0
    while x < W:
        bw = frnd.randint(26, 60)
        bh = frnd.randint(40, 150)
        buildings.append((x, bw, bh, frnd.random()))
        x += bw + frnd.randint(2, 16)
    for (bx, bw, bh, rv) in buildings:
        for dx in (-W, 0, W):
            top = 400 - bh
            col = "#2d2749" if rv > 0.5 else "#262140"
            fd.rectangle([bx + dx, top, bx + bw + dx, 410], fill=col)
            fd.line([(bx + dx, top), (bx + bw + dx, top)], fill="#47406c", width=1)
            if rv > 0.72:
                fd.line([(bx + dx + bw // 2, top), (bx + dx + bw // 2, top - frnd.randint(10, 34))], fill="#1d1935", width=2)
                fd.point((bx + dx + bw // 2, top - frnd.randint(10, 20)), fill="#ff7a5a")
            # windows
            wr = random.Random(int(bx * 13 + 7))
            for wy in range(top + 8, 400, 9):
                for wx in range(bx + dx + 4, bx + dx + bw - 3, 7):
                    if wr.random() < 0.30:
                        c = wr.choice(["#ffd27d", "#ffb35c", "#f6e1a8", "#7fe1da"])
                        fd.rectangle([wx, wy, wx + 2, wy + 2], fill=rgb(c) + (wr.randint(130, 230),))
    save_fn(far, os.path.join(out_dir, "bg_far.png"))

    # ---- mid buildings, water tower, neon
    mid = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    md = ImageDraw.Draw(mid, "RGBA")
    mrnd = random.Random(202)
    mid_b = []
    x = 0
    while x < W:
        bw = mrnd.randint(70, 140)
        bh = mrnd.randint(60, 170)
        mid_b.append((x, bw, bh, mrnd.random(), mrnd.random()))
        x += bw + mrnd.randint(8, 46)
    for (bx, bw, bh, rv, rv2) in mid_b:
        for dx in (-W, 0, W):
            top = 414 - bh
            fd2 = md
            col = "#171a2c" if rv > 0.5 else "#1c2035"
            fd2.rectangle([bx + dx, top, bx + bw + dx, 430], fill=col)
            fd2.rectangle([bx + dx, top, bx + bw + dx, top + 5], fill="#2b3049")
            fd2.line([(bx + dx, top), (bx + bw + dx, top)], fill="#3d4363", width=1)
            # roof details
            if rv2 > 0.5:
                fd2.rectangle([bx + dx + 14, top - 14, bx + dx + 44, top], fill="#1a1e31")
                fd2.line([(bx + dx + 14, top - 14), (bx + dx + 44, top - 14)], fill="#3b4262")
            else:
                fd2.rectangle([bx + dx + bw - 34, top - 26, bx + dx + bw - 20, top], fill="#141728")
                fd2.rectangle([bx + dx + bw - 36, top - 30, bx + dx + bw - 18, top - 24], fill="#242a42")
            # windows grid
            wr = random.Random(int(bx * 7 + 3))
            for wy in range(top + 14, 420, 16):
                for wx in range(bx + dx + 10, bx + dx + bw - 12, 15):
                    lit = wr.random() < 0.42
                    if lit:
                        c = wr.choice(["#ffd27d", "#ffb05a", "#f2e3b4", "#7de0d6", "#ff9e7a"])
                        fd2.rectangle([wx, wy, wx + 7, wy + 9], fill=rgb(c) + (wr.randint(150, 230),))
                        fd2.line([(wx, wy + 4), (wx + 7, wy + 4)], fill=(20, 24, 36, 150))
                    else:
                        fd2.rectangle([wx, wy, wx + 7, wy + 9], fill="#101321")
            # neon sign
            if rv > 0.4:
                nx = bx + dx + 14
                ny = top + 22 + int(rv2 * 26)
                coln = ["#ff5c7a", "#5fe0d2", "#ffb347", "#b388ff"][int(rv * 97) % 4]
                for k in range(wr.randint(1, 3)):
                    w2 = wr.randint(22, 54)
                    md.rectangle([nx, ny + k * 10, nx + w2, ny + k * 10 + 4], fill=rgb(coln) + (235,))
                    md.rectangle([nx + 3, ny + k * 10 + 1, nx + w2 - 3, ny + k * 10 + 2], fill=(255, 255, 255, 120))
                    mid.alpha_composite(glow_layer((W, H), nx + w2 // 2, ny + k * 10 + 2, w2 * 1.4, 20, coln, 70))
    save_fn(mid, os.path.join(out_dir, "bg_mid.png"))

    # ---- near layer: poles, street lamps, fence, industrial clutter
    near = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    nd = ImageDraw.Draw(near, "RGBA")
    # low wall / fence along the track top
    for (x0, x1, c) in [(0, W, "#10131d")]:
        nd.rectangle([x0, 414, x1, 438], fill=c)
        nd.line([(x0, 414), (x1, 414)], fill="#262c40", width=2)
    # fence posts and rails
    for x in range(20, W, 46):
        nd.line([(x, 392), (x, 430)], fill="#1a1f2f", width=2)
        nd.line([(x - 1, 394), (x - 1, 428)], fill="#2e3550", width=1)
    nd.line([(0, 396), (W, 396)], fill="#1d2234", width=2)
    nd.line([(0, 408), (W, 408)], fill="#161a2a", width=2)
    # poles + street lamps at x=70, 390, 710 (tileable)
    poles = [70, 390, 710, 1030]
    for i in range(len(poles) - 1):
        x0, x1 = poles[i], poles[i + 1]
        ytop0, ytop1 = 176, 182
        for dx in (-W, 0, W):
            # wires
            pts = []
            for k in range(25):
                t = k / 24.0
                x = lerp(x0, x1, t) + dx
                sag = math.sin(t * math.pi) * 34
                y = lerp(ytop0, ytop1, t) + 10 + sag
                pts.append((x, y))
            nd.line(pts, fill="#090b12", width=2)
            pts2 = [(px, py + 12) for (px, py) in pts]
            nd.line(pts2, fill="#0b0d15", width=1)
        for px_ in (x0,):
            for dx in (-W, 0, W):
                xx = px_ + dx
                nd.line([(xx, 170), (xx, 420)], fill="#0c0e16", width=7)
                nd.line([(xx - 2, 174), (xx - 2, 418)], fill="#232a3d", width=1)
                nd.line([(xx - 24, 188), (xx + 24, 188)], fill="#0c0e16", width=4)
                nd.line([(xx - 16, 200), (xx + 16, 200)], fill="#0c0e16", width=3)
                # insulator dots
                for ox in (-20, -8, 8, 20):
                    nd.rectangle([xx + ox - 2, 184, xx + ox + 2, 188], fill="#3d4560")
                # lamp arm
                nd.line([(xx, 214), (xx + 42, 206)], fill="#0c0e16", width=4)
                nd.rectangle([xx + 34, 202, xx + 56, 210], fill="#1d2234")
                nd.rectangle([xx + 38, 209, xx + 52, 213], fill="#ffe6b0")
                near.alpha_composite(glow_layer((W, H), (xx + 45) % W, 216, 110, 80, "#ffd28a", 85))
                # warm light cone
                cone = Image.new("RGBA", (W, H), (0, 0, 0, 0))
                cd = ImageDraw.Draw(cone, "RGBA")
                cd.polygon([(xx + 38, 214), (xx + 52, 214), (xx + 130, 440), (xx - 40, 440)], fill=(255, 196, 120, 10))
                near.alpha_composite(cone)
    nd = ImageDraw.Draw(near, "RGBA")
    # industrial clutter on the far side of the guard rail
    crnd = random.Random(404)
    for _ in range(8):
        cx = crnd.randint(40, W - 60)
        cw = crnd.randint(26, 70)
        ch = crnd.randint(16, 44)
        col = crnd.choice(["#11141f", "#181c2b", "#1a1a26"])
        for dx in (-W, 0, W):
            nd.rectangle([cx + dx, 414 - ch, cx + dx + cw, 416], fill=col)
            nd.line([(cx + dx, 414 - ch), (cx + dx + cw, 414 - ch)], fill="#2b3148", width=1)
            if crnd.random() < 0.4:
                nd.rectangle([cx + dx + 6, 414 - ch - 8, cx + dx + 18, 414 - ch], fill="#1c2131")
                nd.point((cx + dx + 12, 414 - ch - 4), fill="#ff7a5a")
    # a billboard-like dark panel (no text)
    for dx in (-W, 0, W):
        nd.rectangle([560 + dx, 300, 690 + dx, 360], fill="#0e111b", outline="#2a3047")
        nd.rectangle([566 + dx, 306, 684 + dx, 354], fill="#151b2d")
        nd.rectangle([580 + dx, 318, 640 + dx, 326], fill="#ffb347")
        nd.rectangle([580 + dx, 334, 622 + dx, 340], fill="#5fe0d2")
        for lx in (578, 676):
            nd.rectangle([lx + dx, 360, lx + 6 + dx, 416], fill="#0b0d15")
    near.alpha_composite(glow_layer((W, H), 612, 328, 120, 50, "#ffb347", 34))
    save_fn(near, os.path.join(out_dir, "bg_near.png"))

    # ---- road / guard rail layer
    road = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    rd = ImageDraw.Draw(road, "RGBA")
    # guard rail
    rd.rectangle([0, 400, W, 418], fill="#3a4252")
    rd.rectangle([0, 400, W, 405], fill="#69758a")
    rd.rectangle([0, 414, W, 418], fill="#1a1e29")
    for x in range(0, W, 64):
        rd.rectangle([x + 4, 402, x + 10, 416], fill="#232a38")
        rd.rectangle([x + 24, 402, x + 54, 404], fill="#596478")
    rd.rectangle([0, 418, W, 540], fill="#1a1d24")
    # asphalt gradient dots
    arnd = random.Random(505)
    for y in range(418, 540):
        t = (y - 418) / 122.0
        base = mix("#252932", "#14161c", t)
        rd.line([(0, y), (W, y)], fill=rgb(base) + (255,))
    for _ in range(2600):
        x, y = arnd.randint(0, W - 1), arnd.randint(418, H - 1)
        c = arnd.choice([(255, 255, 255, 12), (0, 0, 0, 30), (160, 170, 190, 10)])
        rd.point((x, y), fill=c)
    # lane divider (perspective-ish dashes) at y=474
    for x in range(-40, W, 130):
        rd.rectangle([x, 472, x + 70, 477], fill="#d8c27c")
        rd.line([(x, 472), (x + 70, 472)], fill="#f6e8b0")
        rd.line([(x, 477), (x + 70, 477)], fill="#6e6238")
    # edge line
    rd.rectangle([0, 526, W, 531], fill="#9aa0a8")
    rd.line([(0, 526), (W, 526)], fill="#d7dbe0")
    # skid marks / patches
    for _ in range(7):
        x = arnd.randint(0, W - 120)
        y = arnd.randint(424, 520)
        rd.line([(x, y), (x + arnd.randint(60, 140), y + arnd.randint(-4, 4))], fill=(6, 7, 10, 80), width=arnd.randint(2, 4))
    # gravel at the shoulder
    for _ in range(220):
        x, y = arnd.randint(0, W - 1), arnd.randint(418, 428)
        rd.point((x, y), fill=arnd.choice([(120, 124, 134, 90), (58, 61, 70, 140), (22, 24, 30, 180)]))
    save_fn(road, os.path.join(out_dir, "bg_road.png"))

    # ---- foreground strip: near kerb blocks + amber reflector studs (fastest parallax layer)
    fore = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for x in range(18, W, 160):
        fore.alpha_composite(glow_layer((W, H), x + 26, 528, 32, 11, "#ffb655", 76))
    fd = ImageDraw.Draw(fore, "RGBA")
    fd.rectangle([0, 522, W, H], fill=(7, 9, 14, 255))
    fd.line([(0, 522), (W, 522)], fill=(36, 46, 64, 230), width=2)
    for x in range(18, W, 160):
        fd.rectangle([x, 518, x + 52, H], fill=(15, 19, 28, 255))
        fd.line([(x, 518), (x + 52, 518)], fill=(78, 94, 120, 220), width=2)
        fd.line([(x + 52, 518), (x + 52, H)], fill=(5, 7, 11, 255), width=2)
        fd.rounded_rectangle([x + 21, 521, x + 33, 527], radius=2, fill=(255, 186, 88, 255))
        fd.rounded_rectangle([x + 24, 522, x + 30, 524], radius=1, fill=(255, 244, 216, 255))
    grnd = random.Random(606)
    for _ in range(140):
        gx = grnd.randint(0, W - 1); gy = grnd.randint(523, 533)
        fd.point((gx, gy), fill=grnd.choice([(74, 84, 102, 150), (28, 33, 44, 200)]))
    save_fn(fore, os.path.join(out_dir, "bg_fore.png"))

    # ---- finish gantry
    gw, gh = 280, 430
    g = Image.new("RGBA", (gw, gh), (0, 0, 0, 0))
    gd = ImageDraw.Draw(g, "RGBA")
    steel, steel_hi, steel_lo = "#2c3341", "#5a6679", "#12161e"
    # lattice towers
    for bx in (10, gw - 44):
        for yy in range(24, gh - 8, 34):
            gd.line([(bx, yy), (bx + 34, yy + 34)], fill=steel_hi, width=3)
            gd.line([(bx + 34, yy), (bx, yy + 34)], fill=steel_hi, width=3)
            gd.line([(bx, yy), (bx + 34, yy)], fill=steel, width=2)
        gd.rectangle([bx - 4, 20, bx + 2, gh - 4], fill=steel)
        gd.rectangle([bx + 32, 20, bx + 38, gh - 4], fill=steel)
        gd.line([(bx - 3, 22), (bx - 3, gh - 6)], fill=steel_hi, width=1)
        # concrete base
        gd.rectangle([bx - 12, gh - 22, bx + 46, gh - 2], fill="#3a3f48", outline="#15181e")
        gd.line([(bx - 10, gh - 20), (bx + 44, gh - 20)], fill="#666e7e")
    # top truss
    gd.rectangle([0, 18, gw, 74], fill="#232a36", outline="#0c0f15")
    for yy in (18, 44, 70):
        gd.line([(0, yy), (gw, yy)], fill="#3f4a5c", width=2)
    for x in range(0, gw, 28):
        gd.line([(x, 20), (x + 28, 70)], fill="#3a4455", width=2)
        gd.line([(x + 28, 20), (x, 70)], fill="#262e3c", width=2)
    # checker band
    for i, x in enumerate(range(0, gw, 10)):
        for j in range(2):
            col = "#f2efe6" if (i + j) % 2 == 0 else "#111419"
            gd.rectangle([x, 26 + j * 10, x + 10, 36 + j * 10], fill=col)
            gd.rectangle([x, 52 + j * 10, x + 10, 62 + j * 10], fill=col)
    # hanging lamps / bulbs
    for bx in range(40, gw - 30, 44):
        col = "#ffca63" if (bx // 44) % 3 else "#7fe3d7"
        gd.rectangle([bx - 4, 74, bx + 4, 82], fill="#11151c")
        gd.ellipse([bx - 4, 80, bx + 4, 90], fill=col)
    g.alpha_composite(glow_layer((gw, gh), gw // 2, 86, 150, 44, "#ffcf80", 80))
    gd = ImageDraw.Draw(g, "RGBA")
    # vertical neon strips on towers
    for bx in (18, gw - 36):
        gd.rectangle([bx, 100, bx + 4, 350], fill="#ff5c7a")
        gd.rectangle([bx + 1, 104, bx + 2, 346], fill="#ffd0d8")
    g.alpha_composite(glow_layer((gw, gh), 20, 220, 46, 150, "#ff5c7a", 60))
    g.alpha_composite(glow_layer((gw, gh), gw - 20, 220, 46, 150, "#ff5c7a", 60))
    save_fn(g, os.path.join(out_dir, "gantry.png"))


def make_previews(path_cars, path_parts=None):
    pass

# ------------------------------------------------------------------ garage bay stage (570x264)
def make_bay(path):
    """Moody showroom bay used behind the car on the Garage and Tuning screens."""
    BW, BH = 570, 264
    rnd = random.Random(4242)
    img = Image.new("RGBA", (BW, BH), rgba("#0b0f18"))
    arr = np.zeros((BH, BW, 4), dtype=np.float32)

    # upper wall gradient + ribbed roller shutter
    for y in range(0, 160):
        t = y / 159.0
        c0 = np.array(rgb("#121a2b"), dtype=np.float32)
        c1 = np.array(rgb("#0a0f19"), dtype=np.float32)
        col = c0 + (c1 - c0) * t
        arr[y, :, :3] = col
        arr[y, :, 3] = 255
    # floor gradient
    for y in range(156, BH):
        t = (y - 156) / float(BH - 156)
        c0 = np.array(rgb("#1a1f2c"), dtype=np.float32)
        c1 = np.array(rgb("#0b0e15"), dtype=np.float32)
        col = c0 + (c1 - c0) * (t ** 0.8)
        arr[y, :, :3] = col
        arr[y, :, 3] = 255
    yy, xx = np.mgrid[0:BH, 0:BW].astype(np.float32)

    # warm spot light pools on floor
    for (cx, cy, rx, ry, k) in [(285, 212, 240, 40, 0.30), (130, 204, 120, 26, 0.14), (445, 204, 120, 26, 0.14)]:
        g = np.exp(-(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2))
        arr[:, :, 0] += g * 255 * k
        arr[:, :, 1] += g * 176 * k
        arr[:, :, 2] += g * 84 * k

    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    d = ImageDraw.Draw(img, "RGBA")

    # roller shutter slats
    for y in range(20, 152, 11):
        d.rectangle([24, y, 546, y + 10], fill=(17, 24, 38, 255))
        d.line([(24, y), (546, y)], fill=(38, 50, 72, 255))
        d.line([(24, y + 9), (546, y + 9)], fill=(8, 12, 20, 255))
    # side columns (brick strips)
    pal = ["#1a1c25", "#161821", "#1e2029", "#14161e"]
    for x0 in (0, 548):
        d.rectangle([x0, 0, x0 + 22, 160], fill="#0c0e15")
        row = 0
        for by in range(0, 162, 8):
            off = 0 if row % 2 == 0 else 8
            for bx in range(x0 - off, x0 + 22, 16):
                c = rnd.choice(pal)
                cx0, cx1 = max(x0, bx + 1), min(x0 + 21, bx + 14)
                if cx1 > cx0:
                    d.rectangle([cx0, by + 1, cx1, by + 6], fill=c)
            row += 1
        d.line([(x0 + (22 if x0 == 0 else 0), 0), (x0 + (22 if x0 == 0 else 0), 160)], fill="#070a10", width=2)
    # top housing beam
    d.rectangle([0, 0, BW, 18], fill="#0d111b")
    d.line([(0, 18), (BW, 18)], fill="#28344b")
    for bx in range(14, BW, 38):
        d.rectangle([bx, 6, bx + 3, 9], fill="#3a4a66")
    # shutter bottom rail
    d.rectangle([24, 148, 546, 156], fill="#0a0d14")
    d.line([(24, 148), (546, 148)], fill="#2b3a52")

    # floor seams in perspective (vanishing point at 285, 120)
    for k in range(-3, 4):
        x_bot = 285 + k * 150
        d.line([(285 + k * 30, 157), (x_bot, BH - 1)], fill=(38, 46, 62, 110), width=1)
    for y, a in [(170, 46), (186, 38), (206, 30), (230, 22), (250, 16)]:
        d.line([(0, y), (BW, y)], fill=(50, 60, 78, a), width=1)
    d.line([(0, 157), (BW, 157)], fill=(46, 58, 78, 210), width=2)

    # light cones from two hanging lamps
    cone = Image.new("RGBA", (BW, BH), (0, 0, 0, 0))
    cd = ImageDraw.Draw(cone, "RGBA")
    for (lx, spread, alpha) in [(130, 190, 16), (445, 190, 16)]:
        for step in range(6):
            f0 = step / 6.0
            f1 = (step + 1) / 6.0
            top_y = 40 + f0 * 130
            bot_y = 40 + f1 * 130
            w0 = 18 + spread * f0
            w1 = 18 + spread * f1
            cd.polygon([(lx - w0, top_y), (lx + w0, top_y), (lx + w1 * 0.78, bot_y), (lx - w1 * 0.78, bot_y)],
                       fill=(255, 198, 120, int(alpha * (1.0 - f0 * 0.35))))
    cone = cone.filter(ImageFilter.GaussianBlur(9))
    img.alpha_composite(cone)
    d = ImageDraw.Draw(img, "RGBA")

    # lamps
    for lx in (130, 445):
        d.line([(lx, 18), (lx, 30)], fill="#06080d", width=2)
        d.polygon([(lx - 22, 42), (lx - 8, 28), (lx + 8, 28), (lx + 22, 42)], fill="#131a28")
        d.line([(lx - 22, 42), (lx - 8, 28), (lx + 8, 28), (lx + 22, 42)], fill="#3a4b66")
        d.rectangle([lx - 16, 40, lx + 16, 44], fill="#ffd98e")
        d.rectangle([lx - 10, 41, lx + 10, 43], fill="#fff6dc")

    # ceiling pipes
    d.line([(24, 13), (546, 13)], fill="#1c2638", width=3)
    d.line([(24, 12), (546, 12)], fill="#3d4d6a", width=1)

    # tyre stack (left corner) and tool chest (right corner)
    for ty in (214, 200, 188):
        d.ellipse([2, ty - 10, 32, ty + 12], fill="#0c0e13", outline="#222833")
        d.ellipse([8, ty - 5, 26, ty + 6], fill="#141821")
        d.arc([2, ty - 10, 32, ty + 12], 200, 320, fill="#4a5262", width=2)
    d.rectangle([540, 176, 570, 250], fill="#4a1b20")
    d.rectangle([543, 180, 570, 196], fill="#64262c")
    d.rectangle([543, 200, 570, 216], fill="#64262c")
    d.rectangle([543, 220, 570, 238], fill="#64262c")
    for ry in (188, 208, 229):
        d.rectangle([548, ry, 566, ry + 2], fill="#c8ccd4")
    d.line([(540, 176), (540, 250)], fill="#1a0a0d", width=2)

    # soft oil stain + dust motes
    stain = Image.new("RGBA", (BW, BH), (0, 0, 0, 0))
    ImageDraw.Draw(stain, "RGBA").ellipse([190, 204, 386, 228], fill=(0, 0, 0, 64))
    img.alpha_composite(stain.filter(ImageFilter.GaussianBlur(6)))
    d = ImageDraw.Draw(img, "RGBA")
    for _ in range(46):
        mx, my = rnd.randint(40, 530), rnd.randint(48, 190)
        near_lamp = min(abs(mx - 130), abs(mx - 445))
        if near_lamp < 70 and rnd.random() < 0.6:
            a = rnd.randint(26, 74)
            d.point((mx, my), fill=(255, 228, 180, a))
    # vignette + edge frame (blends with rounded UI panels)
    img = vignette(img, 0.46, 1.35)
    d = ImageDraw.Draw(img, "RGBA")
    d.rectangle([0, 0, BW - 1, BH - 1], outline=(10, 14, 22, 255), width=2)
    save_png(img, path)

