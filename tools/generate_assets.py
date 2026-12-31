#!/usr/bin/env python3
"""Generate cohesive, supersampled 2D dark-fantasy sprites, UI icons, backdrops,
app icons, splash screen, and Google Play feature graphic for Demonfall: Last Bastion.
All artwork generated here is 100% original procedural vector art + project key art.
"""
import math
import os
import random
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageEnhance

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ARTIFACT_DIR = os.environ.get("ARTIFACT_DIR", "")
TEX = os.path.join(ROOT, "assets", "textures")
FONTS = os.path.join(ROOT, "assets", "fonts")
PLAY = os.path.join(ROOT, "play_store")

for sub in ["backgrounds", "towers", "enemies", "projectiles", "vfx", "ui", "icons"]:
    os.makedirs(os.path.join(TEX, sub), exist_ok=True)
os.makedirs(os.path.join(ROOT, "assets", "icons"), exist_ok=True)
os.makedirs(PLAY, exist_ok=True)

OUTLINE = (18, 14, 22, 255)


def ss(size=128, scale=4):
    img = Image.new("RGBA", (size * scale, size * scale), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img), scale


def save_ss(img, path, size):
    out = img.resize((size, size), Image.Resampling.LANCZOS)
    out.save(path, "PNG", optimize=True)


def add_shadow(draw, cx, cy, rx, ry, alpha=110):
    draw.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=(8, 6, 14, alpha))


def draw_beveled_poly(draw, pts, fill, outline=OUTLINE, width=6):
    draw.polygon(pts, fill=fill, outline=outline)
    if width > 1:
        draw.line(pts + [pts[0]], fill=outline, width=width, joint="curve")


def draw_stone_base(draw, s, tier=1, accent=(180, 150, 95)):
    cx, cy = 64 * s, 96 * s
    add_shadow(draw, cx, cy + 10 * s, 50 * s, 20 * s, 145)
    # Tier-scaled stone plinth
    rim = (95, 86, 82, 255) if tier == 1 else ((115, 108, 106, 255) if tier == 2 else (136, 124, 102, 255))
    body = (62, 58, 62, 255) if tier == 1 else ((72, 68, 76, 255) if tier == 2 else (80, 72, 66, 255))
    top = (86, 82, 86, 255) if tier == 1 else ((98, 94, 104, 255) if tier == 2 else (112, 102, 92, 255))
    w = 42 * s if tier == 1 else (46 * s if tier == 2 else 50 * s)
    h = 16 * s if tier == 1 else (18 * s if tier == 2 else 20 * s)
    draw.ellipse([cx - w, cy - h + 8 * s, cx + w, cy + h + 8 * s], fill=body, outline=OUTLINE, width=4 * s)
    draw.rectangle([cx - w, cy - 8 * s, cx + w, cy + 8 * s], fill=body)
    draw.line([(cx - w, cy - 8 * s), (cx - w, cy + 8 * s)], fill=OUTLINE, width=4 * s)
    draw.line([(cx + w, cy - 8 * s), (cx + w, cy + 8 * s)], fill=OUTLINE, width=4 * s)
    draw.ellipse([cx - w, cy - h - 8 * s, cx + w, cy + h - 8 * s], fill=top, outline=OUTLINE, width=4 * s)
    # Inner decorative bevel ring
    draw.ellipse([cx - w + 7 * s, cy - h - 3 * s, cx + w - 7 * s, cy + h - 13 * s], outline=rim, width=2 * s)
    # Corner rivets / gold trim for tier 2/3
    count = 4 if tier == 1 else (6 if tier == 2 else 8)
    for i in range(count):
        ang = (i / count) * math.tau + 0.35
        rx = cx + math.cos(ang) * (w - 5 * s)
        ry = cy - 8 * s + math.sin(ang) * (h - 3 * s)
        col = accent + (255,) if tier >= 2 else (120, 114, 110, 255)
        r = 3 * s if tier < 3 else 3.8 * s
        draw.ellipse([rx - r, ry - r, rx + r, ry + r], fill=col, outline=OUTLINE, width=max(1, s))
    # Stone brick seams
    for ox in [-20, 0, 20]:
        draw.line([(cx + ox * s, cy + 2 * s), (cx + ox * s, cy + 16 * s)], fill=(38, 34, 42, 200), width=2 * s)


def make_build_pad():
    img, d, s = ss(128, 4)
    cx, cy = 64 * s, 64 * s
    add_shadow(d, cx, cy + 4 * s, 46 * s, 26 * s, 120)
    d.ellipse([cx - 44 * s, cy - 22 * s, cx + 44 * s, cy + 24 * s], fill=(48, 46, 52, 255), outline=OUTLINE, width=3 * s)
    d.ellipse([cx - 39 * s, cy - 19 * s, cx + 39 * s, cy + 19 * s], fill=(78, 76, 78, 255), outline=(145, 132, 102, 255), width=2 * s)
    d.ellipse([cx - 28 * s, cy - 13 * s, cx + 28 * s, cy + 13 * s], fill=(58, 60, 66, 255), outline=(110, 175, 220, 150), width=2 * s)
    # Cross rune markings
    d.line([(cx - 20 * s, cy), (cx + 20 * s, cy)], fill=(140, 205, 240, 170), width=2 * s)
    d.line([(cx, cy - 10 * s), (cx, cy + 10 * s)], fill=(140, 205, 240, 170), width=2 * s)
    d.ellipse([cx - 6 * s, cy - 3 * s, cx + 6 * s, cy + 3 * s], fill=(180, 230, 255, 210))
    save_ss(img, os.path.join(TEX, "towers", "build_pad.png"), 96)


def make_archer_tower(tier):
    img, d, s = ss(128, 4)
    cx = 64 * s
    accent = (195, 158, 86) if tier < 3 else (245, 208, 105)
    draw_stone_base(d, s, tier, accent)
    top_y = 42 * s if tier == 1 else (36 * s if tier == 2 else 28 * s)
    # Timber / stone shaft
    shaft_w = 24 * s if tier == 1 else (27 * s if tier == 2 else 30 * s)
    shaft_col = (118, 84, 52, 255) if tier == 1 else ((92, 92, 100, 255) if tier == 2 else (106, 98, 92, 255))
    hi_col = (146, 106, 66, 255) if tier == 1 else ((122, 122, 132, 255) if tier == 2 else (140, 128, 114, 255))
    draw_beveled_poly(d, [(cx - shaft_w, 86 * s), (cx - shaft_w + 5 * s, top_y + 16 * s),
                          (cx + shaft_w - 5 * s, top_y + 16 * s), (cx + shaft_w, 86 * s)], shaft_col, OUTLINE, 4 * s)
    # Highlight side
    d.polygon([(cx - shaft_w + 5 * s, 84 * s), (cx - shaft_w + 9 * s, top_y + 18 * s),
               (cx - 4 * s, top_y + 18 * s), (cx - 4 * s, 84 * s)], fill=hi_col)
    # Arrow slit window
    d.rounded_rectangle([cx - 4 * s, 58 * s, cx + 4 * s, 76 * s], radius=3 * s, fill=(24, 20, 28, 255), outline=OUTLINE, width=2 * s)
    if tier >= 2:
        # Banner drape
        d.polygon([(cx + 9 * s, top_y + 22 * s), (cx + 22 * s, top_y + 22 * s),
                   (cx + 22 * s, top_y + 44 * s), (cx + 15.5 * s, top_y + 38 * s), (cx + 9 * s, top_y + 44 * s)],
                  fill=(34, 88, 152, 255) if tier == 2 else (176, 38, 44, 255), outline=accent + (255,), width=2 * s)
    # Battlements platform
    pw = shaft_w + 8 * s
    d.rectangle([cx - pw, top_y + 4 * s, cx + pw, top_y + 18 * s], fill=hi_col, outline=OUTLINE, width=3 * s)
    merlons = 4 if tier == 1 else (5 if tier == 2 else 6)
    mw = (pw * 2) / (merlons * 2 - 1)
    for i in range(merlons):
        mx = cx - pw + i * 2 * mw
        d.rectangle([mx, top_y - 4 * s, mx + mw, top_y + 6 * s], fill=hi_col, outline=OUTLINE, width=2 * s)
    # Pointed slate roof for tier 2/3 or ranger figure on tier 1
    if tier == 1:
        # Hooded archer silhouette
        d.ellipse([cx - 9 * s, top_y - 18 * s, cx + 9 * s, top_y], fill=(42, 92, 62, 255), outline=OUTLINE, width=3 * s)
        d.arc([cx + 2 * s, top_y - 22 * s, cx + 22 * s, top_y + 2 * s], 250, 110, fill=(196, 146, 78, 255), width=4 * s)
    else:
        roof_col = (44, 82, 128, 255) if tier == 2 else (168, 42, 48, 255)
        roof_hi = (68, 116, 172, 255) if tier == 2 else (218, 72, 68, 255)
        draw_beveled_poly(d, [(cx - pw + 2 * s, top_y + 2 * s), (cx, top_y - 26 * s if tier == 2 else top_y - 30 * s),
                              (cx + pw - 2 * s, top_y + 2 * s)], roof_col, OUTLINE, 3 * s)
        d.polygon([(cx - pw + 8 * s, top_y), (cx, top_y - 23 * s if tier == 2 else top_y - 27 * s),
                   (cx - 2 * s, top_y)], fill=roof_hi)
        # Gold finial / ballista bow on top
        tip_y = top_y - 28 * s if tier == 2 else top_y - 30 * s
        d.ellipse([cx - 6 * s, tip_y - 6 * s, cx + 6 * s, tip_y + 6 * s], fill=accent + (255,), outline=OUTLINE, width=2 * s)
        if tier == 3:
            # Mounted gilded twin-bow arms
            d.line([(cx - 28 * s, top_y + 10 * s), (cx + 28 * s, top_y + 10 * s)], fill=accent + (255,), width=5 * s)
            d.ellipse([cx - 31 * s, top_y + 5 * s, cx - 23 * s, top_y + 15 * s], fill=(245, 224, 150, 255), outline=OUTLINE, width=2 * s)
            d.ellipse([cx + 23 * s, top_y + 5 * s, cx + 31 * s, top_y + 15 * s], fill=(245, 224, 150, 255), outline=OUTLINE, width=2 * s)
    save_ss(img, os.path.join(TEX, "towers", f"archer_{tier}.png"), 128)


