"""UI 9-patch textures, part icons, small UI icons and app icon candidates."""
from __future__ import annotations
import numpy as np
import math, os, random, zlib
from PIL import Image, ImageDraw, ImageFilter
from .lib.pixel import rgb, rgba, mix, clamp, bayer, save_png

STEEL = "#aab6c2"; HI = "#eef4f8"; LO = "#5a6673"
AMBER = "#ffb347"; ORANGE = "#f07a2a"; TEAL = "#4fd1c5"; RED = "#e24b3e"
DARK = "#0f131a"; MID = "#2a3342"; GOLD = "#f2c14e"; CREAM = "#f2ead8"
PURPLE = "#9a7bff"; GREEN = "#7bd66a"; SKY = "#6fb8ff"
OUT = "#0a0d12"


def _tile(size, margin, draw_fn):
    img = Image.new("RGBA", size, (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    draw_fn(img, d, size)
    return img


def _base_panel(fill="#151b26", border="#3b465a", hi="#55637c", lo="#0a0d13", cut=3, alpha=255):
    def fn(img, d, size):
        w, h = size
        c = rgb(fill) + (alpha,)
        # cut corners
        pts = [(cut, 0), (w - 1 - cut, 0), (w - 1, cut), (w - 1, h - 1 - cut), (w - 1 - cut, h - 1), (cut, h - 1), (0, h - 1 - cut), (0, cut)]
        d.polygon(pts, fill=c)
        d.line(pts + [pts[0]], fill=border, width=1)
        d.line([(cut + 1, 1), (w - 2 - cut, 1)], fill=hi, width=1)
        d.line([(1, cut + 1), (1, h - 2 - cut)], fill=hi, width=1)
        d.line([(cut + 1, h - 2), (w - 2 - cut, h - 2)], fill=lo, width=1)
        d.line([(w - 2, cut + 1), (w - 2, h - 2 - cut)], fill=lo, width=1)
        # rivets in corners
        for rx, ry in [(cut + 4, cut + 4), (w - cut - 5, cut + 4), (cut + 4, h - cut - 5), (w - cut - 5, h - cut - 5)]:
            d.point((rx, ry), fill=hi)
            d.point((rx + 1, ry), fill=lo)
    return fn


def make_ui_textures(out_dir):
    os.makedirs(out_dir, exist_ok=True)
    S = 72
    def save(img, name):
        save_png(img, os.path.join(out_dir, name))
    # panels (margin 16)
    save(_tile((S, S), 16, _base_panel("#141a25", "#3b465a", "#586780", "#090c12")), "ui_panel.png")
    save(_tile((S, S), 16, _base_panel("#10141d", "#2c3648", "#3f4c63", "#080a10", alpha=242)), "ui_panel_soft.png")
    save(_tile((S, S), 16, _base_panel("#1a2130", "#4a586f", "#6f7f9a", "#0b0e15")), "ui_panel_light.png")
    # cards (margin 12)
    C = 56
    save(_tile((C, C), 12, _base_panel("#171e2b", "#2c3749", "#3c4a60", "#0b0e14", cut=2)), "ui_card.png")
    save(_tile((C, C), 12, _base_panel("#1b2435", "#4b5a74", "#62738f", "#0b0e14", cut=2)), "ui_card_hover.png")
    save(_tile((C, C), 12, _base_panel("#1e2839", "#ffb347", "#ffd58c", "#0b0e14", cut=2)), "ui_card_selected.png")

    # buttons
    def button(fill, border, hi, lo, cut=3, inset=False):
        def fn(img, d, size):
            w, h = size
            pts = [(cut, 0), (w - 1 - cut, 0), (w - 1, cut), (w - 1, h - 1 - cut), (w - 1 - cut, h - 1), (cut, h - 1), (0, h - 1 - cut), (0, cut)]
            d.polygon(pts, fill=rgb(fill) + (255,))
            d.line(pts + [pts[0]], fill=border, width=2)
            if not inset:
                d.line([(cut + 1, 2), (w - 2 - cut, 2)], fill=hi, width=1)
                d.line([(2, cut + 1), (2, h - 2 - cut)], fill=hi, width=1)
                d.line([(cut + 1, h - 3), (w - 2 - cut, h - 3)], fill=lo, width=2)
                d.line([(w - 3, cut + 1), (w - 3, h - 2 - cut)], fill=lo, width=2)
            else:
                d.line([(cut + 1, 2), (w - 2 - cut, 2)], fill=lo, width=2)
                d.line([(cut + 1, h - 3), (w - 2 - cut, h - 3)], fill=hi, width=1)
            # subtle corner pixels
            d.point((cut + 3, h - 5), fill=lo)
            d.point((w - cut - 4, 4), fill=hi)
        return fn
    B = (96, 52)
    save(_tile(B, 14, button("#1b2333", "#46546c", "#61728f", "#0b0f16")), "ui_button.png")
    save(_tile(B, 14, button("#24314a", "#ffb347", "#ffd58c", "#0c1018")), "ui_button_hover.png")
    save(_tile(B, 14, button("#101621", "#ff9a2e", "#27334a", "#07090e", inset=True)), "ui_button_pressed.png")
    save(_tile(B, 14, button("#141922", "#252e3d", "#1e2531", "#0b0d12")), "ui_button_disabled.png")
    save(_tile(B, 14, button("#e0902f", "#ffd58c", "#ffe3ac", "#6f3a10")), "ui_button_accent.png")
    save(_tile(B, 14, button("#f7aa45", "#ffe6b8", "#fff0c9", "#7a4012")), "ui_button_accent_hover.png")
    save(_tile(B, 14, button("#b86e20", "#ffc16a", "#5f3110", "#4a260b", inset=True)), "ui_button_accent_pressed.png")
    save(_tile(B, 14, button("#463823", "#5b4a30", "#5a4930", "#2a2114")), "ui_button_accent_disabled.png")
    # tabs (same palette, slimmer)
    T = (96, 44)
    save(_tile(T, 12, button("#161c28", "#313d51", "#43516a", "#0a0d13", cut=2)), "ui_tab.png")
    save(_tile(T, 12, button("#222e43", "#ffb347", "#ffd58c", "#0c1018", cut=2)), "ui_tab_active.png")
    # small chip
    def chip(fill, border, hi):
        def fn(img, d, size):
            w, h = size
            d.rounded_rectangle([0, 0, w - 1, h - 1], radius=6, fill=rgb(fill) + (235,), outline=border)
            d.line([(6, 1), (w - 7, 1)], fill=hi, width=1)
        return fn
    save(_tile((40, 28), 8, chip("#1b2332", "#3f4d64", "#5c6c87")), "ui_chip.png")
    save(_tile((40, 28), 8, chip("#2b2a21", "#ffb347", "#ffe0a4")), "ui_chip_amber.png")
    save(_tile((40, 28), 8, chip("#152b2b", "#4fd1c5", "#a5f0e8")), "ui_chip_teal.png")
    save(_tile((40, 28), 8, chip("#2b1e20", "#e24b3e", "#ff9a8e")), "ui_chip_red.png")
    save(_tile((40, 28), 8, chip("#1c2a1c", "#7bd66a", "#b8f0ab")), "ui_chip_green.png")

    # tileable bars and slider pieces
    bar_bg = Image.new("RGBA", (16, 16), rgba("#0c1017"))
    d = ImageDraw.Draw(bar_bg, "RGBA")
    d.rectangle([0, 0, 15, 1], fill="#05070a"); d.rectangle([0, 14, 15, 15], fill="#242c3a")
    d.point((3, 5), fill="#161c27"); d.point((11, 10), fill="#161c27")
    save(bar_bg, "ui_bar_bg.png")
    def bar_fill(top, mid, bottom):
        im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
        dd = ImageDraw.Draw(im, "RGBA")
        dd.rectangle([0, 0, 15, 15], fill=rgb(mid) + (255,))
        dd.rectangle([0, 0, 15, 3], fill=rgb(top) + (255,))
        dd.rectangle([0, 12, 15, 15], fill=rgb(bottom) + (255,))
        for x in range(0, 16, 4):
            dd.line([(x, 4), (x, 11)], fill=(255, 255, 255, 26))
        return im
    save(bar_fill("#ffd58c", "#f0a03c", "#a85f1c"), "ui_bar_fill.png")
    save(bar_fill("#a5f0e8", "#4fd1c5", "#237e77"), "ui_bar_fill_teal.png")
    save(bar_fill("#ff9a8e", "#e24b3e", "#8c281e"), "ui_bar_fill_red.png")
    save(bar_fill("#c8f2bd", "#7bd66a", "#3a8a2e"), "ui_bar_fill_green.png")
    # slider pieces
    tr = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    dd = ImageDraw.Draw(tr, "RGBA")
    dd.rounded_rectangle([0, 7, 23, 16], radius=4, fill=rgb("#0b0f16") + (255,), outline="#2c3648")
    dd.line([(4, 8), (19, 8)], fill="#05070a")
    save(tr, "ui_slider_track.png")
    fl = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    dd = ImageDraw.Draw(fl, "RGBA")
    dd.rounded_rectangle([0, 7, 23, 16], radius=4, fill=rgb("#e0902f") + (255,))
    dd.line([(3, 8), (20, 8)], fill="#ffd58c")
    dd.line([(3, 14), (20, 14)], fill="#8f4e16")
    save(fl, "ui_slider_fill.png")
    gr = Image.new("RGBA", (28, 36), (0, 0, 0, 0))
    dd = ImageDraw.Draw(gr, "RGBA")
    dd.rounded_rectangle([2, 2, 25, 33], radius=5, fill=rgb("#1c2536") + (255,), outline="#ffb347", width=2)
    dd.rounded_rectangle([6, 6, 21, 29], radius=3, fill=rgb("#2a3850") + (255,))
    dd.line([(10, 10), (10, 25)], fill="#ffd58c", width=2)
    dd.line([(17, 10), (17, 25)], fill="#ffd58c", width=2)
    dd.line([(4, 3), (23, 3)], fill="#ffe6b8")
    save(gr, "ui_slider_grabber.png")
    # rounded icon tile (for part cards)
    tile = Image.new("RGBA", (72, 72), (0, 0, 0, 0))
    dd = ImageDraw.Draw(tile, "RGBA")
    dd.rounded_rectangle([1, 1, 70, 70], radius=10, fill=rgb("#10151f") + (255,), outline="#354156")
    dd.line([(8, 2), (63, 2)], fill="#56657e")
    for (x, y) in [(6, 6), (65, 6), (6, 65), (65, 65)]:
        dd.point((x, y), fill="#6a7a96")
    # dither corner shade
    for y in range(48, 70):
        for x in range(2, 70):
            if (x + y) % 2 == 0 and y > 56:
                tile.putpixel((x, y), (8, 11, 17, 110))
    save(tile, "ui_icon_tile.png")
    # glow (soft round highlight for backgrounds/spotlights)
    glow = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    px = glow.load()
    for y in range(128):
        for x in range(128):
            dx, dy = (x - 63.5) / 63.5, (y - 63.5) / 63.5
            a = int(clamp(1 - math.sqrt(dx * dx + dy * dy), 0, 1) ** 2.2 * 255)
            px[x, y] = (255, 200, 120, a)
    save(glow, "ui_glow.png")


# ------------------------------------------------------------------ part icons
def _c():
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img, "RGBA")


def _ol(d, fn, outline=OUT, width=2):
    """Draw fn with a dark outline pass then fill pass."""
    fn(d, outline, width, True)
    fn(d, None, 0, False)


def _metal(d, box, outline=OUT, w=2, c=(STEEL, HI, LO)):
    x0, y0, x1, y1 = box
    d.rounded_rectangle([x0 - w, y0 - w, x1 + w, y1 + w], radius=3 + w, fill=outline)
    d.rounded_rectangle([x0, y0, x1, y1], radius=3, fill=c[0])
    d.line([(x0 + 2, y0 + 1), (x1 - 2, y0 + 1)], fill=c[1], width=2)
    d.line([(x0 + 2, y1 - 1), (x1 - 2, y1 - 1)], fill=c[2], width=2)


def _gear(d, cx, cy, r_out, r_in, teeth, fill, outline=OUT, hole=None, angle=0.0):
    pts = []
    for i in range(teeth * 4):
        a = angle + i * math.tau / (teeth * 4)
        r = r_out if (i % 4) in (1, 2) else r_in
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    d.polygon(pts, fill=outline)
    pts2 = []
    for i in range(teeth * 4):
        a = angle + i * math.tau / (teeth * 4)
        r = (r_out - 2) if (i % 4) in (1, 2) else (r_in - 2)
        pts2.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    d.polygon(pts2, fill=fill)
    if hole:
        d.ellipse([cx - hole, cy - hole, cx + hole, cy + hole], fill=outline)
        d.ellipse([cx - hole + 2, cy - hole + 2, cx + hole - 2, cy + hole - 2], fill=fill)


def _tire_icon(slick=False, drag=False, rim_col=STEEL, spokes=5, accent=AMBER, cx=32, cy=34, r=25):
    img, d = _c()
    # outline
    d.ellipse([cx - r - 2, cy - r - 2, cx + r + 2, cy + r + 2], fill=OUT)
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill="#181a1f")
    d.ellipse([cx - r + 3, cy - r + 3, cx + r - 3, cy + r - 3], fill="#23272e")
    # treads
    n = 18
    for i in range(n):
        a = i * math.tau / n
        x0, y0 = cx + math.cos(a) * (r - 1), cy + math.sin(a) * (r - 1)
        x1, y1 = cx + math.cos(a + 0.07) * (r - 6), cy + math.sin(a + 0.07) * (r - 6)
        d.line([(x0, y0), (x1, y1)], fill="#0b0c10", width=2)
    if not slick:
        for i in range(0, n, 2):
            a = i * math.tau / n
            d.line([(cx + math.cos(a) * (r - 6), cy + math.sin(a) * (r - 6)), (cx + math.cos(a + 0.2) * (r - 6), cy + math.sin(a + 0.2) * (r - 6))], fill="#3a3f49")
    # highlight arcs
    d.arc([cx - r, cy - r, cx + r, cy + r], 200, 300, fill="#4d545f", width=2)
    if drag:
        d.arc([cx - r + 5, cy - r + 5, cx + r - 5, cy + r - 5], 190, 350, fill=accent, width=2)
    # rim
    rr = r - 10
    d.ellipse([cx - rr - 2, cy - rr - 2, cx + rr + 2, cy + rr + 2], fill=OUT)
    d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill="#3a4049")
    d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], outline=rim_col, width=3)
    for k in range(spokes):
        a = k * math.tau / spokes + 0.3
        d.line([(cx + math.cos(a) * 3, cy + math.sin(a) * 3), (cx + math.cos(a) * (rr - 2), cy + math.sin(a) * (rr - 2))], fill=rim_col, width=4)
        d.line([(cx + math.cos(a + 0.08) * 4, cy + math.sin(a + 0.08) * 4), (cx + math.cos(a + 0.08) * (rr - 3), cy + math.sin(a + 0.08) * (rr - 3))], fill=HI, width=1)
    d.ellipse([cx - 5, cy - 5, cx + 5, cy + 5], fill=accent, outline=OUT)
    d.point((cx - 1, cy - 1), fill=HI)
    return img


