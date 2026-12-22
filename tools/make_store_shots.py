#!/usr/bin/env python3
"""Compose App Store screenshot frames for The Turning Sky.
Usage: python3 tools/make_store_shots.py <shots-tall> <shots-wide> <out_dir>
"""
import math
import os
import random
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONTS = os.path.join(ROOT, "assets", "fonts")
SANS_BOLD = os.path.join(FONTS, "Lato-Bold.ttf")
SANS_SEMI = os.path.join(FONTS, "Lato-Semibold.ttf")

SKY_TOP = (5, 13, 27)
SKY_MID = (10, 26, 46)
SKY_BOTTOM = (18, 42, 54)
STAR = (248, 235, 203)
CREAM = (247, 239, 217)
BRASS = (226, 176, 86)
CYAN = (117, 215, 215)
VIOLET = (168, 148, 232)
DEEP = (5, 11, 20)
MUTED = (183, 199, 216)

KICKER = "T H E   T U R N I N G   S K Y   ·   A   C L O C K W O R K   R I N G   P U Z Z L E"
FOOTER = "36 dials  ·  6 chapters  ·  12 constellations  ·  Daily & Weekly  ·  Offline  ·  No ads  ·  No IAP"

SHOTS = [
    ("01_title.png", "TURN THE RINGS.\nBRING THE STARS HOME.", BRASS),
    ("05_game_hint.png", "COUPLED BRASS RINGS.\nA HINT THAT SHOWS THE TURN.", CYAN),
    ("07_dial_aligned.png", "EVERY STAR AT ITS NOTCH.\nEACH DIAL TELLS ITS STORY.", BRASS),
    ("09_atlas.png", "TWELVE CONSTELLATIONS.\nSIX ORRERY LENSES.", VIOLET),
    ("11_ledger.png", "SIX CHAPTERS. DAILY EPHEMERIS.\nWEEKLY SEALS — ONE SKY LEDGER.", CYAN),
    ("13_daily.png", "A FRESH FOUR-RING DIAL\nEVERY DAY. A STREAK TO KEEP.", CYAN),
    ("15_weekly.png", "A FIVE-RING GRAND ALIGNMENT\nAND EIGHT COLLECTIBLE SEALS.", VIOLET),
    ("17_ending.png", "RESTORE THE OLD ORRERY.\nWATCH THE WHOLE SKY TURN.", BRASS),
]


def font(path, size):
    try:
        return ImageFont.truetype(path, size)
    except OSError:
        return ImageFont.load_default()