def make_fire_tower(tier):
    img, d, s = ss(128, 4)
    cx = 64 * s
    accent = (242, 134, 48) if tier < 3 else (255, 198, 72)
    draw_stone_base(d, s, tier, accent)
    # Dark obsidian furnace body
    bw = 26 * s if tier == 1 else (30 * s if tier == 2 else 34 * s)
    top_y = 48 * s if tier == 1 else (40 * s if tier == 2 else 34 * s)
    draw_beveled_poly(d, [(cx - bw, 86 * s), (cx - bw + 8 * s, top_y),
                          (cx + bw - 8 * s, top_y), (cx + bw, 86 * s)], (54, 42, 46, 255), OUTLINE, 4 * s)
    # Magma grate veins
    for ox in [-12, 0, 12]:
        d.line([(cx + ox * s, 82 * s), (cx + ox * 0.7 * s, top_y + 12 * s)], fill=(255, 108, 30, 235), width=(3 + tier) * s)
    # Iron cauldron bowl
    bowl_w = bw + 6 * s
    d.chord([cx - bowl_w, top_y - 16 * s, cx + bowl_w, top_y + 22 * s], 0, 180, fill=(42, 36, 40, 255), outline=OUTLINE, width=3 * s)
    d.ellipse([cx - bowl_w, top_y - 6 * s, cx + bowl_w, top_y + 10 * s], fill=(220, 74, 24, 255), outline=accent + (255,), width=3 * s)
    # Roaring flame plume layers
    flame_h = 26 * s if tier == 1 else (34 * s if tier == 2 else 40 * s)
    pts_outer = [(cx - bowl_w * 0.75, top_y + 2 * s), (cx - 18 * s, top_y - flame_h * 0.6),
                 (cx - 8 * s, top_y - flame_h * 0.45), (cx, top_y - flame_h),
                 (cx + 10 * s, top_y - flame_h * 0.55), (cx + 20 * s, top_y - flame_h * 0.7),
                 (cx + bowl_w * 0.75, top_y + 2 * s)]
    d.polygon(pts_outer, fill=(238, 72, 22, 255), outline=(110, 22, 12, 200))
    pts_mid = [(cx - bowl_w * 0.45, top_y + 2 * s), (cx - 8 * s, top_y - flame_h * 0.5),
               (cx, top_y - flame_h * 0.78), (cx + 9 * s, top_y - flame_h * 0.42), (cx + bowl_w * 0.45, top_y + 2 * s)]
    d.polygon(pts_mid, fill=(255, 174, 42, 255))
    d.ellipse([cx - 10 * s, top_y - 16 * s, cx + 10 * s, top_y + 3 * s], fill=(255, 246, 195, 255))
    if tier >= 2:
        # Side mini braziers / dragon horns
        for side in [-1, 1]:
            hx = cx + side * (bw + 4 * s)
            d.polygon([(hx, top_y + 24 * s), (hx + side * 14 * s, top_y - 4 * s), (hx - side * 4 * s, top_y + 6 * s)],
                      fill=(74, 52, 48, 255), outline=OUTLINE, width=3 * s)
            if tier == 3:
                d.ellipse([hx + side * 8 * s - 6 * s, top_y - 10 * s, hx + side * 8 * s + 6 * s, top_y + 2 * s],
                          fill=(255, 206, 62, 255), outline=(220, 74, 24, 255), width=2 * s)
    save_ss(img, os.path.join(TEX, "towers", f"fire_{tier}.png"), 128)


def make_ice_tower(tier):
    img, d, s = ss(128, 4)
    cx = 64 * s
    accent = (120, 224, 255)
    draw_stone_base(d, s, tier, accent)
    # Frosted support pillars
    d.polygon([(cx - 28 * s, 86 * s), (cx - 18 * s, 52 * s), (cx + 18 * s, 52 * s), (cx + 28 * s, 86 * s)],
              fill=(58, 78, 104, 255), outline=OUTLINE, width=3 * s)
    # Faceted crystal obelisk
    h = 46 * s if tier == 1 else (56 * s if tier == 2 else 66 * s)
    w = 18 * s if tier == 1 else (22 * s if tier == 2 else 25 * s)
    by = 68 * s
    ty = by - h
    draw_beveled_poly(d, [(cx, ty), (cx + w, by - h * 0.35), (cx + w * 0.65, by), (cx - w * 0.65, by),
                          (cx - w, by - h * 0.35)], (78, 182, 232, 255), OUTLINE, 4 * s)
    # Bright left facet
    d.polygon([(cx, ty + 3 * s), (cx, by - 3 * s), (cx - w * 0.6, by - 3 * s), (cx - w + 4 * s, by - h * 0.35)],
              fill=(152, 236, 255, 255))
    # Specular glint core
    d.polygon([(cx, ty + 10 * s), (cx + 6 * s, by - h * 0.45), (cx, by - h * 0.25), (cx - 6 * s, by - h * 0.45)],
              fill=(232, 252, 255, 255))
    if tier >= 2:
        for side in [-1, 1]:
            sx = cx + side * 26 * s
            d.polygon([(sx, 82 * s), (sx + side * 10 * s, 44 * s if tier == 3 else 50 * s), (sx - side * 4 * s, 60 * s)],
                      fill=(108, 212, 248, 255), outline=OUTLINE, width=3 * s)
    if tier == 3:
        # Floating frost crown halo
        for i in range(6):
            ang = i * math.tau / 6
            px = cx + math.cos(ang) * 32 * s
            py = 38 * s + math.sin(ang) * 10 * s
            d.polygon([(px, py - 8 * s), (px + 5 * s, py), (px, py + 8 * s), (px - 5 * s, py)],
                      fill=(218, 248, 255, 255), outline=(64, 152, 212, 255), width=2 * s)
    save_ss(img, os.path.join(TEX, "towers", f"ice_{tier}.png"), 128)