def draw_part_icon(icon):
    img, d = _c()
    if icon == "tire":
        return _tire_icon()
    if icon == "tire_slick":
        return _tire_icon(slick=True, accent=TEAL)
    if icon == "tire_drag":
        return _tire_icon(drag=True, accent=AMBER, spokes=6)
    if icon == "wheel":
        img, d = _c()
        _gear(d, 32, 32, 22, 19, 8, STEEL, OUT, hole=5, angle=0.2)
        d.ellipse([11, 11, 53, 53], outline=HI, width=1)
        d.arc([14, 14, 50, 50], 200, 300, fill=HI, width=2)
        d.ellipse([27, 27, 37, 37], fill="#3a4049", outline=OUT)
        for k in range(5):
            a = k * math.tau / 5 + 0.2
            d.point((32 + math.cos(a) * 5, 32 + math.sin(a) * 5), fill=OUT)
        return img
    if icon == "hood":
        d.polygon([(6, 40), (22, 26), (54, 20), (58, 30), (46, 44), (14, 48)], fill=OUT)
        d.polygon([(9, 40), (23, 29), (53, 23), (55, 30), (45, 41), (15, 45)], fill="#1c222c")
        for k in range(0, 7):
            d.line([(16 + k * 5, 36 - k), (18 + k * 5, 42 - k)], fill="#33404f", width=1)
        d.line([(12, 38), (23, 29), (53, 23)], fill="#8b9bb0", width=2)
        d.rectangle([44, 27, 48, 31], fill=AMBER, outline=OUT)
        d.rectangle([14, 38, 18, 42], fill=AMBER, outline=OUT)
        return img
    if icon == "aero":
        d.polygon([(4, 44), (60, 36), (60, 46), (10, 54)], fill=OUT)
        d.polygon([(6, 44), (58, 38), (58, 44), (12, 51)], fill="#1c222c")
        d.line([(6, 43), (58, 37)], fill="#93a3b8", width=2)
        d.polygon([(20, 20), (50, 16), (56, 24), (26, 30)], fill=OUT)
        d.polygon([(23, 21), (49, 18), (53, 24), (27, 28)], fill="#2a3240")
        d.line([(23, 21), (49, 18)], fill=AMBER, width=1)
        return img
    if icon == "wing":
        d.polygon([(8, 26), (54, 14), (60, 22), (50, 28), (12, 36)], fill=OUT)
        d.polygon([(10, 26), (53, 16), (57, 22), (49, 26), (14, 33)], fill="#222a36")
        d.line([(10, 25), (53, 15)], fill=AMBER, width=2)
        d.polygon([(26, 34), (42, 34), (44, 54), (24, 54)], fill=OUT)
        d.polygon([(28, 36), (40, 36), (41, 52), (27, 52)], fill="#2a323f")
        d.line([(30, 38), (30, 50)], fill=HI, width=1)
        d.polygon([(22, 16), (34, 12), (36, 24), (24, 28)], fill=OUT)
        d.polygon([(24, 17), (33, 14), (34, 22), (25, 25)], fill=RED)
        return img
    if icon in ("camshaft", "head", "piston"):
        if icon == "camshaft":
            d.rounded_rectangle([4, 28, 60, 40], radius=4, fill=OUT)
            d.rounded_rectangle([6, 30, 58, 38], radius=3, fill=STEEL)
            d.line([(8, 31), (56, 31)], fill=HI)
            for k, ox in enumerate([10, 20, 30, 40, 50]):
                d.ellipse([ox - 5, 20 - (k % 2) * 3, ox + 7, 32 + (k % 2) * 2], fill=OUT)
                d.ellipse([ox - 3, 22 - (k % 2) * 3, ox + 5, 30 + (k % 2) * 2], fill=AMBER if k % 2 else GOLD)
                d.point((ox - 1, 24 - (k % 2) * 3), fill=HI)
            d.ellipse([54, 27, 62, 41], fill=LO, outline=OUT)
        elif icon == "head":
            img, d = _c()
            d.rounded_rectangle([6, 16, 58, 46], radius=5, fill=OUT)
            d.rounded_rectangle([8, 18, 56, 44], radius=4, fill=STEEL)
            d.line([(10, 20), (54, 20)], fill=HI, width=2)
            for k in range(4):
                cx = 15 + k * 11
                d.ellipse([cx - 4, 25, cx + 4, 36], fill=OUT)
                d.ellipse([cx - 2, 27, cx + 2, 34], fill="#2a323f")
            d.rectangle([6, 40, 58, 46], fill="#6b7785", outline=OUT)
            for k in range(4):
                d.line([(14 + k * 11, 46), (14 + k * 11, 54)], fill=OUT, width=4)
                d.line([(14 + k * 11, 46), (14 + k * 11, 53)], fill=STEEL, width=2)
            d.rectangle([44, 10, 56, 18], fill=AMBER, outline=OUT)
        else:
            d.rounded_rectangle([18, 8, 46, 34], radius=5, fill=OUT)
            d.rounded_rectangle([20, 10, 44, 32], radius=4, fill=STEEL)
            d.line([(22, 12), (42, 12)], fill=HI, width=2)
            for k in range(3):
                d.line([(22, 17 + k * 5), (42, 17 + k * 5)], fill="#5f6b79", width=2)
            d.rectangle([27, 34, 37, 44], fill=LO, outline=OUT)
            d.line([(32, 44), (40, 58)], fill=OUT, width=8)
            d.line([(32, 44), (40, 58)], fill=STEEL, width=4)
            d.ellipse([34, 52, 46, 62], outline=OUT, width=3)
            d.ellipse([36, 54, 44, 60], outline=STEEL, width=2)
        return img
    if icon in ("filter", "injector"):
        if icon == "filter":
            d.polygon([(22, 8), (42, 8), (54, 44), (10, 44)], fill=OUT)
            d.polygon([(24, 10), (40, 10), (50, 42), (14, 42)], fill=TEAL)
            for k in range(5):
                y = 16 + k * 5
                inset = int(k * 3.2)
                d.line([(22 + inset, y), (42 - inset, y)], fill="#1d6b66", width=1)
                d.line([(23 + inset, y + 1), (41 - inset, y + 1)], fill="#8ff0e8", width=1)
            d.rectangle([26, 44, 38, 56], fill=OUT)
            d.rectangle([28, 44, 36, 54], fill=STEEL)
            d.line([(28, 46), (36, 46)], fill=HI)
            d.ellipse([14, 6, 26, 14], fill=AMBER, outline=OUT)
            return img
        else:
            d.rounded_rectangle([22, 6, 42, 36], radius=4, fill=OUT)
            d.rounded_rectangle([24, 8, 40, 34], radius=3, fill=AMBER)
            d.line([(26, 10), (26, 32)], fill="#ffe2a4")
            d.rectangle([26, 13, 38, 17], fill=OUT)
            d.rectangle([20, 34, 44, 44], fill=OUT)
            d.rectangle([22, 35, 42, 42], fill=STEEL)
            d.line([(24, 36), (40, 36)], fill=HI)
            d.polygon([(28, 44), (36, 44), (32, 54)], fill=OUT)
            d.polygon([(29, 45), (35, 45), (32, 52)], fill=STEEL)
            for k in range(3):
                d.ellipse([24 + k * 7, 52, 27 + k * 7, 55], fill=TEAL, outline=OUT)
                d.point((26 + k * 7, 59), fill=TEAL)
            return img
    if icon in ("turbo", "turbo_big"):
        big = icon == "turbo_big"
        c = ORANGE if big else AMBER
        # snail housing
        d.ellipse([8, 14, 48, 54], fill=OUT)
        r = 19 if not big else 20
        d.ellipse([32 - r, 34 - r, 32 + r, 34 + r], fill=c)
        d.arc([32 - r, 34 - r, 32 + r, 34 + r], 195, 300, fill="#ffe0a4", width=3)
        d.arc([32 - r + 4, 34 - r + 4, 32 + r - 4, 34 + r - 4], 20, 150, fill="#7a3c12", width=3)
        # compressor inlet + wheel
        d.ellipse([20, 22, 44, 46], fill=OUT)
        d.ellipse([22, 24, 42, 44], fill="#2a323f")
        for k in range(6):
            a = k * math.tau / 6
            d.polygon([(32, 34), (32 + math.cos(a) * 9, 34 + math.sin(a) * 9), (32 + math.cos(a + 0.5) * 9, 34 + math.sin(a + 0.5) * 9)], fill=STEEL)
        d.ellipse([29, 31, 35, 37], fill=AMBER, outline=OUT)
        # exhaust outlet pipe
        d.line([(10, 40), (4, 48), (4, 58)], fill=OUT, width=8)
        d.line([(10, 40), (5, 47), (5, 58)], fill=STEEL, width=4)
        d.line([(44, 18), (54, 10), (60, 10)], fill=OUT, width=7)
        d.line([(44, 18), (54, 11), (60, 11)], fill=STEEL, width=3)
        if big:
            d.ellipse([48, 30, 60, 42], fill=OUT)
            d.ellipse([50, 32, 58, 40], fill=RED)
            d.point((54, 34), fill="#ffd0c8")
            d.polygon([(20, 6), (24, 14), (20, 14), (26, 24), (18, 16), (22, 16), (18, 6)], fill=AMBER, outline=OUT)
        return img
    if icon in ("intercooler", "radiator", "oilcooler"):
        cols = {
            "intercooler": (TEAL, "#1d6b66", "#a5f0e8"),
            "radiator": (STEEL, "#55616f", HI),
            "oilcooler": (AMBER, "#8a5a1c", "#ffe2a4"),
        }[icon]
        w0, w1 = (6, 58) if icon != "oilcooler" else (10, 54)
        h0, h1 = (18, 46) if icon != "oilcooler" else (22, 42)
        d.rounded_rectangle([w0 - 2, h0 - 2, w1 + 2, h1 + 2], radius=4, fill=OUT)
        d.rounded_rectangle([w0, h0, w1, h1], radius=3, fill="#2a323e")
        for x in range(w0 + 4, w1 - 2, 4):
            d.line([(x, h0 + 3), (x, h1 - 3)], fill=cols[0], width=1)
            d.line([(x + 1, h0 + 3), (x + 1, h1 - 3)], fill=cols[1], width=1)
        for y in (h0, h1):
            d.line([(w0, y), (w1, y)], fill=cols[2], width=3)
        if icon == "intercooler":
            for x0, x1 in [(w0 + 2, 10), (w1 - 4, 60)]:
                d.line([(x0, 12), (x0, h0), (x1, h0)], fill=OUT, width=9)
                d.line([(x0, 12), (x0, h0), (x1, h0)], fill=STEEL, width=5)
                d.line([(x0 - 1, 14), (x0 - 1, h0 - 1)], fill=HI, width=1)
            d.rectangle([24, 10, 40, 16], fill=OUT)
            d.rectangle([26, 11, 38, 15], fill=AMBER)
        elif icon == "radiator":
            d.rectangle([24, 9, 40, 18], fill=OUT)
            d.rectangle([26, 10, 38, 17], fill=AMBER)
            d.line([(28, 12), (36, 12)], fill="#ffe2a4")
            d.line([(10, 12), (18, 12), (18, h0)], fill=OUT, width=6)
            d.line([(10, 12), (18, 12), (18, h0)], fill=STEEL, width=3)
        else:
            d.line([(12, 14), (20, 22)], fill=OUT, width=7)
            d.line([(12, 14), (20, 22)], fill=STEEL, width=3)
            d.line([(44, 22), (52, 14)], fill=OUT, width=7)
            d.line([(44, 22), (52, 14)], fill=STEEL, width=3)
            d.ellipse([28, 28, 36, 36], fill=OUT)
            d.ellipse([30, 30, 34, 34], fill=AMBER)
        return img
    if icon in ("exhaust", "headers", "downpipe"):
        if icon == "exhaust":
            d.rounded_rectangle([10, 24, 44, 44], radius=8, fill=OUT)
            d.rounded_rectangle([12, 26, 42, 42], radius=7, fill=STEEL)
            d.line([(16, 28), (38, 28)], fill=HI, width=2)
            d.line([(16, 40), (38, 40)], fill=LO, width=2)
            for k in range(4):
                d.line([(18 + k * 6, 29), (18 + k * 6, 39)], fill=LO, width=1)
            d.line([(2, 34), (12, 34)], fill=OUT, width=10)
            d.line([(2, 34), (12, 34)], fill=STEEL, width=6)
            d.line([(42, 34), (56, 34)], fill=OUT, width=8)
            d.line([(42, 34), (56, 34)], fill=AMBER, width=4)
            d.ellipse([54, 28, 62, 40], fill=OUT)
            d.ellipse([56, 30, 60, 38], fill="#3a2a16")
            return img
        if icon == "headers":
            # four curved pipes joining a collector
            for k, col in enumerate([STEEL, AMBER, STEEL, ORANGE]):
                oy = 8 + k * 7
                pts = [(6 + k * 3, oy), (18 + k * 3, oy), (30 + k * 2, 20 + k * 3), (44, 42 + k)]
                d.line(pts, fill=OUT, width=9)
                d.line(pts, fill=col, width=5)
                d.line([(p[0] - 1, p[1] - 1) for p in pts], fill=HI, width=1)
            d.rounded_rectangle([40, 40, 58, 52], radius=4, fill=OUT)
            d.rounded_rectangle([42, 42, 56, 50], radius=3, fill=STEEL)
            d.line([(44, 43), (54, 43)], fill=HI)
            return img
        else:
            pts = [(6, 12), (34, 12), (44, 22), (44, 40), (58, 40)]
            d.line(pts, fill=OUT, width=16)
            d.line(pts, fill=STEEL, width=10)
            d.line([(p[0] - 2, p[1] - 2) for p in pts], fill=HI, width=2)
            d.rectangle([2, 6, 10, 20], fill=OUT)
            d.rectangle([4, 8, 8, 18], fill=AMBER)
            d.ellipse([53, 33, 63, 47], fill=OUT)
            d.ellipse([55, 35, 61, 45], fill="#3a2a16")
            d.arc([6, 5, 40, 24], 180, 300, fill=SKY, width=2)
            return img
    if icon in ("clutch", "shifter", "lsd", "gearbox"):
        if icon == "clutch":
            d.ellipse([8, 10, 56, 58], fill=OUT)
            d.ellipse([10, 12, 54, 56], fill=STEEL)
            d.ellipse([14, 16, 50, 52], fill="#2a323e", outline=LO, width=2)
            for k in range(6):
                a = k * math.tau / 6 + 0.2
                x, y = 32 + math.cos(a) * 15, 34 + math.sin(a) * 15
                d.ellipse([x - 4, y - 4, x + 4, y + 4], fill=AMBER, outline=OUT)
                d.point((x - 1, y - 1), fill=HI)
            d.ellipse([26, 28, 38, 40], fill=OUT)
            d.ellipse([28, 30, 36, 38], fill=RED)
            for k in range(10):
                a = k * math.tau / 10
                d.line([(32 + math.cos(a) * 20, 34 + math.sin(a) * 20), (32 + math.cos(a) * 22, 34 + math.sin(a) * 22)], fill=OUT, width=2)
            return img
        if icon == "shifter":
            d.line([(32, 50), (32, 16)], fill=OUT, width=10)
            d.line([(32, 50), (32, 16)], fill=STEEL, width=5)
            d.line([(30, 48), (30, 20)], fill=HI, width=1)
            d.ellipse([20, 4, 44, 26], fill=OUT)
            d.ellipse([22, 6, 42, 24], fill=RED)
            d.ellipse([26, 9, 34, 15], fill="#ff9a8e")
            d.ellipse([24, 44, 44, 52], fill=OUT)
            d.rounded_rectangle([24, 45, 42, 51], radius=3, fill="#2a323e")
            for k in range(4):
                d.ellipse([20 + k * 6, 54, 28 + k * 6, 62], fill=OUT)
                d.ellipse([22 + k * 6, 56, 26 + k * 6, 60], fill=AMBER)
            return img
        if icon == "lsd":
            _gear(d, 32, 32, 26, 21, 10, AMBER, OUT, hole=8, angle=0.1)
            d.ellipse([22, 22, 42, 42], fill=OUT)
            d.ellipse([25, 25, 39, 39], fill="#2a323e")
            for k in range(4):
                a = k * math.tau / 4 + 0.4
                d.ellipse([32 + math.cos(a) * 8 - 2, 32 + math.sin(a) * 8 - 2, 32 + math.cos(a) * 8 + 2, 32 + math.sin(a) * 8 + 2], fill=STEEL)
            d.ellipse([29, 29, 35, 35], fill=RED, outline=OUT)
            return img
        # gearbox
        d.rounded_rectangle([6, 20, 40, 50], radius=6, fill=OUT)
        d.rounded_rectangle([8, 22, 38, 48], radius=5, fill=STEEL)
        d.polygon([(38, 28), (56, 22), (60, 44), (38, 42)], fill=OUT)
        d.polygon([(40, 30), (55, 25), (58, 42), (40, 40)], fill="#6f7b8a")
        d.line([(10, 24), (36, 24)], fill=HI, width=2)
        _gear(d, 22, 35, 11, 8, 8, AMBER, OUT, hole=3, angle=0.2)
        _gear(d, 46, 33, 8, 6, 6, GOLD, OUT, hole=2, angle=0.5)
        d.line([(16, 50), (16, 60)], fill=OUT, width=6)
        d.line([(16, 50), (16, 58)], fill=STEEL, width=2)
        return img
    if icon in ("coilover", "spring"):
        if icon == "coilover":
            d.line([(32, 6), (32, 58)], fill=OUT, width=8)
            d.line([(32, 6), (32, 58)], fill=STEEL, width=3)
            for k in range(7):
                y = 14 + k * 5
                d.line([(18, y), (46, y + 4)], fill=OUT, width=7)
                d.line([(18, y), (46, y + 4)], fill=AMBER, width=3)
                d.line([(20, y - 1), (44, y + 2)], fill="#ffe2a4", width=1)
            d.rounded_rectangle([22, 2, 42, 12], radius=3, fill=OUT)
            d.rounded_rectangle([24, 4, 40, 10], radius=2, fill=TEAL)
            d.ellipse([22, 48, 42, 62], fill=OUT)
            d.ellipse([25, 51, 39, 59], fill=STEEL)
            return img
        else:
            for k in range(6):
                y = 12 + k * 7
                d.arc([14, y - 8, 50, y + 10], 180, 360, fill=OUT, width=8)
                d.arc([14, y - 8, 50, y + 10], 180, 360, fill=AMBER, width=4)
                d.arc([16, y - 8, 48, y + 8], 200, 300, fill="#ffe2a4", width=1)
            d.ellipse([24, 4, 40, 16], outline=OUT, width=4)
            d.ellipse([24, 4, 40, 16], outline=STEEL, width=2)
            return img
    if icon in ("ecu", "ecu_pro"):
        pro = icon == "ecu_pro"
        d.rounded_rectangle([12, 10, 52, 50], radius=4, fill=OUT)
        d.rounded_rectangle([14, 12, 50, 48], radius=3, fill="#1b2433")
        d.rounded_rectangle([14, 12, 50, 48], radius=3, outline="#3e4c64")
        d.rounded_rectangle([22, 20, 42, 40], radius=3, fill=AMBER if pro else STEEL, outline=OUT)
        d.rectangle([27, 25, 37, 35], fill=OUT)
        d.line([(29, 27), (35, 27)], fill=TEAL, width=2)
        d.line([(29, 31), (35, 31)], fill=TEAL, width=2)
        for k in range(5):
            y = 16 + k * 6
            d.line([(5, y), (13, y)], fill=OUT, width=4)
            d.line([(5, y), (12, y)], fill=HI, width=2)
            d.line([(51, y), (59, y)], fill=OUT, width=4)
            d.line([(52, y), (59, y)], fill=HI, width=2)
        if pro:
            d.polygon([(48, 6), (54, 14), (49, 14), (56, 24), (46, 16), (51, 16), (46, 6)], fill=GOLD, outline=OUT)
            for k in range(3):
                d.point((18 + k * 4, 44), fill=GREEN)
        return img
    if icon == "launch":
        # drag tree
        d.rectangle([29, 34, 35, 60], fill=OUT)
        d.rectangle([30, 35, 34, 60], fill=STEEL)
        d.line([(31, 36), (31, 58)], fill=HI)
        d.rounded_rectangle([18, 4, 46, 40], radius=5, fill=OUT)
        d.rounded_rectangle([20, 6, 44, 38], radius=4, fill="#1b2331", outline="#46546a")
        cols = [AMBER, AMBER, GREEN]
        for k, col in enumerate(cols):
            cy = 13 + k * 10
            d.ellipse([26, cy - 4, 38, cy + 4], fill=OUT)
            d.ellipse([28, cy - 3, 36, cy + 3], fill=col)
            d.point((30, cy - 2), fill="#fff5d8")
        d.rectangle([18, 40, 46, 44], fill=OUT)
        d.rectangle([20, 41, 44, 43], fill=STEEL)
        return img
    if icon == "brake":
        d.ellipse([8, 8, 54, 56], fill=OUT)
        d.ellipse([10, 10, 52, 54], fill=STEEL)
        d.ellipse([16, 16, 46, 48], fill="#3a424e", outline=LO, width=2)
        for k in range(16):
            a = k * math.tau / 16
            d.point((31 + math.cos(a) * 11, 32 + math.sin(a) * 11), fill=OUT)
        d.ellipse([24, 25, 38, 39], fill=OUT)
        d.ellipse([27, 28, 35, 36], fill=HI)
        # caliper
        d.rounded_rectangle([38, 12, 58, 34], radius=5, fill=OUT)
        d.rounded_rectangle([40, 14, 56, 32], radius=4, fill=RED)
        d.line([(43, 16), (43, 30)], fill="#ff9a8e", width=2)
        d.line([(48, 16), (48, 30)], fill="#ff9a8e", width=2)
        return img
    if icon == "stripes":
        d.polygon([(6, 48), (30, 6), (42, 6), (18, 48)], fill=OUT)
        d.polygon([(10, 48), (34, 6), (42, 6), (18, 48)], fill=CREAM)
        d.polygon([(26, 48), (50, 6), (58, 6), (34, 48)], fill=OUT)
        d.polygon([(29, 48), (52, 6), (57, 6), (34, 48)], fill=AMBER)
        d.line([(13, 42), (33, 10)], fill="#ffffff", width=1)
        d.polygon([(4, 54), (16, 54), (20, 46), (40, 46), (44, 54), (60, 54), (60, 60), (4, 60)], fill=OUT)
        d.line([(8, 55), (56, 55)], fill="#4a5465")
        return img
    if icon == "paint":
        d.rounded_rectangle([16, 18, 40, 56], radius=5, fill=OUT)
        d.rounded_rectangle([18, 20, 38, 54], radius=4, fill="#b3202e")
        d.rectangle([18, 28, 38, 36], fill=CREAM)
        d.rectangle([22, 10, 34, 20], fill=OUT)
        d.rectangle([24, 12, 32, 18], fill=STEEL)
        d.line([(22, 22), (22, 50)], fill="#ff8a7e", width=2)
        # spray
        for k, (dx, dy) in enumerate([(10, 6), (5, 11), (11, 14), (4, 2), (14, 10)]):
            d.ellipse([46 + dx - 2, 12 + dy - 2, 46 + dx + 2, 12 + dy + 2], fill=TEAL if k % 2 else AMBER, outline=OUT)
        d.arc([40, 6, 62, 26], 280, 70, fill=CREAM, width=2)
        return img
    # fallback: small car
    d.rounded_rectangle([12, 24, 52, 42], radius=6, fill=OUT)
    d.rounded_rectangle([14, 26, 50, 40], radius=5, fill=AMBER)
    return img


