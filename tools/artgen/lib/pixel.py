"""Small deterministic pixel-art toolkit (Pillow only)."""
from __future__ import annotations
import math, random
from PIL import Image, ImageDraw, ImageFilter

BAYER4 = [
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
]


def rgb(h):
    if isinstance(h, tuple):
        return h[:3]
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def rgba(h, a=255):
    return rgb(h) + (a,)


def mix(c1, c2, t):
    a, b = rgb(c1), rgb(c2)
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def mul(c, k):
    r, g, b = rgb(c)
    return (max(0, min(255, int(r * k))), max(0, min(255, int(g * k))), max(0, min(255, int(b * k))))


def clamp(v, lo, hi):
    return max(lo, min(hi, v))


def lerp(a, b, t):
    return a + (b - a) * t


def bayer(x, y):
    return (BAYER4[y & 3][x & 3] + 0.5) / 16.0


def catmull(points, samples=10):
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
            x = 0.5 * ((2 * p1[0]) + (-p0[0] + p2[0]) * t + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2 + (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3)
            y = 0.5 * ((2 * p1[1]) + (-p0[1] + p2[1]) * t + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2 + (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3)
            pts.append((x, y))
    pts.append(points[-1])
    return pts


def top_profile(top_pts, samples=8):
    """Returns list of (x,y) smoothed points and a dict x->y lookup."""
    sm = catmull(top_pts, samples)
    lut = {}
    for x, y in sm:
        xi = int(round(x))
        if xi not in lut:
            lut[xi] = y
        else:
            lut[xi] = min(lut[xi], y)
    xs = sorted(lut.keys())
    if not xs:
        return sm, {}
    # fill gaps linearly
    full = {}
    for x in range(xs[0], xs[-1] + 1):
        if x in lut:
            full[x] = lut[x]
        else:
            # interpolate between nearest defined
            lx = max([v for v in xs if v < x], default=None)
            rx = min([v for v in xs if v > x], default=None)
            if lx is None:
                full[x] = lut[rx]
            elif rx is None:
                full[x] = lut[lx]
            else:
                t = (x - lx) / max(1, rx - lx)
                full[x] = lerp(lut[lx], lut[rx], t)
    return sm, full


def poly_mask(size, polys):
    m = Image.new("L", size, 0)
    d = ImageDraw.Draw(m)
    for p in polys:
        d.polygon(p, fill=255)
    return m


def alpha_mask(img, mask):
    """Return img with alpha multiplied by mask (L)."""
    a = img.getchannel("A")
    from PIL import ImageChops
    img.putalpha(ImageChops.multiply(a, mask))
    return img


def paste_masked(dst, src, mask):
    """Alpha-composite src onto dst through L mask."""
    layer = src.copy()
    alpha_mask(layer, mask)
    dst.alpha_composite(layer)


def rounded_rect(draw, box, radius, fill=None, outline=None, width=1):
    draw.rounded_rectangle(box, radius=radius, fill=fill, outline=outline, width=width)


def pixel_text(draw, xy, text, font, fill):
    draw.text(xy, text, font=font, fill=fill)


def bevel_rect(draw, box, base, hi, lo, radius=2):
    x0, y0, x1, y1 = box
    draw.rounded_rectangle(box, radius=radius, fill=base)
    draw.line([(x0 + radius, y0), (x1 - radius, y0)], fill=hi)
    draw.line([(x0, y0 + radius), (x0, y1 - radius)], fill=hi)
    draw.line([(x0 + radius, y1), (x1 - radius, y1)], fill=lo)
    draw.line([(x1, y0 + radius), (x1, y1 - radius)], fill=lo)


def dither_rect(img, box, color, density=0.5, seed=0):
    """Overlay Bayer-dithered color inside box."""
    x0, y0, x1, y1 = box
    px = img.load()
    w, h = img.size
    for y in range(max(0, y0), min(h, y1)):
        for x in range(max(0, x0), min(w, x1)):
            if bayer(x + seed, y + seed) < density:
                r, g, b, a = px[x, y]
                if a > 0:
                    px[x, y] = (color[0], color[1], color[2], max(a, 255) if len(color) > 4 else a if len(color) < 4 else color[3])


def add_noise_alpha(img, seed, strength=0.08):
    rnd = random.Random(seed)
    px = img.load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 0:
                k = 1.0 + (rnd.random() * 2 - 1) * strength
                px[x, y] = (clamp(int(r * k), 0, 255), clamp(int(g * k), 0, 255), clamp(int(b * k), 0, 255), a)


def vgrad(size, top, bottom, steps=8, dither=True):
    w, h = size
    img = Image.new("RGBA", size)
    px = img.load()
    for y in range(h):
        t = y / max(1, h - 1)
        f = t * (steps - 1)
        i0 = int(f)
        i1 = min(steps - 1, i0 + 1)
        frac = f - i0
        c0 = mix(top, bottom, i0 / (steps - 1))
        c1 = mix(top, bottom, i1 / (steps - 1))
        for x in range(w):
            if dither and frac > 0.02 and frac < 0.98:
                c = c1 if bayer(x, y) < frac else c0
            else:
                c = c1 if frac >= 0.5 else c0
            px[x, y] = c + (255,)
    return img


def save_png(img, path):
    img.save(path, "PNG", optimize=True)


def dither_scaled(img, scale=2):
    return img.resize((img.width * scale, img.height * scale), Image.NEAREST)