def make_cannon_tower(tier):
    img, d, s = ss(128, 4)
    cx = 64 * s
    accent = (212, 168, 78)
    draw_stone_base(d, s, tier, accent)
    # Heavy armored bunker walls
    bw = 30 * s if tier == 1 else (34 * s if tier == 2 else 38 * s)
    d.rounded_rectangle([cx - bw, 52 * s, cx + bw, 88 * s], radius=8 * s, fill=(72, 70, 76, 255), outline=OUTLINE, width=4 * s)
    d.rounded_rectangle([cx - bw + 6 * s, 56 * s, cx + bw - 6 * s, 70 * s], radius=4 * s, fill=(98, 96, 104, 255))
    # Iron turret dome
    d.ellipse([cx - 24 * s, 32 * s, cx + 24 * s, 70 * s], fill=(56, 56, 64, 255), outline=OUTLINE, width=4 * s)
    d.ellipse([cx - 16 * s, 36 * s, cx + 8 * s, 56 * s], fill=(82, 82, 92, 255))
    # Brass cannon barrel angled right-up
    barrel_col = (108, 86, 62, 255) if tier == 1 else ((72, 74, 82, 255) if tier == 2 else (82, 74, 68, 255))
    d.polygon([(cx - 8 * s, 44 * s), (cx + 38 * s, 26 * s), (cx + 42 * s, 46 * s), (cx - 4 * s, 60 * s)],
              fill=barrel_col, outline=OUTLINE, width=4 * s)
    # Barrel muzzle ring & dark bore
    d.ellipse([cx + 31 * s, 25 * s, cx + 47 * s, 47 * s], fill=accent + (255,), outline=OUTLINE, width=3 * s)
    d.ellipse([cx + 35 * s, 29 * s, cx + 44 * s, 43 * s], fill=(22, 18, 22, 255))
    if tier >= 2:
        # Stacked iron cannonballs
        for bx, by in [(-24, 78), (-14, 78), (-19, 70)]:
            d.ellipse([cx + (bx - 5) * s, (by - 5) * s, cx + (bx + 5) * s, (by + 5) * s],
                      fill=(38, 38, 44, 255), outline=OUTLINE, width=2 * s)
    if tier == 3:
        # Glowing rune band + twin gilded blast shield
        d.line([(cx + 12 * s, 36 * s), (cx + 18 * s, 54 * s)], fill=(255, 168, 52, 255), width=5 * s)
        d.polygon([(cx - 38 * s, 44 * s), (cx - 26 * s, 32 * s), (cx - 26 * s, 72 * s), (cx - 38 * s, 66 * s)],
                  fill=accent + (255,), outline=OUTLINE, width=3 * s)
    save_ss(img, os.path.join(TEX, "towers", f"cannon_{tier}.png"), 128)


def make_lightning_tower(tier):
    img, d, s = ss(128, 4)
    cx = 64 * s
    accent = (164, 134, 255)
    draw_stone_base(d, s, tier, accent)
    # Dark steel spire legs
    for ox in [-18, 18]:
        d.line([(cx + ox * s, 86 * s), (cx, 26 * s)], fill=(78, 82, 108, 255), width=6 * s)
    d.polygon([(cx - 12 * s, 86 * s), (cx - 5 * s, 30 * s), (cx + 5 * s, 30 * s), (cx + 12 * s, 86 * s)],
              fill=(54, 58, 86, 255), outline=OUTLINE, width=3 * s)
    # Copper tesla coils
    coils = 2 if tier == 1 else (3 if tier == 2 else 4)
    for i in range(coils):
        cy = 68 * s - i * 11 * s
        cw = 22 * s - i * 2.5 * s
        d.rounded_rectangle([cx - cw, cy - 4 * s, cx + cw, cy + 4 * s], radius=4 * s,
                            fill=(112, 178, 255, 255) if i % 2 == 0 else (186, 128, 255, 255), outline=OUTLINE, width=2 * s)
    # Top plasma orb
    oy = 26 * s if tier < 3 else 22 * s
    orad = 11 * s if tier == 1 else (14 * s if tier == 2 else 17 * s)
    d.ellipse([cx - orad - 4 * s, oy - orad - 4 * s, cx + orad + 4 * s, oy + orad + 4 * s], fill=(118, 198, 255, 90))
    d.ellipse([cx - orad, oy - orad, cx + orad, oy + orad], fill=(138, 224, 255, 255), outline=OUTLINE, width=3 * s)
    d.ellipse([cx - orad * 0.55, oy - orad * 0.55, cx + orad * 0.55, oy + orad * 0.55], fill=(242, 250, 255, 255))
    # Jagged electric arc sparks
    d.line([(cx - orad - 8 * s, oy - 4 * s), (cx - orad - 18 * s, oy - 12 * s), (cx - orad - 12 * s, oy - 2 * s)],
           fill=(206, 240, 255, 255), width=3 * s)
    d.line([(cx + orad + 6 * s, oy + 2 * s), (cx + orad + 18 * s, oy - 8 * s), (cx + orad + 14 * s, oy + 8 * s)],
           fill=(208, 168, 255, 255), width=3 * s)
    if tier == 3:
        for side in [-1, 1]:
            d.line([(cx + side * 28 * s, 82 * s), (cx + side * 26 * s, 40 * s)], fill=(96, 102, 138, 255), width=5 * s)
            d.ellipse([cx + side * 26 * s - 7 * s, 32 * s, cx + side * 26 * s + 7 * s, 46 * s],
                      fill=(192, 152, 255, 255), outline=OUTLINE, width=2 * s)
    save_ss(img, os.path.join(TEX, "towers", f"lightning_{tier}.png"), 128)


def make_holy_tower(tier):
    img, d, s = ss(128, 4)
    cx = 64 * s
    accent = (255, 218, 98)
    draw_stone_base(d, s, tier, accent)
    # Marble sunlit obelisk
    w = 20 * s if tier == 1 else (23 * s if tier == 2 else 26 * s)
    ty = 34 * s if tier == 1 else (26 * s if tier == 2 else 18 * s)
    draw_beveled_poly(d, [(cx - w, 86 * s), (cx - w + 8 * s, ty + 14 * s), (cx, ty),
                          (cx + w - 8 * s, ty + 14 * s), (cx + w, 86 * s)], (232, 224, 206, 255), OUTLINE, 4 * s)
    # Gold central cross / radiant inlay
    d.rectangle([cx - 4 * s, ty + 18 * s, cx + 4 * s, 82 * s], fill=accent + (255,), outline=(146, 108, 32, 255), width=2 * s)
    d.rectangle([cx - 12 * s, ty + 30 * s, cx + 12 * s, ty + 38 * s], fill=accent + (255,), outline=(146, 108, 32, 255), width=2 * s)
    if tier >= 2:
        # Seraphic side wing buttresses
        for side in [-1, 1]:
            d.polygon([(cx + side * (w - 2 * s), 78 * s), (cx + side * (w + 18 * s), 44 * s),
                       (cx + side * (w + 12 * s), 76 * s)], fill=accent + (255,), outline=OUTLINE, width=3 * s)
    # Glowing solar halo ring at crown
    hr = 16 * s if tier == 1 else (22 * s if tier == 2 else 28 * s)
    d.ellipse([cx - hr, ty - 6 * s, cx + hr, ty + 14 * s], outline=(255, 232, 130, 230), width=4 * s)
    # Star diamond
    d.polygon([(cx, ty - 14 * s), (cx + 8 * s, ty - 2 * s), (cx, ty + 10 * s), (cx - 8 * s, ty - 2 * s)],
              fill=(255, 248, 208, 255), outline=accent + (255,), width=2 * s)
    if tier == 3:
        for i in range(8):
            ang = i * math.tau / 8
            d.line([(cx + math.cos(ang) * 14 * s, ty - 2 * s + math.sin(ang) * 14 * s),
                    (cx + math.cos(ang) * 30 * s, ty - 2 * s + math.sin(ang) * 30 * s)],
                   fill=(255, 238, 148, 210), width=3 * s)
    save_ss(img, os.path.join(TEX, "towers", f"holy_{tier}.png"), 128)