def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def background(size):
    w, h = size
    img = Image.new("RGB", size, SKY_TOP)
    d = ImageDraw.Draw(img, "RGBA")
    for y in range(h):
        t = y / max(1, h - 1)
        if t < 0.55:
            col = lerp(SKY_TOP, SKY_MID, t / 0.55)
        else:
            col = lerp(SKY_MID, SKY_BOTTOM, (t - 0.55) / 0.45)
        d.line([(0, y), (w, y)], fill=col)

    # Halo behind the phone headline area
    cx, cy = int(w * 0.86), int(h * 0.055)
    for rr, col in ((w * 0.32, BRASS + (22,)), (w * 0.23, CYAN + (20,)), (w * 0.14, BRASS + (30,))):
        d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=col)

    # Stars
    rng = random.Random(20261222)
    for i in range(170):
        x = rng.randint(0, w)
        y = rng.randint(0, int(h * 0.80))
        r = rng.choice([1, 1, 2, 2, 3, 4]) * max(1, w // 760)
        a = rng.randint(50, 150)
        col = (STAR[0], STAR[1], STAR[2], a) if rng.random() < 0.62 else (175, 220, 240, a)
        d.ellipse([x - r, y - r, x + r, y + r], fill=col)
        if r >= 4 and rng.random() < 0.3:
            k = max(7, w // 110)
            d.line([(x - k, y), (x + k, y)], fill=col, width=max(1, w // 900))
            d.line([(x, y - k), (x, y + k)], fill=col, width=max(1, w // 900))

    # Faint astrolabe arcs top-left / mid-right
    for k in range(4):
        rr = w * (0.30 + k * 0.085)
        ccx, ccy = int(w * 0.08), int(h * 0.21)
        d.arc([ccx - rr, ccy - rr, ccx + rr, ccy + rr], 280, 80, fill=BRASS + (30,), width=max(2, w // 520))

    # Tiny constellation polyline
    pts = []
    for i in range(9):
        u = i / 8.0
        pts.append((w * (0.10 + 0.80 * u), h * (0.145 - 0.032 * math.sin(u * math.pi) + 0.014 * math.sin(u * 8.0))))
    for i in range(len(pts) - 1):
        d.line([pts[i], pts[i + 1]], fill=CYAN + (26,), width=max(2, w // 700))
    for i in (0, 3, 6, 8):
        rr = max(4, w // 240)
        d.ellipse([pts[i][0] - rr, pts[i][1] - rr, pts[i][0] + rr, pts[i][1] + rr], fill=STAR + (120,))

    # Observatory ridge silhouette at bottom
    layers = [
        (0.050, 14, 30, 48, 150),
        (0.038, 9, 22, 37, 200),
        (0.024, 4, 11, 20, 255),
    ]
    step = max(24, w // 80)
    for li, (amp, r, g, b, alpha) in enumerate(layers):
        poly = [(0, h)]
        for x in range(0, w + step, step):
            u = x / w
            yv = h * (0.905 + li * 0.028) - math.sin(u * (6.0 + li * 1.7) + li * 1.6) * h * amp \
                - math.sin(u * (17.0 + li) + li) * h * (amp * 0.30)
            poly.append((x, int(yv)))
        poly.append((w, h))
        d.polygon(poly, fill=(r, g, b, alpha))

    # Small observatory dome on ridge
    ox, oy = w * 0.80, h * 0.918
    ow = w * 0.045
    d.rectangle([ox - ow, oy - ow, ox + ow, oy + ow * 0.8], fill=(4, 10, 18, 255))
    d.pieslice([ox - ow, oy - ow * 2.0, ox + ow, oy], 180, 360, fill=(4, 10, 18, 255))
    d.rectangle([ox - ow * 0.16, oy - ow * 1.95, ox + ow * 0.16, oy - ow * 0.55], fill=(10, 25, 42, 255))
    d.ellipse([ox + ow * 0.52, oy - ow * 0.9, ox + ow * 0.78, oy - ow * 0.58], fill=BRASS + (230,))

    # Footer band
    fb = int(h * 0.050)
    d.rectangle([0, h - fb, w, h], fill=DEEP + (255,))
    d.line([(int(w * 0.07), h - fb), (w - int(w * 0.07), h - fb)], fill=BRASS + (230,), width=max(2, w // 520))
    return img


def rounded_mask(size, radius):
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, size[0] - 1, size[1] - 1], radius=radius, fill=255)
    return mask


def fit_head(draw, text, size, max_w, gap, max_h):
    while size > 36:
        fnt = font(SANS_BOLD, size)
        widest = max(draw.textlength(line, font=fnt) for line in text.split("\n"))
        bbox = draw.multiline_textbbox((0, 0), text, font=fnt, align="center", spacing=gap)
        if widest <= max_w and (bbox[3] - bbox[1]) <= max_h:
            return fnt, size
        size -= 2
    return font(SANS_BOLD, size), size


def compose(shot_path, caption, accent, canvas_size, layout):
    w, h = canvas_size
    img = background((w, h))
    draw = ImageDraw.Draw(img, "RGBA")

    # Kicker
    small_font = font(SANS_BOLD, layout["kicker"])
    sw = draw.textlength(KICKER, font=small_font)
    sx = (w - sw) / 2
    ky = layout["kicker_y"]
    draw.text((sx, ky), KICKER, font=small_font, fill=accent + (255,))
    line_y = ky + layout["kicker"] * 0.58
    for side in (-1, 1):
        x1 = sx - layout["kicker"] * 2.4 if side < 0 else sx + sw + layout["kicker"] * 0.3
        x2 = sx - layout["kicker"] * 0.3 if side < 0 else sx + sw + layout["kicker"] * 2.4
        draw.line([(x1, line_y), (x2, line_y)], fill=accent + (150,), width=max(1, layout["kicker"] // 12))

    # Headline
    head_font, used_size = fit_head(draw, caption, layout["head"], w - 130, layout["head_gap"], layout["head_max_h"])
    lines = caption.split("\n")
    total_h = sum(draw.textbbox((0, 0), ln, font=head_font)[3] for ln in lines) + layout["head_gap"] * (len(lines) - 1)
    cur_y = layout["head_y"]
    for idx, ln in enumerate(lines):
        lw = draw.textlength(ln, font=head_font)
        tx = (w - lw) / 2
        colour = accent if idx == len(lines) - 1 else CREAM
        sh = max(3, used_size // 26)
        draw.text((tx + sh, cur_y + sh), ln, font=head_font, fill=(0, 0, 0, 120))
        draw.text((tx, cur_y), ln, font=head_font, fill=colour)
        cur_y += draw.textbbox((0, 0), ln, font=head_font)[3] + layout["head_gap"]

    # Rule with three brass dots
    rule_y = layout["head_y"] + total_h + layout["rule_gap"]
    half = layout["rule_half"]
    cx = w // 2
    draw.line([(cx - half, rule_y), (cx - layout["border"] * 7, rule_y)], fill=BRASS + (120,), width=max(2, layout["border"]))
    draw.line([(cx + layout["border"] * 7, rule_y), (cx + half, rule_y)], fill=BRASS + (120,), width=max(2, layout["border"]))
    for i, col in enumerate((BRASS, CYAN, accent)):
        px = cx + (i - 1) * layout["border"] * 4
        rr = layout["border"] * 2
        draw.ellipse([px - rr, rule_y - rr, px + rr, rule_y + rr], fill=col + (255,))

    # Phone / iPad screenshot
    shot = Image.open(shot_path).convert("RGB")
    sh = layout["shot_h"]
    sw2 = round(shot.width * sh / shot.height)
    if sw2 > layout["shot_max_w"]:
        sw2 = layout["shot_max_w"]
        sh = round(shot.height * sw2 / shot.width)
    shot = shot.resize((sw2, sh), Image.LANCZOS)
    x = (w - sw2) // 2
    y = layout["shot_y"]
    radius = layout["radius"]

    shadow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.rounded_rectangle([x - 16, y + 28, x + sw2 + 16, y + sh + 44], radius=radius + 14, fill=(0, 0, 0, 140))
    shadow = shadow.filter(ImageFilter.GaussianBlur(max(22, layout["head"] // 3)))
    img = Image.alpha_composite(img.convert("RGBA"), shadow).convert("RGB")
    img.paste(shot, (x, y), rounded_mask((sw2, sh), radius))
    draw = ImageDraw.Draw(img, "RGBA")
    draw.rounded_rectangle([x - 6, y - 6, x + sw2 + 5, y + sh + 5], radius=radius + 6,
                           outline=CREAM + (245,), width=max(6, layout["border"] * 2))
    draw.rounded_rectangle([x - 9, y - 9, x + sw2 + 8, y + sh + 8], radius=radius + 9,
                           outline=BRASS + (235,), width=max(3, layout["border"]))
    for cxx, cyy, col in ((x + layout["border"] * 5, y + layout["border"] * 5, BRASS),
                           (x + sw2 - layout["border"] * 5, y + layout["border"] * 5, CYAN)):
        rr = layout["border"] * 2
        draw.ellipse([cxx - rr, cyy - rr, cxx + rr, cyy + rr], fill=DEEP, outline=col, width=max(2, layout["border"]))

    # Footer text
    foot_font = font(SANS_SEMI, layout["foot"])
    fw = draw.textlength(FOOTER, font=foot_font)
    draw.text(((w - fw) / 2, layout["foot_y"]), FOOTER, font=foot_font, fill=MUTED + (255,))
    return img


def main():
    if len(sys.argv) < 4:
        print("usage: make_store_shots.py <shots-tall> <shots-wide> <out>")
        sys.exit(2)
    src, src_ipad, out = sys.argv[1], sys.argv[2], sys.argv[3]
    os.makedirs(out, exist_ok=True)
    iphone_layout = dict(kicker=23, kicker_y=58, head=82, head_y=112, head_gap=10,
                         head_max_h=215, rule_gap=24, rule_half=380, shot_y=430, shot_h=2200,
                         shot_max_w=1160, radius=50, border=6, foot=19, foot_y=2796)
    ipad_layout = dict(kicker=30, kicker_y=56, head=102, head_y=122, head_gap=14,
                       head_max_h=228, rule_gap=28, rule_half=540, shot_y=452, shot_h=1960,
                       shot_max_w=1500, radius=52, border=8, foot=25, foot_y=2688)
    for i, (name, caption, accent) in enumerate(SHOTS, 1):
        ip = compose(os.path.join(src, name), caption, accent, (1320, 2868), iphone_layout)
        ip.save(os.path.join(out, "iphone-%02d.png" % i), optimize=True)
        pd = compose(os.path.join(src_ipad, name), caption, accent, (2064, 2752), ipad_layout)
        pd.save(os.path.join(out, "ipad-%02d.png" % i), optimize=True)
        print("wrote", i, name, "iphone", ip.size, "ipad", pd.size)


if __name__ == "__main__":
    main()
