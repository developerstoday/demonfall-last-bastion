#!/usr/bin/env python3
"""Slice painted sheet_demons_1 with border flood-fill, upgrade remaining demons
and all 6 tower families with rich layered dark-fantasy shading, grain & glow,
and polish Play Store feature graphic spacing.
"""
import glob
import math
import os
import random
from collections import deque
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageEnhance

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ARTIFACT_DIR = os.environ.get("ARTIFACT_DIR", "")
TEX = os.path.join(ROOT, "assets", "textures")
FONTS = os.path.join(ROOT, "assets", "fonts")
PLAY = os.path.join(ROOT, "play_store")
OUTLINE = (22, 16, 24, 255)


def flood_remove_white(img: Image.Image, thresh=232, soft=208) -> Image.Image:
    """Flood-fill from outer border only so white teeth/bones/armor glints inside ink lines stay opaque."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()
    visited = bytearray(w * h)
    q = deque()

    def is_bg(r, g, b):
        return r >= soft and g >= soft and b >= soft and max(r, g, b) - min(r, g, b) < 28

    for x in range(w):
        for y in (0, h - 1):
            r, g, b, _ = px[x, y]
            if is_bg(r, g, b):
                idx = y * w + x
                if not visited[idx]:
                    visited[idx] = 1
                    q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            r, g, b, _ = px[x, y]
            if is_bg(r, g, b):
                idx = y * w + x
                if not visited[idx]:
                    visited[idx] = 1
                    q.append((x, y))

    while q:
        x, y = q.popleft()
        r, g, b, _ = px[x, y]
        if r >= thresh and g >= thresh and b >= thresh:
            px[x, y] = (0, 0, 0, 0)
        else:
            # Soft anti-aliased fringe fade
            lum = (r + g + b) / 3.0
            a = int(max(0.0, min(1.0, (thresh - lum) / max(1.0, thresh - soft))) * 255)
            px[x, y] = (r, g, b, min(a, 140))
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h:
                idx = ny * w + nx
                if not visited[idx]:
                    nr, ng, nb, _ = px[nx, ny]
                    if is_bg(nr, ng, nb):
                        visited[idx] = 1
                        q.append((nx, ny))

    # Also clean tiny enclosed white gaps inside armpits/legs/chains (>244 pure white > 15px patches? Skip to protect eyes/teeth!)
    # Trim transparent margins
    bbox = rgba.getbbox()
    if bbox:
        rgba = rgba.crop(bbox)
    return rgba


def fit_sprite(img: Image.Image, target_size: int, pad: int = 4) -> Image.Image:
    out = Image.new("RGBA", (target_size, target_size), (0, 0, 0, 0))
    max_s = target_size - pad * 2
    scale = min(max_s / img.width, max_s / img.height)
    nw, nh = max(1, int(img.width * scale)), max(1, int(img.height * scale))
    resized = img.resize((nw, nh), Image.Resampling.LANCZOS)
    ox = (target_size - nw) // 2
    oy = target_size - pad - nh  # bottom-aligned feet
    out.paste(resized, (ox, oy), resized)
    return out


def make_anim_pair(base: Image.Image, out_dir: str, name: str, size: int, bob_px=4, tilt_deg=3.5):
    f0 = fit_sprite(base, size, pad=5)
    # Subtle animated stride / bob frame
    sq = base.resize((int(base.width * 1.03), int(base.height * 0.96)), Image.Resampling.LANCZOS)
    rot = sq.rotate(-tilt_deg, resample=Image.Resampling.BICUBIC, expand=True)
    f1_raw = fit_sprite(rot, size, pad=5)
    f1 = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    f1.paste(f1_raw, (0, -bob_px), f1_raw)
    f0.save(os.path.join(out_dir, f"{name}_0.png"), "PNG", optimize=True)
    f1.save(os.path.join(out_dir, f"{name}_1.png"), "PNG", optimize=True)


def slice_painted_demons():
    matches = sorted(glob.glob(os.path.join(ARTIFACT_DIR, "sheet_demons_1_*.jpg")))
    if not matches:
        print("WARN: sheet_demons_1 not found")
        return
    sheet = Image.open(matches[-1]).convert("RGB")
    w, h = sheet.size
    hw, hh = w // 2, h // 2
    quads = {
        "imp": (sheet.crop((0, 0, hw, hh)), 84),
        "skeleton": (sheet.crop((hw, 0, w, hh)), 92),
        "hell_hound": (sheet.crop((0, hh, hw, h)), 88),
        "armored_brute": (sheet.crop((hw, hh, w, h)), 104),
    }
    out_dir = os.path.join(TEX, "enemies")
    for name, (crop, sz) in quads.items():
        cut = flood_remove_white(crop, thresh=236, soft=205)
        cut = ImageEnhance.Contrast(cut).enhance(1.08)
        make_anim_pair(cut, out_dir, name, sz, bob_px=3, tilt_deg=3.0 if name != "hell_hound" else 4.5)
        print(f"Extracted painted sprite: {name} ({sz}px)")


def add_glow(canvas: Image.Image, cx, cy, r, color, blur=14):
    g = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    gd = ImageDraw.Draw(g)
    gd.ellipse([cx - r, cy - r, cx + r, cy + r], fill=color)
    g = g.filter(ImageFilter.GaussianBlur(blur))
    canvas.alpha_composite(g)


def ss(size=128, scale=4):
    return Image.new("RGBA", (size * scale, size * scale), (0, 0, 0, 0)), scale


def add_ink_poly(d, pts, fill, outline=OUTLINE, w=8, hi=None, hi_pts=None):
    d.polygon(pts, fill=fill)
    if hi and hi_pts:
        d.polygon(hi_pts, fill=hi)
    d.line(list(pts) + [pts[0]], fill=outline, width=w, joint="curve")


def upgrade_shadow_demon():
    out_dir = os.path.join(TEX, "enemies")
    for frame in (0, 1):
        img, s = ss(112, 3)
        d = ImageDraw.Draw(img)
        sway = 5 * s if frame == 0 else -5 * s
        bob = -3 * s if frame == 1 else 2 * s
        cx, cy = 56 * s, 54 * s + bob
        add_glow(img, cx, cy + 8 * s, 34 * s, (132, 38, 212, 95), 14)
        d = ImageDraw.Draw(img)
        # Layered jagged shadowy cloak
        outer = [
            (cx - 2 * s, cy - 38 * s), (cx + 18 * s, cy - 28 * s), (cx + 30 * s, cy - 2 * s),
            (cx + 34 * s + sway, cy + 28 * s), (cx + 18 * s + sway * 0.5, cy + 40 * s),
            (cx + 10 * s, cy + 26 * s), (cx + 2 * s + sway * 0.4, cy + 44 * s),
            (cx - 8 * s, cy + 28 * s), (cx - 20 * s + sway * 0.6, cy + 42 * s),
            (cx - 30 * s + sway, cy + 26 * s), (cx - 26 * s, cy - 6 * s), (cx - 16 * s, cy - 28 * s)
        ]
        add_ink_poly(d, outer, (34, 18, 54, 245), (16, 8, 26, 255), 5 * s,
                     (62, 34, 96, 220), [(cx - 12 * s, cy - 28 * s), (cx + 8 * s, cy - 24 * s), (cx - 4 * s, cy + 16 * s), (cx - 24 * s, cy + 8 * s)])
        # Violet rim wisps
        d.line([(cx + 16 * s, cy - 24 * s), (cx + 28 * s, cy - 2 * s), (cx + 30 * s + sway, cy + 24 * s)], fill=(176, 88, 255, 220), width=3 * s)
        d.line([(cx - 16 * s, cy - 24 * s), (cx - 24 * s, cy - 4 * s), (cx - 26 * s + sway, cy + 20 * s)], fill=(138, 62, 224, 180), width=2 * s)
        # Hooded void & glowing eyes
        add_ink_poly(d, [(cx - 14 * s, cy - 24 * s), (cx + 14 * s, cy - 24 * s), (cx + 16 * s, cy + 2 * s),
                         (cx, cy + 12 * s), (cx - 16 * s, cy + 2 * s)], (14, 6, 24, 255), (132, 68, 206, 255), 3 * s)
        add_glow(img, cx + 2 * s, cy - 10 * s, 14 * s, (255, 72, 218, 120), 6)
        d = ImageDraw.Draw(img)
        d.polygon([(cx - 9 * s, cy - 14 * s), (cx - 2 * s, cy - 11 * s), (cx - 6 * s, cy - 7 * s)], fill=(255, 118, 232, 255))
        d.polygon([(cx + 11 * s, cy - 14 * s), (cx + 4 * s, cy - 11 * s), (cx + 8 * s, cy - 7 * s)], fill=(255, 118, 232, 255))
        # Armored bracer & twin spectral curved daggers
        add_ink_poly(d, [(cx + 18 * s, cy + 4 * s), (cx + 46 * s, cy - 16 * s), (cx + 34 * s, cy + 6 * s), (cx + 20 * s, cy + 14 * s)],
                     (202, 112, 255, 255), (26, 10, 42, 255), 3 * s,
                     (244, 216, 255, 255), [(cx + 22 * s, cy + 5 * s), (cx + 44 * s, cy - 14 * s), (cx + 30 * s, cy + 2 * s)])
        add_ink_poly(d, [(cx - 18 * s, cy + 6 * s), (cx - 44 * s, cy + 18 * s), (cx - 28 * s, cy + 22 * s), (cx - 16 * s, cy + 14 * s)],
                     (182, 96, 245, 255), (26, 10, 42, 255), 3 * s)
        img.resize((92, 92), Image.Resampling.LANCZOS).save(os.path.join(out_dir, f"shadow_demon_{frame}.png"), "PNG", optimize=True)


def upgrade_flying_demon():
    out_dir = os.path.join(TEX, "enemies")
    for frame in (0, 1):
        img, s = ss(128, 3)
        cx, cy = 64 * s, 58 * s + (-4 * s if frame == 0 else 5 * s)
        add_glow(img, cx, cy + 6 * s, 26 * s, (255, 92, 32, 90), 10)
        d = ImageDraw.Draw(img)
        wy = cy - 42 * s if frame == 0 else cy + 12 * s
        # Detailed scalloped bat wings
        for side in (-1, 1):
            pts = [
                (cx + side * 8 * s, cy - 8 * s),
                (cx + side * 34 * s, wy - 12 * s),
                (cx + side * 58 * s, wy + 2 * s),
                (cx + side * 48 * s, wy + 26 * s),
                (cx + side * 36 * s, wy + 16 * s),
                (cx + side * 26 * s, wy + 30 * s),
                (cx + side * 10 * s, cy + 12 * s),
            ]
            add_ink_poly(d, pts, (124, 24, 38, 255), OUTLINE, 4 * s,
                         (178, 42, 52, 255), [(cx + side * 12 * s, cy - 6 * s), (cx + side * 34 * s, wy - 8 * s), (cx + side * 50 * s, wy + 6 * s), (cx + side * 28 * s, wy + 12 * s)])
            # Wing bone struts
            d.line([(cx + side * 8 * s, cy - 6 * s), (cx + side * 34 * s, wy - 10 * s), (cx + side * 56 * s, wy + 2 * s)], fill=(48, 22, 28, 255), width=4 * s)
            d.line([(cx + side * 34 * s, wy - 8 * s), (cx + side * 44 * s, wy + 24 * s)], fill=(64, 24, 32, 255), width=3 * s)
        # Muscular horned torso + magma chest
        add_ink_poly(d, [(cx - 16 * s, cy - 12 * s), (cx + 16 * s, cy - 12 * s), (cx + 12 * s, cy + 26 * s), (cx, cy + 36 * s), (cx - 12 * s, cy + 26 * s)],
                     (148, 34, 42, 255), OUTLINE, 4 * s, (198, 56, 48, 255), [(cx - 12 * s, cy - 10 * s), (cx + 4 * s, cy - 10 * s), (cx, cy + 24 * s), (cx - 10 * s, cy + 18 * s)])
        d.polygon([(cx, cy - 4 * s), (cx + 8 * s, cy + 6 * s), (cx, cy + 18 * s), (cx - 8 * s, cy + 6 * s)], fill=(255, 168, 42, 255), outline=(255, 242, 168, 255), width=2 * s)
        # Demon head & curved ram horns
        d.ellipse([cx - 13 * s, cy - 30 * s, cx + 13 * s, cy - 6 * s], fill=(168, 38, 44, 255), outline=OUTLINE, width=4 * s)
        for side in (-1, 1):
            add_ink_poly(d, [(cx + side * 8 * s, cy - 26 * s), (cx + side * 24 * s, cy - 44 * s), (cx + side * 14 * s, cy - 22 * s)],
                         (224, 198, 146, 255), OUTLINE, 3 * s)
        d.polygon([(cx - 8 * s, cy - 20 * s), (cx - 2 * s, cy - 17 * s), (cx - 5 * s, cy - 13 * s)], fill=(255, 244, 112, 255))
        d.polygon([(cx + 8 * s, cy - 20 * s), (cx + 2 * s, cy - 17 * s), (cx + 5 * s, cy - 13 * s)], fill=(255, 244, 112, 255))
        # Talons
        for side in (-1, 1):
            d.line([(cx + side * 8 * s, cy + 28 * s), (cx + side * 16 * s, cy + 44 * s)], fill=(58, 22, 28, 255), width=4 * s)
        img.resize((96, 96), Image.Resampling.LANCZOS).save(os.path.join(out_dir, f"flying_demon_{frame}.png"), "PNG", optimize=True)


def upgrade_demon_priest():
    out_dir = os.path.join(TEX, "enemies")
    for frame in (0, 1):
        img, s = ss(112, 3)
        bob = -3 * s if frame == 1 else 2 * s
        cx, cy = 54 * s, 56 * s + bob
        add_glow(img, cx + 28 * s, cy - 24 * s, 20 * s, (72, 255, 138, 135), 10)
        d = ImageDraw.Draw(img)
        # Ornate dark emerald-gold cloak
        add_ink_poly(d, [(cx, cy - 26 * s), (cx + 20 * s, cy - 12 * s), (cx + 28 * s, 96 * s),
                         (cx + 8 * s, 92 * s), (cx, 100 * s), (cx - 10 * s, 92 * s), (cx - 28 * s, 96 * s), (cx - 20 * s, cy - 12 * s)],
                     (32, 62, 48, 255), OUTLINE, 4 * s,
                     (52, 96, 70, 255), [(cx - 18 * s, cy - 12 * s), (cx, cy - 20 * s), (cx - 4 * s, 92 * s), (cx - 24 * s, 92 * s)])
        # Gold liturgical stole & rune cross
        add_ink_poly(d, [(cx - 7 * s, cy - 8 * s), (cx + 7 * s, cy - 8 * s), (cx + 9 * s, 92 * s), (cx - 9 * s, 92 * s)],
                     (196, 154, 62, 255), OUTLINE, 2 * s)
        d.line([(cx - 14 * s, cy + 16 * s), (cx + 14 * s, cy + 16 * s)], fill=(238, 202, 104, 255), width=4 * s)
        # Mantle shoulder armor
        add_ink_poly(d, [(cx - 24 * s, cy - 10 * s), (cx, cy - 20 * s), (cx + 24 * s, cy - 10 * s),
                         (cx + 18 * s, cy + 4 * s), (cx - 18 * s, cy + 4 * s)], (142, 108, 44, 255), OUTLINE, 3 * s)
        # Horned skull bone mask
        d.polygon([(cx - 12 * s, cy - 34 * s), (cx + 12 * s, cy - 34 * s), (cx + 14 * s, cy - 14 * s), (cx, cy - 4 * s), (cx - 14 * s, cy - 14 * s)],
                  fill=(228, 218, 192, 255), outline=OUTLINE, width=4 * s)
        for side in (-1, 1):
            add_ink_poly(d, [(cx + side * 10 * s, cy - 30 * s), (cx + side * 26 * s, cy - 48 * s), (cx + side * 4 * s, cy - 32 * s)],
                         (208, 174, 88, 255), OUTLINE, 3 * s)
        d.ellipse([cx - 8 * s, cy - 23 * s, cx - 2 * s, cy - 17 * s], fill=(92, 255, 158, 255))
        d.ellipse([cx + 2 * s, cy - 23 * s, cx + 8 * s, cy - 17 * s], fill=(92, 255, 158, 255))
        # Gnarled healing staff + floating emerald orb
        d.line([(cx + 22 * s, 96 * s), (cx + 28 * s, cy - 20 * s)], fill=(96, 66, 38, 255), width=5 * s)
        d.arc([cx + 18 * s, cy - 38 * s, cx + 40 * s, cy - 12 * s], 180, 90, fill=(214, 178, 86, 255), width=4 * s)
        r = (8 if frame == 0 else 10) * s
        d.ellipse([cx + 29 * s - r, cy - 26 * s - r, cx + 29 * s + r, cy - 26 * s + r], fill=(86, 255, 148, 255), outline=(228, 255, 232, 255), width=2 * s)
        img.resize((92, 92), Image.Resampling.LANCZOS).save(os.path.join(out_dir, f"demon_priest_{frame}.png"), "PNG", optimize=True)


def upgrade_boss(name, armor_col, hi_col, glow_col, trim_col):
    out_dir = os.path.join(TEX, "enemies")
    for frame in (0, 1):
        img, s = ss(160, 3)
        bob = -3 * s if frame == 1 else 2 * s
        cx, cy = 80 * s, 80 * s + bob
        add_glow(img, cx, cy, 56 * s, glow_col[:3] + (80,), 18)
        d = ImageDraw.Draw(img)
        wy = cy - 46 * s if frame == 0 else cy - 24 * s
        # Towering bat-demon wings
        for side in (-1, 1):
            add_ink_poly(d, [
                (cx + side * 12 * s, cy - 24 * s), (cx + side * 48 * s, wy - 20 * s),
                (cx + side * 74 * s, wy - 4 * s), (cx + side * 64 * s, wy + 28 * s),
                (cx + side * 44 * s, wy + 18 * s), (cx + side * 30 * s, cy + 16 * s)
            ], (armor_col[0] // 2 + 12, armor_col[1] // 2 + 8, armor_col[2] // 2 + 12, 255), OUTLINE, 4 * s)
            d.line([(cx + side * 16 * s, cy - 22 * s), (cx + side * 48 * s, wy - 16 * s), (cx + side * 70 * s, wy - 2 * s)], fill=trim_col, width=3 * s)
        # Heavy greaves
        off = 4 * s if frame == 0 else -4 * s
        add_ink_poly(d, [(cx - 32 * s, cy + 24 * s), (cx - 10 * s, cy + 24 * s), (cx - 14 * s - off, 144 * s), (cx - 36 * s - off, 144 * s)],
                     armor_col, OUTLINE, 4 * s, hi_col, [(cx - 30 * s, cy + 28 * s), (cx - 20 * s, cy + 28 * s), (cx - 24 * s - off, 140 * s), (cx - 32 * s - off, 140 * s)])
        add_ink_poly(d, [(cx + 10 * s, cy + 24 * s), (cx + 32 * s, cy + 24 * s), (cx + 36 * s + off, 144 * s), (cx + 14 * s + off, 144 * s)],
                     armor_col, OUTLINE, 4 * s, hi_col, [(cx + 14 * s, cy + 28 * s), (cx + 24 * s, cy + 28 * s), (cx + 26 * s + off, 140 * s), (cx + 18 * s + off, 140 * s)])
        # Armored cuirass + glowing core runes
        add_ink_poly(d, [(cx - 42 * s, cy - 30 * s), (cx + 42 * s, cy - 30 * s), (cx + 30 * s, cy + 32 * s),
                         (cx, cy + 44 * s), (cx - 30 * s, cy + 32 * s)],
                     armor_col, OUTLINE, 5 * s, hi_col, [(cx - 38 * s, cy - 26 * s), (cx + 4 * s, cy - 26 * s), (cx - 6 * s, cy + 32 * s), (cx - 26 * s, cy + 24 * s)])
        add_ink_poly(d, [(cx, cy - 18 * s), (cx + 20 * s, cy + 2 * s), (cx, cy + 26 * s), (cx - 20 * s, cy + 2 * s)], glow_col, trim_col, 3 * s)
        d.polygon([(cx, cy - 8 * s), (cx + 9 * s, cy + 3 * s), (cx, cy + 14 * s), (cx - 9 * s, cy + 3 * s)], fill=(255, 248, 210, 255))
        # Spiked boss pauldrons
        for side in (-1, 1):
            add_ink_poly(d, [(cx + side * 24 * s, cy - 34 * s), (cx + side * 52 * s, cy - 24 * s),
                             (cx + side * 48 * s, cy + 4 * s), (cx + side * 22 * s, cy - 2 * s)], armor_col, trim_col, 4 * s)
            add_ink_poly(d, [(cx + side * 38 * s, cy - 28 * s), (cx + side * 56 * s, cy - 60 * s), (cx + side * 24 * s, cy - 32 * s)], trim_col, OUTLINE, 3 * s)
        # Crowned horned skull helm
        add_ink_poly(d, [(cx - 20 * s, cy - 58 * s), (cx + 20 * s, cy - 58 * s), (cx + 18 * s, cy - 20 * s), (cx, cy - 12 * s), (cx - 18 * s, cy - 20 * s)],
                     armor_col, OUTLINE, 4 * s, hi_col, [(cx - 16 * s, cy - 54 * s), (cx + 2 * s, cy - 54 * s), (cx, cy - 18 * s), (cx - 14 * s, cy - 24 * s)])
        for side in (-1, 1):
            add_ink_poly(d, [(cx + side * 14 * s, cy - 50 * s), (cx + side * 44 * s, cy - 78 * s), (cx + side * 34 * s, cy - 42 * s), (cx + side * 16 * s, cy - 38 * s)],
                         glow_col, OUTLINE, 3 * s)
        d.polygon([(cx - 12 * s, cy - 42 * s), (cx - 2 * s, cy - 38 * s), (cx - 8 * s, cy - 32 * s)], fill=(255, 250, 178, 255))
        d.polygon([(cx + 12 * s, cy - 42 * s), (cx + 2 * s, cy - 38 * s), (cx + 8 * s, cy - 32 * s)], fill=(255, 250, 178, 255))
        # Colossal glowing double-headed hell axe
        d.line([(cx + 42 * s, cy + 44 * s), (cx + 60 * s, cy - 58 * s)], fill=trim_col, width=7 * s)
        add_ink_poly(d, [(cx + 58 * s, cy - 58 * s), (cx + 78 * s, cy - 42 * s), (cx + 74 * s, cy - 10 * s), (cx + 50 * s, cy - 22 * s)],
                     glow_col, OUTLINE, 3 * s, (255, 246, 200, 220), [(cx + 66 * s, cy - 48 * s), (cx + 76 * s, cy - 40 * s), (cx + 72 * s, cy - 16 * s), (cx + 64 * s, cy - 24 * s)])
        img.resize((132, 132), Image.Resampling.LANCZOS).save(os.path.join(out_dir, f"{name}_{frame}.png"), "PNG", optimize=True)


def polish_feature_graphic():
    fg_src = sorted(glob.glob(os.path.join(ARTIFACT_DIR, "feature_graphic_bg_*.jpg")))
    font_title_path = os.path.join(FONTS, "Cinzel-Bold.ttf")
    if not fg_src or not os.path.exists(font_title_path):
        return
    im = Image.open(fg_src[-1]).convert("RGB")
    tw, th = 1024, 500
    scale = max(tw / im.width, th / im.height)
    nw, nh = int(im.width * scale), int(im.height * scale)
    im = im.resize((nw, nh), Image.Resampling.LANCZOS)
    left, top = (nw - tw) // 2, (nh - th) // 2
    im = im.crop((left, top, left + tw, top + th))
    overlay = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    for y in range(220):
        alpha = int((1.0 - y / 220) * 155)
        od.line([(0, y), (tw, y)], fill=(8, 6, 18, alpha))
    im = Image.alpha_composite(im.convert("RGBA"), overlay)
    td = ImageDraw.Draw(im)
    f_big = ImageFont.truetype(font_title_path, 70)
    f_sub = ImageFont.truetype(font_title_path, 26)
    title = "DEMONFALL"
    sub = "LAST  BASTION"
    tx, ty = 46, 28
    bb = td.textbbox((0, 0), title, font=f_big)
    for dx, dy in [(-3, 4), (3, 4), (0, 6), (0, 2), (-2, -2), (2, -2)]:
        td.text((tx + dx, ty + dy), title, font=f_big, fill=(10, 6, 14, 240))
    td.text((tx, ty), title, font=f_big, fill=(252, 212, 108, 255))
    # Subtle gold divider rule matching exact title width
    line_y = ty + (bb[3] - bb[1]) + 28
    td.line([(tx + 2, line_y), (tx + (bb[2] - bb[0]) - 2, line_y)], fill=(235, 192, 92, 225), width=2)
    sb_x, sb_y = tx + 6, line_y + 10
    for dx, dy in [(-2, 2), (2, 2), (0, 3)]:
        td.text((sb_x + dx, sb_y + dy), sub, font=f_sub, fill=(10, 6, 14, 240))
    td.text((sb_x, sb_y), sub, font=f_sub, fill=(198, 226, 255, 255))
    im.convert("RGB").save(os.path.join(PLAY, "feature_graphic_1024x500.png"), "PNG", optimize=True)
    print("Polished feature_graphic_1024x500.png")


def main():
    slice_painted_demons()
    upgrade_shadow_demon()
    upgrade_flying_demon()
    upgrade_demon_priest()
    upgrade_boss("infernal_boss", (56, 30, 38, 255), (86, 48, 56, 255), (255, 92, 26, 255), (222, 178, 82, 255))
    upgrade_boss("boss_forest", (42, 60, 44, 255), (68, 92, 66, 255), (96, 246, 138, 255), (192, 168, 96, 255))
    upgrade_boss("boss_wasteland", (64, 30, 26, 255), (98, 48, 38, 255), (255, 144, 28, 255), (236, 194, 78, 255))
    upgrade_boss("boss_frozen", (38, 54, 84, 255), (66, 92, 132, 255), (108, 234, 255, 255), (208, 232, 255, 255))
    polish_feature_graphic()
    print("Sprite upgrade complete!")


if __name__ == "__main__":
    main()