def make_part_icons(out_dir):
    os.makedirs(out_dir, exist_ok=True)
    names = ["hood", "aero", "wing", "tire", "tire_slick", "tire_drag", "wheel", "camshaft", "head", "piston",
             "filter", "injector", "turbo", "intercooler", "turbo_big", "radiator", "oilcooler", "exhaust", "headers",
             "downpipe", "clutch", "shifter", "lsd", "gearbox", "coilover", "spring", "ecu", "ecu_pro", "launch", "brake", "stripes", "paint"]
    for n in names:
        save_png(draw_part_icon(n), os.path.join(out_dir, "part_%s.png" % n))
    return names


# ------------------------------------------------------------------ small UI icons (36x36)
def draw_ui_icon(name):
    img = Image.new("RGBA", (36, 36), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    def circ(cx, cy, r, fill, outline=OUT, w=2):
        d.ellipse([cx - r - w, cy - r - w, cx + r + w, cy + r + w], fill=outline)
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=fill)
    if name == "coin":
        circ(18, 18, 11, GOLD)
        d.ellipse([9, 9, 27, 27], outline="#fff0b8", width=2)
        d.polygon([(19, 9), (23, 17), (19, 17), (25, 27), (14, 19), (18, 19), (14, 9)], fill=OUT)
    elif name == "power":
        d.polygon([(20, 3), (8, 20), (16, 20), (13, 33), (28, 14), (19, 14)], fill=OUT)
        d.polygon([(20, 6), (11, 19), (18, 19), (15, 29), (25, 15), (18, 15)], fill=AMBER)
    elif name == "weight":
        d.ellipse([10, 4, 26, 16], outline=OUT, width=2)
        d.ellipse([12, 6, 24, 14], outline=STEEL, width=2)
        d.rounded_rectangle([6, 14, 30, 32], radius=4, fill=OUT)
        d.rounded_rectangle([8, 16, 28, 30], radius=3, fill=STEEL)
        d.line([(10, 18), (26, 18)], fill=HI, width=2)
        d.rectangle([14, 21, 22, 26], fill="#3a424e")
    elif name == "grip":
        d.ellipse([4, 4, 32, 32], fill=OUT)
        d.ellipse([6, 6, 30, 30], fill="#1b1e24")
        for k in range(8):
            a = k * math.tau / 8
            d.line([(18 + math.cos(a) * 12, 18 + math.sin(a) * 12), (18 + math.cos(a + 0.15) * 9, 18 + math.sin(a + 0.15) * 9)], fill=AMBER, width=2)
        d.ellipse([12, 12, 24, 24], fill=STEEL, outline=OUT)
        d.ellipse([15, 15, 21, 21], fill=OUT)
    elif name == "clock":
        circ(18, 18, 12, "#e9e4d6")
        d.ellipse([8, 8, 28, 28], outline=AMBER, width=2)
        d.line([(18, 18), (18, 10)], fill=OUT, width=2)
        d.line([(18, 18), (24, 21)], fill=RED, width=2)
        d.point((18, 18), fill=OUT)
    elif name == "speed":
        d.ellipse([3, 5, 33, 35], fill=OUT)
        d.ellipse([5, 7, 31, 33], fill="#1b2433", outline=STEEL, width=2)
        d.arc([8, 10, 28, 30], 180, 360, fill=TEAL, width=2)
        d.arc([13, 15, 23, 25], 180, 300, fill=AMBER, width=2)
        d.line([(18, 23), (25, 12)], fill=RED, width=2)
        d.ellipse([15, 20, 21, 26], fill=AMBER, outline=OUT)
    elif name == "wrench":
        d.line([(9, 27), (24, 12)], fill=OUT, width=8)
        d.line([(9, 27), (24, 12)], fill=STEEL, width=4)
        d.ellipse([19, 3, 33, 17], fill=OUT)
        d.ellipse([21, 5, 31, 15], fill=STEEL)
        d.polygon([(24, 6), (30, 6), (28, 12), (25, 11)], fill=OUT)
        d.ellipse([4, 24, 12, 32], fill=OUT)
        d.ellipse([6, 26, 10, 30], fill="#1b2433")
    elif name == "car":
        d.polygon([(3, 24), (5, 17), (11, 16), (15, 8), (25, 8), (29, 16), (33, 18), (33, 25), (3, 25)], fill=OUT)
        d.polygon([(5, 23), (7, 18), (12, 17), (16, 10), (24, 10), (27, 17), (31, 19), (31, 23)], fill=AMBER)
        d.polygon([(17, 11), (23, 11), (26, 16), (15, 16)], fill="#223a4a")
        d.ellipse([7, 22, 15, 30], fill=OUT); d.ellipse([9, 24, 13, 28], fill=STEEL)
        d.ellipse([23, 22, 31, 30], fill=OUT); d.ellipse([25, 24, 29, 28], fill=STEEL)
    elif name == "shop":
        d.rounded_rectangle([8, 12, 28, 30], radius=4, fill=OUT)
        d.rounded_rectangle([10, 14, 26, 28], radius=3, fill=STEEL)
        d.line([(12, 16), (24, 16)], fill=HI, width=2)
        for k in range(3):
            d.line([(13, 19 + k * 3), (23, 19 + k * 3)], fill=LO)
        d.rectangle([14, 4, 22, 12], fill=OUT)
        d.rectangle([16, 6, 20, 11], fill=AMBER)
        d.line([(3, 30), (33, 30)], fill=OUT, width=3)
    elif name == "tune":
        for k, (y, x) in enumerate([(10, 24), (18, 12), (26, 20)]):
            d.line([(4, y), (32, y)], fill=OUT, width=5)
            d.line([(5, y), (31, y)], fill=STEEL, width=2)
            d.ellipse([x - 5, y - 5, x + 5, y + 5], fill=OUT)
            d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=AMBER)
    elif name == "event" or name == "trophy":
        d.rounded_rectangle([10, 4, 26, 18], radius=4, fill=OUT)
        d.rounded_rectangle([12, 6, 24, 16], radius=3, fill=GOLD)
        d.line([(14, 8), (14, 14)], fill="#fff0b8", width=2)
        d.arc([3, 5, 14, 18], 90, 270, fill=OUT, width=4); d.arc([5, 7, 12, 16], 90, 270, fill=GOLD, width=2)
        d.arc([22, 5, 33, 18], 270, 90, fill=OUT, width=4); d.arc([24, 7, 31, 16], 270, 90, fill=GOLD, width=2)
        d.rectangle([16, 18, 20, 25], fill=OUT); d.rectangle([17, 19, 19, 24], fill=GOLD)
        d.rounded_rectangle([9, 25, 27, 32], radius=2, fill=OUT); d.rounded_rectangle([11, 27, 25, 30], radius=1, fill="#8a5a1c")
    elif name == "race" or name == "flag":
        d.line([(8, 4), (8, 33)], fill=OUT, width=4); d.line([(8, 5), (8, 32)], fill=STEEL, width=2)
        for r in range(4):
            for c in range(5):
                col = CREAM if (r + c) % 2 == 0 else OUT
                d.rectangle([10 + c * 4, 6 + r * 4, 13 + c * 4, 9 + r * 4], fill=col)
        d.ellipse([4, 30, 12, 34], fill=OUT)
    elif name == "settings":
        _gear(d, 18, 18, 15, 12, 8, STEEL, OUT, hole=5, angle=0.2)
        d.ellipse([15, 15, 21, 21], fill=AMBER)
    elif name == "info":
        circ(18, 18, 12, "#1d2a3d", AMBER, 2)
        d.rectangle([16, 15, 20, 26], fill=AMBER)
        d.rectangle([16, 9, 20, 13], fill=AMBER)
    elif name == "back":
        d.polygon([(8, 18), (22, 7), (22, 14), (30, 14), (30, 22), (22, 22), (22, 29)], fill=OUT)
        d.polygon([(11, 18), (21, 10), (21, 15), (28, 15), (28, 21), (21, 21), (21, 26)], fill=AMBER)
    elif name == "lock":
        d.arc([10, 4, 26, 22], 180, 360, fill=OUT, width=5)
        d.arc([12, 6, 24, 20], 180, 360, fill=STEEL, width=2)
        d.rounded_rectangle([7, 16, 29, 32], radius=4, fill=OUT)
        d.rounded_rectangle([9, 18, 27, 30], radius=3, fill=AMBER)
        d.ellipse([15, 21, 21, 27], fill=OUT); d.rectangle([17, 24, 19, 28], fill=CREAM)
    elif name == "check":
        d.line([(6, 19), (14, 27), (30, 9)], fill=OUT, width=9)
        d.line([(6, 19), (14, 27), (30, 9)], fill=GREEN, width=5)
    elif name == "close":
        d.line([(8, 8), (28, 28)], fill=OUT, width=9); d.line([(28, 8), (8, 28)], fill=OUT, width=9)
        d.line([(8, 8), (28, 28)], fill=RED, width=5); d.line([(28, 8), (8, 28)], fill=RED, width=5)
    elif name == "play":
        d.polygon([(9, 5), (30, 18), (9, 31)], fill=OUT)
        d.polygon([(12, 9), (26, 18), (12, 27)], fill=AMBER)
    elif name == "star":
        pts = []
        for i in range(10):
            a = -math.pi / 2 + i * math.pi / 5
            r = 14 if i % 2 == 0 else 6
            pts.append((18 + math.cos(a) * r, 18 + math.sin(a) * r))
        d.polygon(pts, fill=OUT)
        pts2 = [(18 + (x - 18) * 0.82, 18 + (y - 18) * 0.82) for x, y in pts]
        d.polygon(pts2, fill=GOLD)
    elif name == "save":
        d.rounded_rectangle([4, 4, 32, 32], radius=3, fill=OUT)
        d.rounded_rectangle([6, 6, 30, 30], radius=2, fill=STEEL)
        d.rectangle([11, 6, 25, 15], fill="#1b2433"); d.rectangle([13, 8, 23, 13], fill=HI)
        d.rectangle([10, 19, 26, 29], fill=CREAM); d.line([(13, 22), (23, 22)], fill=LO); d.line([(13, 25), (21, 25)], fill=LO)
    elif name == "sound":
        d.polygon([(4, 14), (11, 14), (19, 7), (19, 29), (11, 22), (4, 22)], fill=OUT)
        d.polygon([(6, 15), (11, 15), (17, 9), (17, 27), (11, 21), (6, 21)], fill=AMBER)
        d.arc([17, 9, 31, 27], 300, 60, fill=OUT, width=5); d.arc([18, 11, 29, 25], 300, 60, fill=AMBER, width=2)
        d.arc([20, 5, 36, 31], 300, 60, fill=TEAL, width=2)
    elif name == "music":
        d.line([(13, 8), (13, 27)], fill=OUT, width=5); d.line([(13, 8), (13, 27)], fill=AMBER, width=2)
        d.line([(27, 5), (27, 24)], fill=OUT, width=5); d.line([(27, 5), (27, 24)], fill=AMBER, width=2)
        d.line([(13, 8), (27, 5)], fill=OUT, width=5); d.line([(13, 8), (27, 5)], fill=AMBER, width=2)
        d.ellipse([6, 23, 16, 32], fill=OUT); d.ellipse([8, 25, 14, 30], fill=AMBER)
        d.ellipse([20, 20, 30, 29], fill=OUT); d.ellipse([22, 22, 28, 27], fill=AMBER)
    elif name == "auto":
        d.arc([6, 6, 30, 30], 200, 340, fill=OUT, width=6); d.arc([6, 6, 30, 30], 200, 340, fill=TEAL, width=3)
        d.arc([6, 6, 30, 30], 20, 160, fill=OUT, width=6); d.arc([6, 6, 30, 30], 20, 160, fill=TEAL, width=3)
        d.polygon([(25, 5), (33, 13), (23, 13)], fill=OUT); d.polygon([(25, 8), (30, 13), (24, 13)], fill=TEAL)
        d.polygon([(11, 31), (3, 23), (13, 23)], fill=OUT); d.polygon([(11, 28), (6, 23), (12, 23)], fill=TEAL)
    elif name == "lefty":
        d.line([(8, 10), (28, 10)], fill=AMBER, width=4); d.polygon([(5, 10), (11, 5), (11, 15)], fill=AMBER)
        d.line([(8, 24), (28, 24)], fill=TEAL, width=4); d.polygon([(31, 24), (25, 19), (25, 29)], fill=TEAL)
    elif name == "engine":
        d.rounded_rectangle([6, 16, 28, 30], radius=3, fill=OUT); d.rounded_rectangle([8, 18, 26, 28], radius=2, fill=STEEL)
        for k in range(3):
            d.line([(11 + k * 5, 10), (11 + k * 5, 18)], fill=OUT, width=4); d.line([(11 + k * 5, 11), (11 + k * 5, 17)], fill=STEEL, width=2)
        d.rectangle([28, 21, 33, 25], fill=OUT); d.rectangle([5, 20, 8, 24], fill=AMBER)
        d.line([(10, 20), (24, 20)], fill=HI, width=1)
    elif name == "tire":
        d.ellipse([3, 3, 33, 33], fill=OUT); d.ellipse([5, 5, 31, 31], fill="#1b1e24")
        d.ellipse([11, 11, 25, 25], fill=STEEL, outline=OUT, width=2)
        for k in range(8):
            a = k * math.tau / 8
            d.line([(18 + math.cos(a) * 12, 18 + math.sin(a) * 12), (18 + math.cos(a + 0.14) * 9, 18 + math.sin(a + 0.14) * 9)], fill="#3a4049", width=2)
        d.ellipse([15, 15, 21, 21], fill=AMBER)
    else:
        circ(18, 18, 10, AMBER)
    return img


