#!/usr/bin/env python3
"""Draw the 1024x1024 App Store icon for The Turning Sky (no text, no alpha)."""
import math
import os
import random
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "icon.png")
S = 1024
SS = 2
W = S * SS
C = (W // 2, int(W * 0.50))


def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def star_points(cx, cy, outer, inner, points=8, rot=-math.pi / 2):
    pts = []
    for i in range(points * 2):
        ang = rot + i * math.pi / points
        rr = outer if i % 2 == 0 else inner
        pts.append((cx + math.cos(ang) * rr, cy + math.sin(ang) * rr))
    return pts


def main():
    img = Image.new("RGB", (W, W), (5, 12, 24))
    px = img.load()
    top = (5, 13, 27)
    mid = (9, 24, 44)
    bottom = (17, 40, 52)
    for y in range(W):
        t = y / (W - 1)
        if t < 0.55:
            col = lerp(top, mid, t / 0.55)
        else:
            col = lerp(mid, bottom, (t - 0.55) / 0.45)
        for x in range(W):
            px[x, y] = col

    d = ImageDraw.Draw(img, "RGBA")

    # Radial glow behind the dial
    glow = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    for rr, alpha in ((int(W * 0.46), 26), (int(W * 0.36), 36), (int(W * 0.27), 46)):
        gd.ellipse([C[0] - rr, C[1] - rr, C[0] + rr, C[1] + rr], fill=(117, 215, 215, alpha))
    glow = glow.filter(ImageFilter.GaussianBlur(50 * SS))
    img = Image.alpha_composite(img.convert("RGBA"), glow).convert("RGB")
    d = ImageDraw.Draw(img, "RGBA")

    # Sky stars
    rng = random.Random(20261222)
    for i in range(110):
        x = rng.randint(0, W)
        y = rng.randint(0, int(W * 0.86))
        r = rng.choice([1, 1, 1, 2, 2, 3]) * SS
        a = rng.randint(50, 150)
        col = (248, 235, 203, a) if rng.random() < 0.6 else (170, 220, 245, a)
        d.ellipse([x - r, y - r, x + r, y + r], fill=col)
        if r >= 3 * SS and rng.random() < 0.35:
            d.line([(x - 9 * SS, y), (x + 9 * SS, y)], fill=col, width=SS)
            d.line([(x, y - 9 * SS), (x, y + 9 * SS)], fill=col, width=SS)

    # Astrolabe outer tick ring
    outer = W * 0.432
    for t in range(48):
        ang = t * math.tau / 48 - math.pi / 2
        r1 = outer + 16 * SS
        r2 = outer + (46 if t % 4 == 0 else 28) * SS
        d.line([(C[0] + math.cos(ang) * r1, C[1] + math.sin(ang) * r1),
                (C[0] + math.cos(ang) * r2, C[1] + math.sin(ang) * r2)],
               fill=(232, 183, 91, 200 if t % 4 == 0 else 120), width=3 * SS)

    # Six brass rings
    ring_fracs = [0.91, 0.79, 0.67, 0.55, 0.43, 0.31]
    widths = [0.060, 0.060, 0.060, 0.060, 0.060, 0.060]
    homes = [250, 320, 205, 335, 270, 210]
    offsets = [1.6, 3.0, 5.8, 2.0, 7.4, 4.2]
    steps = 12
    ring_cols = [(214, 158, 70), (226, 176, 86), (200, 145, 62), (232, 183, 95), (206, 151, 66), (238, 194, 106)]
    for i, frac in enumerate(ring_fracs):
        radius = outer * frac
        rw = W * widths[i]
        col = ring_cols[i]
        # shadow & body
        d.ellipse([C[0] - radius - rw / 2 - 4 * SS, C[1] - radius - rw / 2 - 4 * SS,
                   C[0] + radius + rw / 2 + 4 * SS, C[1] + radius + rw / 2 + 4 * SS],
                  outline=(0, 0, 0, 150), width=int(rw + 8 * SS))
        d.ellipse([C[0] - radius - rw / 2, C[1] - radius - rw / 2,
                   C[0] + radius + rw / 2, C[1] + radius + rw / 2],
                  outline=col + (255,), width=int(rw))
        d.ellipse([C[0] - radius - rw / 2 + 4 * SS, C[1] - radius - rw / 2 + 4 * SS,
                   C[0] + radius + rw / 2 - 4 * SS, C[1] + radius + rw / 2 - 4 * SS],
                  outline=(255, 248, 226, 80), width=3 * SS)
        d.ellipse([C[0] - radius + rw / 2 - 4 * SS, C[1] - radius + rw / 2 - 4 * SS,
                   C[0] + radius - rw / 2 + 4 * SS, C[1] + radius - rw / 2 + 4 * SS],
                  outline=(40, 24, 8, 130), width=3 * SS)
        # detent ticks
        for t in range(steps):
            ang = t * math.tau / steps - math.pi / 2
            p1 = (C[0] + math.cos(ang) * (radius + rw * 0.22), C[1] + math.sin(ang) * (radius + rw * 0.22))
            p2 = (C[0] + math.cos(ang) * (radius + rw * 0.46), C[1] + math.sin(ang) * (radius + rw * 0.46))
            d.line([p1, p2], fill=(45, 28, 8, 140), width=2 * SS)
        # fixed notch triangle
        na = math.radians(homes[i] - 90)
        nt = (-math.sin(na), math.cos(na))
        nr = (math.cos(na), math.sin(na))
        px0, py0 = C[0] + nr[0] * (radius + rw * 0.52), C[1] + nr[1] * (radius + rw * 0.52)
        tri = [(px0 - nr[0] * rw * 0.14, py0 - nr[1] * rw * 0.14),
               (px0 - nr[0] * rw * 0.78 - nt[0] * rw * 0.30, py0 - nr[1] * rw * 0.78 - nt[1] * rw * 0.30),
               (px0 - nr[0] * rw * 0.78 + nt[0] * rw * 0.30, py0 - nr[1] * rw * 0.78 + nt[1] * rw * 0.30)]
        d.polygon(tri, fill=(255, 226, 138, 255))
        # rotating star marker
        ma = math.radians(homes[i] + offsets[i] * 360.0 / steps - 90)
        mx, my = C[0] + math.cos(ma) * radius, C[1] + math.sin(ma) * radius
        halo_r = rw * 0.66
        d.ellipse([mx - halo_r, my - halo_r, mx + halo_r, my + halo_r], fill=(117, 215, 215, 48))
        d.polygon(star_points(mx, my, rw * 0.42, rw * 0.15, 8), fill=(255, 250, 236, 255))
        d.ellipse([mx - rw * 0.10, my - rw * 0.10, mx + rw * 0.10, my + rw * 0.10], fill=(242, 179, 90, 255))

    # Hub
    hub = outer * 0.205
    d.ellipse([C[0] - hub, C[1] - hub, C[0] + hub, C[1] + hub], fill=(9, 22, 38, 255))
    d.ellipse([C[0] - hub, C[1] - hub, C[0] + hub, C[1] + hub], outline=(242, 193, 104, 255), width=8 * SS)
    d.ellipse([C[0] - hub * 0.76, C[1] - hub * 0.76, C[0] + hub * 0.76, C[1] + hub * 0.76], outline=(242, 193, 104, 130), width=3 * SS)
    d.ellipse([C[0] - hub * 1.16, C[1] - hub * 1.16, C[0] + hub * 1.16, C[1] + hub * 1.16], fill=(255, 225, 140, 22))
    d.polygon(star_points(C[0], C[1], hub * 0.66, hub * 0.20, 8), fill=(255, 248, 230, 255))
    d.ellipse([C[0] - hub * 0.12, C[1] - hub * 0.12, C[0] + hub * 0.12, C[1] + hub * 0.12], fill=(242, 179, 90, 255))

    # Observatory ridge silhouette at bottom
    ridge_y = W * 0.885
    pts = [(0, W)]
    for x in range(0, W + 1, 24 * SS):
        u = x / W
        y = ridge_y + math.sin(u * 7.0 + 0.6) * W * 0.022 + math.sin(u * 19.0) * W * 0.009
        pts.append((x, y))
    pts.append((W, W))
    d.polygon(pts, fill=(4, 10, 18, 255))
    ox, oy = W * 0.77, W * 0.868
    ow, oh = W * 0.046, W * 0.040
    d.rectangle([ox - ow, oy - oh, ox + ow, oy + oh], fill=(4, 10, 18, 255))
    d.pieslice([ox - ow, oy - oh * 2.1, ox + ow, oy - oh * 0.1], 180, 360, fill=(4, 10, 18, 255))
    d.rectangle([ox - ow * 0.14, oy - oh * 2.05, ox + ow * 0.14, oy - oh * 0.55], fill=(9, 24, 40, 255))
    d.ellipse([ox + ow * 0.58, oy - oh * 0.95, ox + ow * 0.82, oy - oh * 0.58], fill=(242, 179, 90, 255))

    # Subtle vignette at corners
    vig = Image.new("L", (W, W), 0)
    vd = ImageDraw.Draw(vig)
    vd.rectangle([0, 0, W, W], fill=110)
    vd.ellipse([-W * 0.18, -W * 0.18, W * 1.18, W * 1.18], fill=0)
    vig = vig.filter(ImageFilter.GaussianBlur(90 * SS))
    black = Image.new("RGB", (W, W), (2, 6, 12))
    img = Image.composite(black, img, vig)

    img = img.resize((S, S), Image.LANCZOS)
    img.save(OUT, "PNG", optimize=True)
    print("wrote", OUT, img.size)


if __name__ == "__main__":
    main()