def make_portal_and_bastion():
    # Portal
    img, d, s = ss(160, 3)
    cx, cy = 80 * s, 84 * s
    add_shadow(d, cx, cy + 44 * s, 54 * s, 16 * s, 150)
    # Vortex glow layers
    for r, col in [(50, (98, 24, 132, 120)), (42, (162, 34, 118, 190)), (32, (238, 68, 48, 235)), (20, (255, 196, 98, 255)), (10, (32, 6, 38, 255))]:
        d.ellipse([cx - r * s, cy - r * 1.15 * s, cx + r * s, cy + r * 0.9 * s], fill=col)
    # Jagged obsidian demon gate arch
    d.arc([cx - 56 * s, cy - 64 * s, cx + 56 * s, cy + 56 * s], 180, 360, fill=(44, 34, 48, 255), width=18 * s)
    d.arc([cx - 56 * s, cy - 64 * s, cx + 56 * s, cy + 56 * s], 180, 360, fill=OUTLINE, width=4 * s)
    for side in [-1, 1]:
        px = cx + side * 48 * s
        d.polygon([(px - 10 * s, cy + 44 * s), (px + 10 * s, cy + 44 * s), (px + side * 14 * s, cy - 28 * s),
                   (px - side * 4 * s, cy - 16 * s)], fill=(48, 36, 52, 255), outline=OUTLINE, width=3 * s)
        d.ellipse([px - 5 * s, cy + 8 * s, px + 5 * s, cy + 20 * s], fill=(255, 78, 38, 255))
    save_ss(img, os.path.join(TEX, "vfx", "portal.png"), 128)

    # Bastion Castle Gatehouse
    img, d, s = ss(160, 3)
    cx, cy = 80 * s, 90 * s
    add_shadow(d, cx, cy + 40 * s, 68 * s, 20 * s, 160)
    # Twin flanking towers
    for side in [-1, 1]:
        tx = cx + side * 42 * s
        d.rectangle([tx - 18 * s, 24 * s, tx + 18 * s, 124 * s], fill=(92, 92, 102, 255), outline=OUTLINE, width=4 * s)
        d.rectangle([tx - 21 * s, 18 * s, tx + 21 * s, 32 * s], fill=(122, 122, 134, 255), outline=OUTLINE, width=3 * s)
        # Glowing blue brazier
        d.ellipse([tx - 9 * s, 4 * s, tx + 9 * s, 20 * s], fill=(96, 206, 255, 255), outline=(230, 250, 255, 255), width=2 * s)
        # Banner
        d.polygon([(tx - 7 * s, 48 * s), (tx + 7 * s, 48 * s), (tx + 7 * s, 76 * s), (tx, 68 * s), (tx - 7 * s, 76 * s)],
                  fill=(36, 98, 178, 255), outline=(242, 202, 92, 255), width=2 * s)
    # Central gate wall
    d.rectangle([cx - 28 * s, 40 * s, cx + 28 * s, 124 * s], fill=(108, 108, 118, 255), outline=OUTLINE, width=4 * s)
    # Gold arch gate
    d.rounded_rectangle([cx - 18 * s, 68 * s, cx + 18 * s, 126 * s], radius=18 * s, fill=(32, 34, 48, 255), outline=(232, 192, 92, 255), width=4 * s)
    # Radiant shield emblem above gate
    d.polygon([(cx, 44 * s), (cx + 12 * s, 50 * s), (cx + 10 * s, 64 * s), (cx, 72 * s), (cx - 10 * s, 64 * s), (cx - 12 * s, 50 * s)],
              fill=(72, 176, 245, 255), outline=(245, 212, 106, 255), width=3 * s)
    save_ss(img, os.path.join(TEX, "vfx", "bastion_gate.png"), 128)


# ===== ENEMIES (2 walk/flap frames each!) =====
def make_imp(frame):
    img, d, s = ss(96, 4)
    bob = -3 * s if frame == 1 else 2 * s
    cx, cy = 48 * s, 52 * s + bob
    add_shadow(d, 48 * s, 82 * s, 20 * s, 8 * s, 130)
    # Legs
    leg_off = 8 * s if frame == 0 else -8 * s
    d.line([(cx - 6 * s, cy + 12 * s), (cx - 6 * s - leg_off, 80 * s)], fill=(142, 28, 32, 255), width=6 * s)
    d.line([(cx + 6 * s, cy + 12 * s), (cx + 6 * s + leg_off, 80 * s)], fill=(178, 38, 42, 255), width=6 * s)
    # Tail
    d.line([(cx - 14 * s, cy + 10 * s), (cx - 28 * s, cy - 2 * s), (cx - 32 * s, cy + 8 * s)], fill=(168, 32, 36, 255), width=4 * s)
    # Torso
    d.ellipse([cx - 16 * s, cy - 4 * s, cx + 16 * s, cy + 20 * s], fill=(196, 44, 42, 255), outline=OUTLINE, width=4 * s)
    # Head + horns
    d.ellipse([cx - 15 * s, cy - 28 * s, cx + 17 * s, cy], fill=(224, 58, 48, 255), outline=OUTLINE, width=4 * s)
    d.polygon([(cx - 10 * s, cy - 24 * s), (cx - 22 * s, cy - 40 * s), (cx - 2 * s, cy - 26 * s)], fill=(232, 212, 168, 255), outline=OUTLINE, width=3 * s)
    d.polygon([(cx + 6 * s, cy - 24 * s), (cx + 22 * s, cy - 40 * s), (cx + 14 * s, cy - 20 * s)], fill=(232, 212, 168, 255), outline=OUTLINE, width=3 * s)
    # Glowing eyes & grin
    d.ellipse([cx + 1 * s, cy - 19 * s, cx + 9 * s, cy - 12 * s], fill=(255, 232, 82, 255))
    d.ellipse([cx - 9 * s, cy - 19 * s, cx - 2 * s, cy - 12 * s], fill=(255, 232, 82, 255))
    save_ss(img, os.path.join(TEX, "enemies", f"imp_{frame}.png"), 72)


def make_skeleton(frame):
    img, d, s = ss(96, 4)
    bob = -2 * s if frame == 1 else 2 * s
    cx, cy = 48 * s, 48 * s + bob
    add_shadow(d, 48 * s, 84 * s, 22 * s, 8 * s, 140)
    off = 7 * s if frame == 0 else -7 * s
    # Tattered crimson cape
    d.polygon([(cx - 14 * s, cy - 6 * s), (cx - 28 * s, cy + 24 * s), (cx - 6 * s, cy + 22 * s)], fill=(128, 28, 36, 255), outline=OUTLINE, width=3 * s)
    # Bone legs
    d.line([(cx - 7 * s, cy + 16 * s), (cx - 7 * s - off, 82 * s)], fill=(214, 208, 192, 255), width=5 * s)
    d.line([(cx + 7 * s, cy + 16 * s), (cx + 7 * s + off, 82 * s)], fill=(214, 208, 192, 255), width=5 * s)
    # Ribcage armor
    d.rounded_rectangle([cx - 14 * s, cy - 6 * s, cx + 14 * s, cy + 18 * s], radius=5 * s, fill=(92, 92, 102, 255), outline=OUTLINE, width=3 * s)
    # Skull + horned helm
    d.ellipse([cx - 14 * s, cy - 30 * s, cx + 14 * s, cy - 4 * s], fill=(230, 224, 206, 255), outline=OUTLINE, width=4 * s)
    d.chord([cx - 16 * s, cy - 36 * s, cx + 16 * s, cy - 12 * s], 180, 360, fill=(78, 82, 92, 255), outline=OUTLINE, width=3 * s)
    d.ellipse([cx - 7 * s, cy - 18 * s, cx - 1 * s, cy - 12 * s], fill=(82, 228, 255, 255))
    d.ellipse([cx + 2 * s, cy - 18 * s, cx + 8 * s, cy - 12 * s], fill=(82, 228, 255, 255))
    # Sword & shield
    d.line([(cx + 14 * s, cy + 6 * s), (cx + 34 * s, cy - 18 * s)], fill=(198, 206, 218, 255), width=5 * s)
    d.ellipse([cx - 26 * s, cy - 6 * s, cx - 6 * s, cy + 16 * s], fill=(104, 68, 48, 255), outline=(182, 152, 92, 255), width=3 * s)
    save_ss(img, os.path.join(TEX, "enemies", f"skeleton_{frame}.png"), 80)