def make_ui_icons(out_dir):
    os.makedirs(out_dir, exist_ok=True)
    names = ["coin", "power", "weight", "grip", "clock", "speed", "wrench", "car", "shop", "tune", "event", "trophy",
             "race", "flag", "settings", "info", "back", "lock", "check", "close", "play", "star", "save", "sound", "music",
             "auto", "lefty", "engine", "tire"]
    for n in names:
        save_png(draw_ui_icon(n), os.path.join(out_dir, "ic_%s.png" % n))
    return names


# ------------------------------------------------------------------ app icons
def _ss(size, fn, ss=2):
    big = Image.new("RGBA", (size * ss, size * ss), (0, 0, 0, 0))
    d = ImageDraw.Draw(big, "RGBA")
    fn(d, size * ss)
    return big.resize((size, size), Image.LANCZOS)


def _icon_bg(d, s):
    # vertical dusk gradient with stepped bands
    cols = [(0, "#131a3d"), (0.38, "#2a2152"), (0.62, "#6a2f5b"), (0.80, "#c9563f"), (0.92, "#f0954a"), (1.0, "#ffc56d")]
    for y in range(s):
        t = y / (s - 1)
        for i in range(len(cols) - 1):
            if cols[i][0] <= t <= cols[i + 1][0]:
                f = (t - cols[i][0]) / (cols[i + 1][0] - cols[i][0])
                d.line([(0, y), (s, y)], fill=rgb(mix(cols[i][1], cols[i + 1][1], f)) + (255,))
                break
    # distant skyline
    rnd = random.Random(11)
    x = 0
    while x < s:
        bw = rnd.randint(int(s * 0.05), int(s * 0.11))
        bh = rnd.randint(int(s * 0.10), int(s * 0.30))
        d.rectangle([x, s - bh, x + bw, s], fill=(22, 20, 46, 255))
        for wy in range(s - bh + 12, s - 10, 18):
            for wx in range(x + 8, x + bw - 8, 14):
                if rnd.random() < 0.45:
                    d.point((wx, wy), fill=(255, 205, 120, 220))
        x += bw + rnd.randint(4, 16)
    d.rectangle([0, s - 8, s, s], fill=(10, 12, 22, 255))


def _shadow_ellipse(d, cx, cy, rx, ry, alpha=90):
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=(0, 0, 0, alpha))


def app_candidate(idx, size=512, transparent=False, bg_only=False):
    def draw(d, s):
        c = s / 2
        if not transparent:
            _icon_bg(d, s)
        elif not bg_only:
            pass
        if bg_only:
            return
        if idx == 1:
            # Bold wheel + lightning
            r = s * 0.30
            cy = s * 0.52
            _shadow_ellipse(d, c, cy + r * 0.96, r * 1.05, r * 0.22, 90)
            d.ellipse([c - r - 14, cy - r - 14, c + r + 14, cy + r + 14], fill=(8, 10, 16, 255))
            d.ellipse([c - r, cy - r, c + r, cy + r], fill=(18, 20, 28, 255))
            d.arc([c - r, cy - r, c + r, cy + r], 200, 320, fill=(90, 104, 128, 255), width=max(4, int(s * 0.012)))
            n = 22
            for i in range(n):
                a = i * math.tau / n
                d.line([(c + math.cos(a) * r, cy + math.sin(a) * r), (c + math.cos(a + 0.05) * (r - s * 0.035), cy + math.sin(a + 0.05) * (r - s * 0.035))], fill=(6, 8, 12, 255), width=max(3, int(s * 0.010)))
            rr = r * 0.66
            d.ellipse([c - rr - 10, cy - rr - 10, c + rr + 10, cy + rr + 10], fill=(8, 10, 16, 255))
            d.ellipse([c - rr, cy - rr, c + rr, cy + rr], fill=(26, 32, 46, 255))
            d.ellipse([c - rr, cy - rr, c + rr, cy + rr], outline=(255, 179, 71, 255), width=max(12, int(s * 0.035)))
            d.arc([c - rr + 6, cy - rr + 6, c + rr - 6, cy + rr - 6], 205, 320, fill=(255, 225, 160, 255), width=max(4, int(s * 0.012)))
            # spokes
            for k in range(5):
                a = k * math.tau / 5 + 0.3
                a2 = a + 0.10
                pts = [(c + math.cos(a) * rr * 0.22, cy + math.sin(a) * rr * 0.22), (c + math.cos(a) * rr * 0.86, cy + math.sin(a) * rr * 0.86),
                       (c + math.cos(a + 0.26) * rr * 0.86, cy + math.sin(a + 0.26) * rr * 0.86), (c + math.cos(a + 0.2) * rr * 0.22, cy + math.sin(a + 0.2) * rr * 0.22)]
                d.polygon(pts, fill=(210, 220, 232, 255))
                d.line([pts[0], pts[1]], fill=(255, 255, 255, 255), width=max(2, int(s * 0.006)))
            d.ellipse([c - rr * 0.28, cy - rr * 0.28, c + rr * 0.28, cy + rr * 0.28], fill=(255, 179, 71, 255), outline=(8, 10, 16, 255), width=max(6, int(s * 0.018)))
            # lightning inside hub
            pts = [(c + s * 0.02, cy - s * 0.09), (c - s * 0.045, cy + s * 0.01), (c, cy + s * 0.01), (c - s * 0.02, cy + s * 0.095), (c + s * 0.05, cy - s * 0.015), (c + s * 0.005, cy - s * 0.015)]
            d.polygon(pts, fill=(20, 16, 10, 255))
        elif idx == 2:
            # Gauge / speedometer
            cy = s * 0.55
            r = s * 0.34
            _shadow_ellipse(d, c, s * 0.90, r * 1.0, r * 0.14, 80)
            d.ellipse([c - r - 18, cy - r - 18, c + r + 18, cy + r + 18], fill=(8, 10, 16, 255))
            d.ellipse([c - r, cy - r, c + r, cy + r], fill=(22, 28, 42, 255))
            d.ellipse([c - r, cy - r, c + r, cy + r], outline=(255, 179, 71, 255), width=max(16, int(s * 0.045)))
            # ticks
            for k in range(13):
                a = math.pi + k * math.pi / 12
                r0 = r * 0.78
                r1 = r * (0.88 if k % 2 else 0.93)
                col = (255, 120, 90, 255) if k >= 10 else ((125, 220, 210, 255) if k < 3 else (240, 234, 216, 255))
                d.line([(c + math.cos(a) * r0, cy + math.sin(a) * r0), (c + math.cos(a) * r1, cy + math.sin(a) * r1)], fill=col, width=max(6, int(s * 0.016)))
            # needle
            a = math.radians(-52)
            d.line([(c, cy), (c + math.cos(a) * r * 0.74, cy + math.sin(a) * r * 0.74)], fill=(255, 90, 60, 255), width=max(16, int(s * 0.04)))
            d.line([(c, cy), (c + math.cos(a) * r * 0.70, cy + math.sin(a) * r * 0.70)], fill=(255, 200, 150, 255), width=max(4, int(s * 0.012)))
            d.ellipse([c - r * 0.15, cy - r * 0.15, c + r * 0.15, cy + r * 0.15], fill=(8, 10, 16, 255))
            d.ellipse([c - r * 0.10, cy - r * 0.10, c + r * 0.10, cy + r * 0.10], fill=(255, 179, 71, 255))
            # lower banner plate (no text)
            d.polygon([(c - r * 0.9, s * 0.80), (c + r * 0.9, s * 0.80), (c + r * 0.72, s * 0.90), (c - r * 0.72, s * 0.90)], fill=(10, 13, 20, 255), outline=(255, 179, 71, 255))
            d.rectangle([c - r * 0.45, s * 0.835, c + r * 0.45, s * 0.852], fill=(255, 179, 71, 255))
            d.rectangle([c - r * 0.30, s * 0.866, c + r * 0.30, s * 0.877], fill=(79, 209, 197, 255))
        else:
            # Launching car silhouette + flame + sun
            cy = s * 0.66
            _shadow_ellipse(d, c, s * 0.86, s * 0.40, s * 0.05, 110)
            # sun halo behind car
            d.ellipse([c - s * 0.26, cy - s * 0.42, c + s * 0.26, cy + s * 0.10], fill=(255, 196, 100, 255))
            d.ellipse([c - s * 0.20, cy - s * 0.36, c + s * 0.20, cy + s * 0.04], fill=(255, 228, 160, 255))
            # rear-view car body
            body = [(c - s * 0.36, cy + s * 0.10), (c - s * 0.34, cy - s * 0.02), (c - s * 0.28, cy - s * 0.10), (c - s * 0.18, cy - s * 0.14),
                    (c - s * 0.12, cy - s * 0.26), (c + s * 0.12, cy - s * 0.26), (c + s * 0.18, cy - s * 0.14), (c + s * 0.28, cy - s * 0.10),
                    (c + s * 0.34, cy - s * 0.02), (c + s * 0.36, cy + s * 0.10), (c + s * 0.34, cy + s * 0.20), (c - s * 0.34, cy + s * 0.20)]
            d.polygon(body, fill=(10, 14, 26, 255))
            # window
            d.polygon([(c - s * 0.115, cy - s * 0.235), (c + s * 0.115, cy - s * 0.235), (c + s * 0.165, cy - s * 0.145), (c - s * 0.165, cy - s * 0.145)], fill=(40, 90, 120, 255))
            d.line([(c - s * 0.10, cy - s * 0.23), (c - s * 0.14, cy - s * 0.15)], fill=(160, 220, 235, 220), width=max(4, int(s * 0.012)))
            # body color accent stripe
            d.rectangle([c - s * 0.33, cy - s * 0.03, c + s * 0.33, cy + s * 0.02], fill=(232, 100, 44, 255))
            # tail light bar
            d.rounded_rectangle([c - s * 0.27, cy + s * 0.055, c + s * 0.27, cy + s * 0.10], radius=s * 0.02, fill=(255, 70, 55, 255))
            d.rounded_rectangle([c - s * 0.24, cy + s * 0.068, c + s * 0.24, cy + s * 0.082], radius=s * 0.007, fill=(255, 190, 170, 255))
            # wheels
            for sx in (-1, 1):
                wx = c + sx * s * 0.25
                d.ellipse([wx - s * 0.075, cy + s * 0.14, wx + s * 0.075, cy + s * 0.29], fill=(6, 8, 12, 255))
                d.ellipse([wx - s * 0.045, cy + s * 0.17, wx + s * 0.045, cy + s * 0.26], fill=(170, 180, 192, 255))
                d.ellipse([wx - s * 0.018, cy + s * 0.195, wx + s * 0.018, cy + s * 0.235], fill=(255, 179, 71, 255))
            # flames/exhaust
            for sx, col in [(-1, (255, 150, 60, 255)), (1, (255, 190, 90, 255))]:
                fx = c + sx * s * 0.18
                d.polygon([(fx - s * 0.035, cy + s * 0.20), (fx + s * 0.035, cy + s * 0.20), (fx + sx * s * 0.02, cy + s * 0.30), (fx - sx * s * 0.01, cy + s * 0.25)], fill=col)
            # speed lines
            for k, off in enumerate([-0.42, -0.35, 0.35, 0.42]):
                d.line([(c + off * s * 1.0, cy - s * 0.10 - k * s * 0.015), (c + off * s * 1.16, cy - s * 0.10 - k * s * 0.015)], fill=(255, 230, 190, 190), width=max(4, int(s * 0.012)))
    return _ss(size, draw, ss=2)