def make_hell_hound(frame):
    img, d, s = ss(96, 4)
    bob = -3 * s if frame == 1 else 2 * s
    cx, cy = 48 * s, 56 * s + bob
    add_shadow(d, 48 * s, 82 * s, 30 * s, 9 * s, 145)
    off = 9 * s if frame == 0 else -9 * s
    # Four fast legs
    for lx, side in [(-18, -1), (-8, 1), (10, -1), (20, 1)]:
        d.line([(cx + lx * s, cy + 4 * s), (cx + lx * s + side * off, 80 * s)], fill=(42, 30, 32, 255), width=6 * s)
    # Sleek charcoal wolf body
    d.ellipse([cx - 28 * s, cy - 14 * s, cx + 22 * s, cy + 14 * s], fill=(48, 34, 38, 255), outline=OUTLINE, width=4 * s)
    # Glowing magma rib cracks
    for rx in [-14, -4, 6]:
        d.line([(cx + rx * s, cy - 6 * s), (cx + rx * s, cy + 8 * s)], fill=(255, 118, 28, 255), width=3 * s)
    # Flame mane
    d.polygon([(cx + 6 * s, cy - 14 * s), (cx - 4 * s, cy - 30 * s), (cx + 12 * s, cy - 24 * s), (cx + 18 * s, cy - 32 * s),
               (cx + 26 * s, cy - 10 * s)], fill=(255, 128, 24, 255), outline=OUTLINE, width=2 * s)
    # Head & glowing jaws
    d.polygon([(cx + 12 * s, cy - 18 * s), (cx + 38 * s, cy - 8 * s), (cx + 36 * s, cy + 4 * s), (cx + 14 * s, cy + 8 * s)],
              fill=(54, 36, 40, 255), outline=OUTLINE, width=4 * s)
    d.ellipse([cx + 20 * s, cy - 14 * s, cx + 28 * s, cy - 7 * s], fill=(255, 224, 68, 255))
    save_ss(img, os.path.join(TEX, "enemies", f"hell_hound_{frame}.png"), 76)


def make_armored_brute(frame):
    img, d, s = ss(112, 4)
    bob = -2 * s if frame == 1 else 2 * s
    cx, cy = 56 * s, 58 * s + bob
    add_shadow(d, 56 * s, 96 * s, 32 * s, 11 * s, 165)
    off = 6 * s if frame == 0 else -6 * s
    # Heavy boots
    d.rounded_rectangle([cx - 22 * s - off * 0.4, cy + 16 * s, cx - 4 * s - off * 0.4, 94 * s], radius=5 * s, fill=(58, 56, 66, 255), outline=OUTLINE, width=4 * s)
    d.rounded_rectangle([cx + 4 * s + off * 0.4, cy + 16 * s, cx + 22 * s + off * 0.4, 94 * s], radius=5 * s, fill=(58, 56, 66, 255), outline=OUTLINE, width=4 * s)
    # Massive iron torso
    d.rounded_rectangle([cx - 30 * s, cy - 22 * s, cx + 30 * s, cy + 24 * s], radius=12 * s, fill=(68, 70, 82, 255), outline=OUTLINE, width=4 * s)
    # Glowing crimson chest core
    d.ellipse([cx - 10 * s, cy - 6 * s, cx + 10 * s, cy + 12 * s], fill=(224, 52, 48, 255), outline=(146, 152, 168, 255), width=3 * s)
    # Spiked pauldrons
    for side in [-1, 1]:
        d.ellipse([cx + side * 26 * s - 16 * s, cy - 26 * s, cx + side * 26 * s + 16 * s, cy + 6 * s],
                  fill=(86, 90, 106, 255), outline=OUTLINE, width=4 * s)
        d.polygon([(cx + side * 30 * s, cy - 22 * s), (cx + side * 38 * s, cy - 42 * s), (cx + side * 18 * s, cy - 24 * s)],
                  fill=(188, 192, 206, 255), outline=OUTLINE, width=3 * s)
    # Helm & slit visor
    d.rounded_rectangle([cx - 14 * s, cy - 40 * s, cx + 14 * s, cy - 16 * s], radius=6 * s, fill=(80, 84, 98, 255), outline=OUTLINE, width=4 * s)
    d.rectangle([cx - 9 * s, cy - 30 * s, cx + 9 * s, cy - 24 * s], fill=(255, 118, 42, 255))
    # Giant warhammer
    d.line([(cx + 30 * s, cy + 18 * s), (cx + 42 * s, cy - 30 * s)], fill=(96, 70, 52, 255), width=6 * s)
    d.rounded_rectangle([cx + 28 * s, cy - 44 * s, cx + 52 * s, cy - 22 * s], radius=4 * s, fill=(116, 118, 134, 255), outline=OUTLINE, width=3 * s)
    save_ss(img, os.path.join(TEX, "enemies", f"armored_brute_{frame}.png"), 92)


def make_shadow_demon(frame):
    img, d, s = ss(96, 4)
    bob = -5 * s if frame == 1 else 3 * s
    cx, cy = 48 * s, 48 * s + bob
    add_shadow(d, 48 * s, 84 * s, 22 * s, 8 * s, 100)
    # Wispy cloak tails
    sway = 6 * s if frame == 0 else -6 * s
    d.polygon([(cx, cy - 34 * s), (cx + 22 * s, cy - 8 * s), (cx + 24 * s + sway, cy + 32 * s),
               (cx + 8 * s, cy + 20 * s), (cx + sway * 0.5, cy + 36 * s), (cx - 10 * s, cy + 20 * s),
               (cx - 24 * s + sway, cy + 30 * s), (cx - 22 * s, cy - 8 * s)],
              fill=(44, 24, 68, 235), outline=(146, 68, 228, 255), width=3 * s)
    # Shadow aura glow inside hood
    d.ellipse([cx - 11 * s, cy - 22 * s, cx + 11 * s, cy - 2 * s], fill=(18, 10, 28, 255))
    d.ellipse([cx - 6 * s, cy - 15 * s, cx - 1 * s, cy - 10 * s], fill=(255, 86, 224, 255))
    d.ellipse([cx + 2 * s, cy - 15 * s, cx + 7 * s, cy - 10 * s], fill=(255, 86, 224, 255))
    # Twin spectral daggers
    d.polygon([(cx + 16 * s, cy + 4 * s), (cx + 36 * s, cy - 8 * s), (cx + 20 * s, cy + 12 * s)], fill=(214, 128, 255, 255), outline=OUTLINE, width=2 * s)
    d.polygon([(cx - 16 * s, cy + 4 * s), (cx - 34 * s, cy + 12 * s), (cx - 18 * s, cy + 18 * s)], fill=(214, 128, 255, 255), outline=OUTLINE, width=2 * s)
    save_ss(img, os.path.join(TEX, "enemies", f"shadow_demon_{frame}.png"), 80)


def make_flying_demon(frame):
    img, d, s = ss(112, 4)
    cx, cy = 56 * s, 48 * s + (-4 * s if frame == 0 else 4 * s)
    add_shadow(d, 56 * s, 96 * s, 20 * s, 7 * s, 70)
    # Flapping bat wings!
    wing_y = cy - 34 * s if frame == 0 else cy + 18 * s
    for side in [-1, 1]:
        d.polygon([(cx + side * 8 * s, cy - 2 * s), (cx + side * 48 * s, wing_y),
                   (cx + side * 42 * s, wing_y + 24 * s), (cx + side * 26 * s, cy + 16 * s)],
                  fill=(118, 26, 48, 255), outline=OUTLINE, width=3 * s)
        d.line([(cx + side * 8 * s, cy - 2 * s), (cx + side * 48 * s, wing_y)], fill=(66, 22, 34, 255), width=4 * s)
    # Body & horns
    d.ellipse([cx - 16 * s, cy - 12 * s, cx + 16 * s, cy + 20 * s], fill=(154, 34, 48, 255), outline=OUTLINE, width=4 * s)
    d.ellipse([cx - 8 * s, cy - 2 * s, cx + 8 * s, cy + 12 * s], fill=(255, 134, 42, 255))
    d.ellipse([cx - 12 * s, cy - 28 * s, cx + 12 * s, cy - 6 * s], fill=(178, 42, 52, 255), outline=OUTLINE, width=4 * s)
    d.polygon([(cx - 8 * s, cy - 24 * s), (cx - 18 * s, cy - 40 * s), (cx - 2 * s, cy - 26 * s)], fill=(232, 206, 152, 255), outline=OUTLINE, width=2 * s)
    d.polygon([(cx + 8 * s, cy - 24 * s), (cx + 18 * s, cy - 40 * s), (cx + 2 * s, cy - 26 * s)], fill=(232, 206, 152, 255), outline=OUTLINE, width=2 * s)
    d.ellipse([cx - 6 * s, cy - 20 * s, cx - 1 * s, cy - 14 * s], fill=(255, 240, 96, 255))
    d.ellipse([cx + 1 * s, cy - 20 * s, cx + 6 * s, cy - 14 * s], fill=(255, 240, 96, 255))
    save_ss(img, os.path.join(TEX, "enemies", f"flying_demon_{frame}.png"), 88)


def make_demon_priest(frame):
    img, d, s = ss(96, 4)
    bob = -3 * s if frame == 1 else 2 * s
    cx, cy = 48 * s, 50 * s + bob
    add_shadow(d, 48 * s, 84 * s, 22 * s, 8 * s, 125)
    # Robed silhouette with gold trim
    d.polygon([(cx, cy - 24 * s), (cx + 18 * s, cy - 6 * s), (cx + 24 * s, 80 * s), (cx - 24 * s, 80 * s), (cx - 18 * s, cy - 6 * s)],
              fill=(38, 62, 48, 255), outline=OUTLINE, width=4 * s)
    d.line([(cx, cy - 10 * s), (cx, 78 * s)], fill=(224, 186, 86, 255), width=4 * s)
    # Horned bone mask
    d.ellipse([cx - 12 * s, cy - 30 * s, cx + 12 * s, cy - 6 * s], fill=(232, 220, 192, 255), outline=OUTLINE, width=3 * s)
    d.polygon([(cx - 10 * s, cy - 26 * s), (cx - 24 * s, cy - 42 * s), (cx - 2 * s, cy - 28 * s)], fill=(214, 178, 86, 255), outline=OUTLINE, width=2 * s)
    d.polygon([(cx + 10 * s, cy - 26 * s), (cx + 24 * s, cy - 42 * s), (cx + 2 * s, cy - 28 * s)], fill=(214, 178, 86, 255), outline=OUTLINE, width=2 * s)
    d.ellipse([cx - 6 * s, cy - 20 * s, cx - 1 * s, cy - 15 * s], fill=(86, 255, 146, 255))
    d.ellipse([cx + 1 * s, cy - 20 * s, cx + 6 * s, cy - 15 * s], fill=(86, 255, 146, 255))
    # Healing emerald staff
    d.line([(cx + 24 * s, 80 * s), (cx + 28 * s, cy - 26 * s)], fill=(122, 86, 48, 255), width=5 * s)
    r = 9 * s if frame == 0 else 11 * s
    d.ellipse([cx + 28 * s - r, cy - 26 * s - r, cx + 28 * s + r, cy - 26 * s + r], fill=(86, 255, 148, 255), outline=(220, 255, 228, 255), width=3 * s)
    save_ss(img, os.path.join(TEX, "enemies", f"demon_priest_{frame}.png"), 80)