def make_app_icons(out_dir, preview_dir):
    os.makedirs(out_dir, exist_ok=True)
    os.makedirs(preview_dir, exist_ok=True)
    cands = []
    for i in (1, 2, 3):
        im = app_candidate(i, 512)
        p = os.path.join(out_dir, "candidate_%d_512.png" % i)
        save_png(im, p)
        cands.append(im)
    # preview sheet with labels
    try:
        from PIL import ImageFont
        font = ImageFont.truetype(os.path.join(os.path.dirname(__file__), "..", "..", "..", "assets", "fonts", "Vazirmatn-Bold.ttf"), 24)
    except Exception:
        font = None
    sheet = Image.new("RGBA", (3 * 300 + 16, 360), (16, 19, 26, 255))
    sd = ImageDraw.Draw(sheet, "RGBA")
    labels = ["A  |  Wheel + bolt", "B  |  Gauge", "C  |  Launch"]
    for i, im in enumerate(cands):
        sheet.alpha_composite(im.resize((288, 288), Image.LANCZOS), (8 + i * 300, 12))
        sd.text((20 + i * 300, 316), labels[i], fill=(242, 234, 216), font=font)
    save_png(sheet, os.path.join(preview_dir, "icon_candidates.png"))
    # production icon is provisional candidate B (gauge); owner can switch later
    icon512 = cands[1]
    save_png(icon512.resize((192, 192), Image.LANCZOS), os.path.join(out_dir, "icon_192.png"))
    # adaptive: background full-bleed, foreground emblem centred inside safe zone
    bg = app_candidate(2, 432, bg_only=True)
    save_png(bg, os.path.join(out_dir, "adaptive_background_432.png"))
    fg = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
    emb = app_candidate(2, 432, transparent=True)
    # scale emblem to 72% so it stays inside the 66dp safe circle
    emb2 = emb.resize((int(432 * 0.74), int(432 * 0.74)), Image.LANCZOS)
    fg.alpha_composite(emb2, ((432 - emb2.width) // 2, (432 - emb2.height) // 2))
    save_png(fg, os.path.join(out_dir, "adaptive_foreground_432.png"))
    return cands


# ------------------------------------------------------------------ FX textures (soft, for in-game particles)
def make_fx_textures(out_dir):
    os.makedirs(out_dir, exist_ok=True)
    n = 64
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    nx = (xx - (n - 1) / 2.0) / ((n - 1) / 2.0)
    ny = (yy - (n - 1) / 2.0) / ((n - 1) / 2.0)
    d = np.sqrt(nx * nx + ny * ny)
    # soft radial glow
    a = np.clip(1.0 - d, 0.0, 1.0) ** 2.1
    arr = np.zeros((n, n, 4), dtype=np.uint8)
    arr[..., :3] = 255
    arr[..., 3] = np.clip(a * 255, 0, 255).astype(np.uint8)
    save_png(Image.fromarray(arr, "RGBA"), os.path.join(out_dir, "fx_glow.png"))
    # irregular smoke / dust puff
    rng = random.Random(41)
    blobs = [(0.0, 0.02, 0.62, 0.95)]
    for _ in range(9):
        blobs.append((rng.uniform(-0.34, 0.34), rng.uniform(-0.28, 0.26), rng.uniform(0.30, 0.56), rng.uniform(0.45, 0.85)))
    field = np.zeros((n, n), dtype=np.float32)
    for bx, by, br, ba in blobs:
        dd = np.sqrt(((nx - bx) / br) ** 2 + ((ny - by) / br) ** 2)
        field = np.maximum(field, np.clip(1.0 - dd, 0.0, 1.0) ** 1.5 * ba)
    a2 = np.clip(field * 1.35, 0.0, 1.0)
    arr2 = np.zeros((n, n, 4), dtype=np.uint8)
    arr2[..., :3] = 255
    arr2[..., 3] = np.clip(a2 * 255, 0, 255).astype(np.uint8)
    save_png(Image.fromarray(arr2, "RGBA"), os.path.join(out_dir, "fx_smoke.png"))
    # horizontal flare streak (finish / lamp glints)
    streak = np.clip(1.0 - np.abs(nx), 0.0, 1.0) ** 3.0 * np.clip(1.0 - np.abs(ny) * 2.4, 0.0, 1.0) ** 2.0
    arr3 = np.zeros((n, n, 4), dtype=np.uint8)
    arr3[..., :3] = 255
    arr3[..., 3] = np.clip(streak * 255, 0, 255).astype(np.uint8)
    save_png(Image.fromarray(arr3, "RGBA"), os.path.join(out_dir, "fx_streak.png"))
    return ["fx_glow", "fx_smoke", "fx_streak"]