def make_boss(name, body_col, glow_col, trim_col, frame):
    img, d, s = ss(160, 3)
    bob = -3 * s if frame == 1 else 2 * s
    cx, cy = 80 * s, 82 * s + bob
    add_shadow(d, 80 * s, 142 * s, 48 * s, 15 * s, 180)
    off = 6 * s if frame == 0 else -6 * s
    # Giant bat-fiend wings behind back
    wy = cy - 42 * s if frame == 0 else cy - 22 * s
    for side in [-1, 1]:
        d.polygon([(cx + side * 14 * s, cy - 22 * s), (cx + side * 72 * s, wy - 18 * s),
                   (cx + side * 66 * s, wy + 26 * s), (cx + side * 34 * s, cy + 10 * s)],
                  fill=(body_col[0] // 2, body_col[1] // 2, body_col[2] // 2, 255), outline=OUTLINE, width=4 * s)
    # Armored legs
    d.rounded_rectangle([cx - 32 * s - off * 0.4, cy + 20 * s, cx - 8 * s - off * 0.4, 138 * s], radius=8 * s, fill=body_col, outline=OUTLINE, width=4 * s)
    d.rounded_rectangle([cx + 8 * s + off * 0.4, cy + 20 * s, cx + 32 * s + off * 0.4, 138 * s], radius=8 * s, fill=body_col, outline=OUTLINE, width=4 * s)
    # Colossal horned chestplate
    d.rounded_rectangle([cx - 42 * s, cy - 30 * s, cx + 42 * s, cy + 32 * s], radius=16 * s, fill=body_col, outline=OUTLINE, width=5 * s)
    # Glowing core ribs
    d.polygon([(cx, cy - 18 * s), (cx + 22 * s, cy + 2 * s), (cx, cy + 24 * s), (cx - 22 * s, cy + 2 * s)],
              fill=glow_col, outline=trim_col, width=3 * s)
    # Pauldrons
    for side in [-1, 1]:
        d.ellipse([cx + side * 38 * s - 22 * s, cy - 36 * s, cx + side * 38 * s + 22 * s, cy + 8 * s],
                  fill=body_col, outline=trim_col, width=4 * s)
        d.polygon([(cx + side * 42 * s, cy - 32 * s), (cx + side * 56 * s, cy - 60 * s), (cx + side * 24 * s, cy - 34 * s)],
                  fill=trim_col, outline=OUTLINE, width=3 * s)
    # Head & colossal curved crown horns
    d.ellipse([cx - 22 * s, cy - 60 * s, cx + 22 * s, cy - 18 * s], fill=body_col, outline=OUTLINE, width=5 * s)
    d.polygon([(cx - 16 * s, cy - 52 * s), (cx - 46 * s, cy - 82 * s), (cx - 4 * s, cy - 56 * s)], fill=glow_col, outline=OUTLINE, width=3 * s)
    d.polygon([(cx + 16 * s, cy - 52 * s), (cx + 46 * s, cy - 82 * s), (cx + 4 * s, cy - 56 * s)], fill=glow_col, outline=OUTLINE, width=3 * s)
    d.ellipse([cx - 12 * s, cy - 44 * s, cx - 2 * s, cy - 34 * s], fill=(255, 248, 160, 255))
    d.ellipse([cx + 2 * s, cy - 44 * s, cx + 12 * s, cy - 34 * s], fill=(255, 248, 160, 255))
    # Double-headed hell axe
    d.line([(cx + 44 * s, cy + 36 * s), (cx + 60 * s, cy - 54 * s)], fill=trim_col, width=7 * s)
    d.polygon([(cx + 58 * s, cy - 58 * s), (cx + 76 * s, cy - 44 * s), (cx + 68 * s, cy - 16 * s), (cx + 50 * s, cy - 28 * s)],
              fill=glow_col, outline=OUTLINE, width=3 * s)
    save_ss(img, os.path.join(TEX, "enemies", f"{name}_{frame}.png"), 128)


def make_projectiles_and_vfx():
    # Arrow
    img, d, s = ss(48, 4)
    d.line([(8 * s, 24 * s), (38 * s, 24 * s)], fill=(198, 152, 88, 255), width=4 * s)
    d.polygon([(42 * s, 24 * s), (31 * s, 17 * s), (31 * s, 31 * s)], fill=(230, 238, 248, 255), outline=OUTLINE, width=2 * s)
    d.polygon([(6 * s, 24 * s), (15 * s, 17 * s), (15 * s, 31 * s)], fill=(242, 232, 212, 255))
    save_ss(img, os.path.join(TEX, "projectiles", "arrow.png"), 32)

    # Fireball
    img, d, s = ss(48, 4)
    d.ellipse([4 * s, 8 * s, 40 * s, 40 * s], fill=(238, 68, 22, 200))
    d.ellipse([12 * s, 12 * s, 42 * s, 36 * s], fill=(255, 168, 34, 255))
    d.ellipse([22 * s, 16 * s, 40 * s, 32 * s], fill=(255, 248, 198, 255))
    save_ss(img, os.path.join(TEX, "projectiles", "fireball.png"), 36)

    # Ice Shard
    img, d, s = ss(48, 4)
    d.polygon([(44 * s, 24 * s), (22 * s, 11 * s), (4 * s, 24 * s), (22 * s, 37 * s)],
              fill=(112, 218, 255, 255), outline=(42, 112, 168, 255), width=3 * s)
    d.polygon([(40 * s, 24 * s), (22 * s, 15 * s), (12 * s, 24 * s)], fill=(232, 252, 255, 255))
    save_ss(img, os.path.join(TEX, "projectiles", "ice.png"), 36)

    # Cannonball
    img, d, s = ss(48, 4)
    d.ellipse([8 * s, 8 * s, 40 * s, 40 * s], fill=(42, 42, 50, 255), outline=OUTLINE, width=4 * s)
    d.ellipse([14 * s, 13 * s, 26 * s, 25 * s], fill=(122, 124, 136, 255))
    save_ss(img, os.path.join(TEX, "projectiles", "cannon.png"), 32)

    # Holy Lance
    img, d, s = ss(64, 4)
    d.polygon([(60 * s, 32 * s), (36 * s, 18 * s), (4 * s, 32 * s), (36 * s, 46 * s)], fill=(255, 218, 86, 255))
    d.polygon([(54 * s, 32 * s), (34 * s, 24 * s), (16 * s, 32 * s), (34 * s, 40 * s)], fill=(255, 252, 224, 255))
    save_ss(img, os.path.join(TEX, "projectiles", "holy.png"), 44)

    # Soft radial glow
    glow = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    px = glow.load()
    for y in range(128):
        for x in range(128):
            dist = math.hypot(x - 63.5, y - 63.5) / 63.5
            a = int((max(0.0, 1.0 - dist) ** 2.1) * 255)
            px[x, y] = (255, 255, 255, a)
    glow.save(os.path.join(TEX, "vfx", "glow_soft.png"), "PNG")

    # Shock ring
    img, d, s = ss(128, 2)
    d.ellipse([10 * s, 10 * s, 118 * s, 118 * s], outline=(255, 255, 255, 240), width=7 * s)
    d.ellipse([20 * s, 20 * s, 108 * s, 108 * s], outline=(255, 255, 255, 110), width=3 * s)
    save_ss(img, os.path.join(TEX, "vfx", "ring_shock.png"), 128)

    # Rune circle
    img, d, s = ss(160, 2)
    cx, cy = 80 * s, 80 * s
    d.ellipse([cx - 72 * s, cy - 72 * s, cx + 72 * s, cy + 72 * s], outline=(255, 255, 255, 220), width=4 * s)
    d.ellipse([cx - 58 * s, cy - 58 * s, cx + 58 * s, cy + 58 * s], outline=(255, 255, 255, 160), width=2 * s)
    pts = [(cx + math.cos(i * math.tau / 6) * 58 * s, cy + math.sin(i * math.tau / 6) * 58 * s) for i in range(6)]
    d.polygon([pts[0], pts[2], pts[4]], outline=(255, 255, 255, 210), width=3 * s)
    d.polygon([pts[1], pts[3], pts[5]], outline=(255, 255, 255, 210), width=3 * s)
    save_ss(img, os.path.join(TEX, "vfx", "rune_circle.png"), 160)


def make_ui_icons():
    def icon_canvas():
        return ss(64, 4)

    # Gold coin
    img, d, s = icon_canvas()
    d.ellipse([6 * s, 6 * s, 58 * s, 58 * s], fill=(228, 174, 46, 255), outline=OUTLINE, width=4 * s)
    d.ellipse([13 * s, 13 * s, 51 * s, 51 * s], fill=(252, 214, 88, 255), outline=(176, 122, 24, 255), width=3 * s)
    d.polygon([(32 * s, 18 * s), (40 * s, 32 * s), (32 * s, 46 * s), (24 * s, 32 * s)], fill=(255, 242, 168, 255))
    save_ss(img, os.path.join(TEX, "ui", "icon_gold.png"), 48)

    # Soul Crystal
    img, d, s = icon_canvas()
    d.polygon([(32 * s, 4 * s), (52 * s, 26 * s), (32 * s, 60 * s), (12 * s, 26 * s)],
              fill=(162, 86, 245, 255), outline=OUTLINE, width=4 * s)
    d.polygon([(32 * s, 8 * s), (32 * s, 54 * s), (16 * s, 26 * s)], fill=(214, 152, 255, 255))
    d.polygon([(32 * s, 14 * s), (40 * s, 26 * s), (32 * s, 38 * s), (24 * s, 26 * s)], fill=(246, 224, 255, 255))
    save_ss(img, os.path.join(TEX, "ui", "icon_crystal.png"), 48)

    # Heart / Bastion Life
    img, d, s = icon_canvas()
    d.polygon([(32 * s, 56 * s), (8 * s, 30 * s), (16 * s, 10 * s), (32 * s, 22 * s), (48 * s, 10 * s), (56 * s, 30 * s)],
              fill=(218, 48, 62, 255), outline=OUTLINE, width=4 * s)
    d.ellipse([12 * s, 14 * s, 28 * s, 28 * s], fill=(255, 114, 118, 200))
    save_ss(img, os.path.join(TEX, "ui", "icon_heart.png"), 48)

    # Skull (Wave/Enemies)
    img, d, s = icon_canvas()
    d.ellipse([12 * s, 8 * s, 52 * s, 46 * s], fill=(226, 220, 206, 255), outline=OUTLINE, width=4 * s)
    d.rectangle([20 * s, 40 * s, 44 * s, 54 * s], fill=(216, 208, 194, 255), outline=OUTLINE, width=3 * s)
    d.ellipse([19 * s, 22 * s, 29 * s, 34 * s], fill=(32, 24, 34, 255))
    d.ellipse([35 * s, 22 * s, 45 * s, 34 * s], fill=(32, 24, 34, 255))
    save_ss(img, os.path.join(TEX, "ui", "icon_skull.png"), 48)

    # Star on & off
    for name, fill in [("icon_star_on.png", (255, 208, 64, 255)), ("icon_star_off.png", (62, 62, 74, 255))]:
        img, d, s = icon_canvas()
        pts = []
        for i in range(10):
            r = 26 * s if i % 2 == 0 else 11 * s
            a = -math.pi / 2 + i * math.pi / 5
            pts.append((32 * s + math.cos(a) * r, 34 * s + math.sin(a) * r))
        draw_beveled_poly(d, pts, fill, OUTLINE, 4 * s)
        save_ss(img, os.path.join(TEX, "ui", name), 48)

    # Ability Icons: Holy, Freeze, Meteor
    img, d, s = ss(96, 3)
    d.rounded_rectangle([4 * s, 4 * s, 92 * s, 92 * s], radius=16 * s, fill=(68, 48, 22, 255), outline=(245, 206, 92, 255), width=4 * s)
    for i in range(8):
        a = i * math.tau / 8
        d.line([(48 * s, 48 * s), (48 * s + math.cos(a) * 34 * s, 48 * s + math.sin(a) * 34 * s)], fill=(255, 232, 128, 255), width=5 * s)
    d.ellipse([26 * s, 26 * s, 70 * s, 70 * s], fill=(255, 246, 198, 255), outline=(245, 194, 52, 255), width=4 * s)
    save_ss(img, os.path.join(TEX, "ui", "ability_holy.png"), 64)

    img, d, s = ss(96, 3)
    d.rounded_rectangle([4 * s, 4 * s, 92 * s, 92 * s], radius=16 * s, fill=(22, 54, 78, 255), outline=(128, 228, 255, 255), width=4 * s)
    for i in range(6):
        a = i * math.tau / 6
        ex, ey = 48 * s + math.cos(a) * 30 * s, 48 * s + math.sin(a) * 30 * s
        d.line([(48 * s, 48 * s), (ex, ey)], fill=(214, 248, 255, 255), width=5 * s)
        d.line([(48 * s + math.cos(a) * 18 * s, 48 * s + math.sin(a) * 18 * s),
                (48 * s + math.cos(a + 0.45) * 28 * s, 48 * s + math.sin(a + 0.45) * 28 * s)], fill=(142, 226, 255, 255), width=3 * s)
        d.line([(48 * s + math.cos(a) * 18 * s, 48 * s + math.sin(a) * 18 * s),
                (48 * s + math.cos(a - 0.45) * 28 * s, 48 * s + math.sin(a - 0.45) * 28 * s)], fill=(142, 226, 255, 255), width=3 * s)
    save_ss(img, os.path.join(TEX, "ui", "ability_freeze.png"), 64)

    img, d, s = ss(96, 3)
    d.rounded_rectangle([4 * s, 4 * s, 92 * s, 92 * s], radius=16 * s, fill=(68, 24, 22, 255), outline=(255, 134, 48, 255), width=4 * s)
    d.polygon([(78 * s, 14 * s), (22 * s, 52 * s), (44 * s, 74 * s)], fill=(242, 86, 26, 255))
    d.ellipse([18 * s, 42 * s, 54 * s, 78 * s], fill=(92, 46, 36, 255), outline=(255, 184, 58, 255), width=4 * s)
    d.ellipse([26 * s, 50 * s, 40 * s, 64 * s], fill=(255, 232, 132, 255))
    save_ss(img, os.path.join(TEX, "ui", "ability_meteor.png"), 64)


def copy_and_process_key_art():
    if not ARTIFACT_DIR:
        return
    import glob

    def latest(prefix):
        matches = sorted(glob.glob(os.path.join(ARTIFACT_DIR, f"{prefix}_*.jpg")))
        if not matches:
            matches = sorted(glob.glob(os.path.join(ARTIFACT_DIR, f"{prefix}_*.png")))
        return matches[-1] if matches else None

    mapping = [
        ("menu_bg", os.path.join(TEX, "backgrounds", "menu_bg.jpg"), (1280, 720)),
        ("bg_cursed_forest", os.path.join(TEX, "backgrounds", "bg_cursed_forest.jpg"), (1280, 720)),
        ("bg_burning_wasteland", os.path.join(TEX, "backgrounds", "bg_burning_wasteland.jpg"), (1280, 720)),
        ("bg_frozen_underworld", os.path.join(TEX, "backgrounds", "bg_frozen_underworld.jpg"), (1280, 720)),
        ("campaign_map_bg", os.path.join(TEX, "backgrounds", "campaign_map_bg.jpg"), (1280, 720)),
    ]
    for prefix, dest, size in mapping:
        src = latest(prefix)
        if src:
            im = Image.open(src).convert("RGB").resize(size, Image.Resampling.LANCZOS)
            im.save(dest, "JPEG", quality=88, optimize=True)
            print("Saved", dest)

    # App icon + Play Store 512 + Android mipmap sizes
    icon_src = latest("app_icon")
    if icon_src:
        im = Image.open(icon_src).convert("RGBA")
        for sz in [512, 192, 144, 96, 72, 48]:
            out = im.resize((sz, sz), Image.Resampling.LANCZOS)
            if sz == 512:
                out.convert("RGB").save(os.path.join(PLAY, "icon_512.png"), "PNG", optimize=True)
            out.save(os.path.join(ROOT, "assets", "icons", f"icon_{sz}.png"), "PNG", optimize=True)
        # Adaptive icon foreground (432x432 padded inside safe zone)
        fg = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
        scaled = im.resize((360, 360), Image.Resampling.LANCZOS)
        fg.paste(scaled, (36, 36), scaled)
        fg.save(os.path.join(ROOT, "assets", "icons", "icon_foreground.png"), "PNG", optimize=True)
        print("Saved app icons")

    # Feature graphic 1024x500 (exact Play Store dimensions, RGB PNG) + Splash screen
    fg_src = latest("feature_graphic_bg")
    font_title_path = os.path.join(FONTS, "Cinzel-Bold.ttf")
    if fg_src:
        im = Image.open(fg_src).convert("RGB")
        # Cover crop to 1024x500
        tw, th = 1024, 500
        scale = max(tw / im.width, th / im.height)
        nw, nh = int(im.width * scale), int(im.height * scale)
        im = im.resize((nw, nh), Image.Resampling.LANCZOS)
        left, top = (nw - tw) // 2, (nh - th) // 2
        im = im.crop((left, top, left + tw, top + th))
        # Subtle dark gradient vignette on top-left so title pops cleanly
        overlay = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
        od = ImageDraw.Draw(overlay)
        for y in range(210):
            alpha = int((1.0 - y / 210) * 145)
            od.line([(0, y), (tw, y)], fill=(8, 6, 18, alpha))
        im = Image.alpha_composite(im.convert("RGBA"), overlay)
        td = ImageDraw.Draw(im)
        if os.path.exists(font_title_path):
            f_big = ImageFont.truetype(font_title_path, 72)
            f_sub = ImageFont.truetype(font_title_path, 28)
            title = "DEMONFALL"
            sub = "LAST BASTION"
            bbox = td.textbbox((0, 0), title, font=f_big)
            tx = 48
            ty = 34
            # Outer dark drop shadow + gold bevel
            for dx, dy in [(-3, 4), (3, 4), (0, 6), (0, 2)]:
                td.text((tx + dx, ty + dy), title, font=f_big, fill=(10, 6, 14, 235))
            td.text((tx, ty), title, font=f_big, fill=(252, 212, 108, 255))
            sb_x = tx + 6
            sb_y = ty + (bbox[3] - bbox[1]) + 10
            for dx, dy in [(-2, 2), (2, 2), (0, 3)]:
                td.text((sb_x + dx, sb_y + dy), sub, font=f_sub, fill=(10, 6, 14, 235))
            td.text((sb_x, sb_y), sub, font=f_sub, fill=(198, 224, 255, 255))
        im.convert("RGB").save(os.path.join(PLAY, "feature_graphic_1024x500.png"), "PNG", optimize=True)
        print("Saved feature_graphic_1024x500.png")

    # Splash screen (1280x720)
    menu_src = latest("menu_bg")
    if menu_src and os.path.exists(font_title_path):
        sp = Image.open(menu_src).convert("RGB").resize((1280, 720), Image.Resampling.LANCZOS)
        sp = ImageEnhance.Brightness(sp).enhance(0.55).convert("RGBA")
        td = ImageDraw.Draw(sp)
        f_big = ImageFont.truetype(font_title_path, 96)
        f_sub = ImageFont.truetype(font_title_path, 34)
        for text, font, y, col in [("DEMONFALL", f_big, 255, (252, 214, 104, 255)), ("LAST BASTION", f_sub, 368, (186, 224, 255, 255))]:
            bb = td.textbbox((0, 0), text, font=font)
            x = (1280 - (bb[2] - bb[0])) // 2
            for dx, dy in [(-4, 5), (4, 5), (0, 7)]:
                td.text((x + dx, y + dy), text, font=font, fill=(6, 4, 12, 240))
            td.text((x, y), text, font=font, fill=col)
        sp.convert("RGB").save(os.path.join(TEX, "backgrounds", "splash.jpg"), "JPEG", quality=88, optimize=True)
        print("Saved splash.jpg")


def main():
    make_build_pad()
    for t in (1, 2, 3):
        make_archer_tower(t)
        make_fire_tower(t)
        make_ice_tower(t)
        make_cannon_tower(t)
        make_lightning_tower(t)
        make_holy_tower(t)
    make_portal_and_bastion()
    for f in (0, 1):
        make_imp(f)
        make_skeleton(f)
        make_hell_hound(f)
        make_armored_brute(f)
        make_shadow_demon(f)
        make_flying_demon(f)
        make_demon_priest(f)
        make_boss("infernal_boss", (62, 34, 42, 255), (255, 92, 26, 255), (218, 174, 78, 255), f)
        make_boss("boss_forest", (46, 62, 44, 255), (96, 244, 138, 255), (186, 164, 92, 255), f)
        make_boss("boss_wasteland", (68, 34, 28, 255), (255, 132, 24, 255), (232, 188, 72, 255), f)
        make_boss("boss_frozen", (42, 58, 88, 255), (108, 232, 255, 255), (206, 230, 255, 255), f)
    make_projectiles_and_vfx()
    make_ui_icons()
    copy_and_process_key_art()
    print("Asset generation complete!")


if __name__ == "__main__":
    main()
