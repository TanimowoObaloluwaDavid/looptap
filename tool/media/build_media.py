"""Builds LoopTap's README artwork, screenshots companion graphics, and demo video.

Usage:
    python tool/media/build_media.py static
    python tool/media/build_media.py video
    python tool/media/build_media.py all

Requires Pillow, numpy, and ffmpeg on PATH. Screenshots themselves are rendered
from the real Flutter UI with:
    flutter test tool/screenshots/capture_screens_test.dart
"""

from __future__ import annotations

import math
import shutil
import subprocess
import sys
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
IMG_DIR = ROOT / "docs" / "images"
SHOT_DIR = IMG_DIR / "screenshots"
DEMO_DIR = ROOT / "docs" / "demo"
FONT_SPACE = ROOT / "assets" / "fonts" / "SpaceGrotesk.ttf"
FONT_MONO = ROOT / "assets" / "fonts" / "JetBrainsMono.ttf"

# Palette (matches lib/theme/app_theme.dart)
BG_TOP = (11, 12, 16)
BG_BOTTOM = (20, 21, 27)
PANEL = (24, 26, 33)
PANEL_HIGH = (30, 33, 42)
LINE = (48, 53, 65)
TEXT = (245, 241, 232)
MUTED = (154, 159, 171)
FAINT = (105, 110, 122)
ORANGE = (255, 107, 61)
ORANGE_BRIGHT = (255, 154, 99)
ORANGE_DARK = (240, 78, 34)
MINT = (158, 231, 192)
RED = (255, 77, 61)
INK = (21, 23, 29)


# ---------------------------------------------------------------------------
# Text and shape helpers
# ---------------------------------------------------------------------------


@lru_cache(maxsize=512)
def font(kind: str, size: int, weight: str = "Regular") -> ImageFont.FreeTypeFont:
    path = FONT_SPACE if kind == "space" else FONT_MONO
    f = ImageFont.truetype(str(path), size)
    try:
        f.set_variation_by_name(weight)
    except Exception:
        pass
    return f


def _rgba(color, alpha=255):
    if len(color) == 4:
        return color
    return (*color, alpha)


def tracked_width(text: str, f: ImageFont.FreeTypeFont, tracking: float) -> float:
    if not text:
        return 0.0
    return sum(f.getlength(ch) for ch in text) + tracking * (len(text) - 1)


def draw_tracked(
    img: Image.Image,
    xy: tuple[float, float],
    text: str,
    f: ImageFont.FreeTypeFont,
    fill,
    tracking: float = 0.0,
    align: str = "left",
) -> float:
    """Draws text with manual letter spacing. xy is the baseline position."""
    d = ImageDraw.Draw(img)
    w = tracked_width(text, f, tracking)
    x, y = xy
    if align == "center":
        x -= w / 2
    elif align == "right":
        x -= w
    for ch in text:
        d.text((x, y), ch, font=f, fill=_rgba(fill), anchor="ls")
        x += f.getlength(ch) + tracking
    return w


def text(
    img: Image.Image,
    xy: tuple[float, float],
    value: str,
    f: ImageFont.FreeTypeFont,
    fill,
    anchor: str = "la",
):
    ImageDraw.Draw(img).text((xy[0], xy[1]), value, font=f, fill=_rgba(fill), anchor=anchor)


def gradient_round_rect(
    img: Image.Image,
    box: tuple[int, int, int, int],
    radius: int,
    top: tuple[int, int, int],
    bottom: tuple[int, int, int],
    outline: tuple[int, int, int] | None = None,
    outline_alpha: int = 255,
    width: int = 1,
    horizontal: bool = False,
):
    x0, y0, x1, y1 = box
    w, h = x1 - x0, y1 - y0
    if horizontal:
        t = np.linspace(0, 1, w)[None, :, None]
    else:
        t = np.linspace(0, 1, h)[:, None, None]
    arr = np.array(top, float)[None, None, :] * (1 - t) + np.array(bottom, float)[None, None, :] * t
    arr = np.broadcast_to(arr, (h, w, 3)).astype(np.uint8)
    grad = Image.fromarray(arr).convert("RGBA")
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, w - 1, h - 1), radius=radius, fill=255)
    layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    layer.paste(grad, (0, 0), mask)
    img.alpha_composite(layer, (x0, y0))
    if outline is not None:
        overlay = Image.new("RGBA", img.size, (0, 0, 0, 0))
        ImageDraw.Draw(overlay).rounded_rectangle(
            box, radius=radius, outline=_rgba(outline, outline_alpha), width=width
        )
        img.alpha_composite(overlay)


def panel(
    img: Image.Image,
    box: tuple[int, int, int, int],
    radius: int,
    fill=(24, 26, 33, 255),
    outline=(48, 53, 65, 255),
    width: int = 1,
    shadow: int = 0,
    shadow_alpha: int = 130,
):
    if shadow:
        add_shadow(img, box, radius, blur=shadow, alpha=shadow_alpha)
    overlay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(overlay).rounded_rectangle(
        box, radius=radius, fill=fill, outline=outline, width=width
    )
    img.alpha_composite(overlay)


def add_shadow(
    img: Image.Image,
    box: tuple[int, int, int, int],
    radius: int,
    blur: int = 26,
    alpha: int = 130,
    offset: tuple[int, int] = (0, 14),
):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).rounded_rectangle(
        (box[0] + offset[0], box[1] + offset[1], box[2] + offset[0], box[3] + offset[1]),
        radius=radius,
        fill=(0, 0, 0, alpha),
    )
    layer = layer.filter(ImageFilter.GaussianBlur(blur))
    img.alpha_composite(layer)


def background(
    w: int,
    h: int,
    glows: list[tuple[float, float, float, tuple[int, int, int], float]],
    dots: bool = True,
    dot_step: int = 34,
    dot_alpha: int = 18,
) -> Image.Image:
    t = np.linspace(0, 1, h)[:, None, None]
    arr = np.array(BG_TOP, float)[None, None, :] * (1 - t) + np.array(BG_BOTTOM, float)[None, None, :] * t
    arr = np.broadcast_to(arr, (h, w, 3)).astype(float).copy()
    yy, xx = np.mgrid[0:h, 0:w]
    for cx, cy, radius, color, strength in glows:
        d = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) / radius
        falloff = np.clip(1 - d, 0, 1) ** 2.2
        arr += falloff[..., None] * np.array(color, float)[None, None, :] * strength
    arr = np.clip(arr, 0, 255).astype(np.uint8)
    img = Image.fromarray(arr).convert("RGBA")
    if dots:
        overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(overlay)
        for gy in range(18, h, dot_step):
            for gx in range(18, w, dot_step):
                d.ellipse((gx - 1, gy - 1, gx + 1, gy + 1), fill=(255, 255, 255, dot_alpha))
        img.alpha_composite(overlay)
    return img


def brand_mark(size: int) -> Image.Image:
    """LoopTap's in-app brand mark: orange rounded square, two ink loop arcs, one dot."""
    s = size * 4
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    gradient_round_rect(
        img,
        (0, 0, s, s),
        int(s * 0.3),
        ORANGE_BRIGHT,
        ORANGE_DARK,
        horizontal=True,
    )
    d = ImageDraw.Draw(img)
    cx = cy = s / 2
    r = s * 0.255
    w = max(2, int(round(s * 0.085)))
    bbox = (cx - r, cy - r, cx + r, cy + r)
    for start, sweep in ((-129.6, 189.0), (50.4, 189.0)):
        d.arc(bbox, start=start, end=start + sweep, fill=_rgba(INK), width=w)
        for ang in (start, start + sweep):
            px = cx + r * math.cos(math.radians(ang))
            py = cy + r * math.sin(math.radians(ang))
            d.ellipse((px - w / 2, py - w / 2, px + w / 2, py + w / 2), fill=_rgba(INK))
    dot_r = s * 0.075
    d.ellipse((cx - dot_r, cy - dot_r, cx + dot_r, cy + dot_r), fill=_rgba(INK))
    return img.resize((size, size), Image.LANCZOS)


def render_pill(
    title: str,
    subtitle: str,
    dot_color: tuple[int, int, int],
    button_label: str,
    px_per_dp: float = 1.5,
) -> Image.Image:
    """Renders the native floating pill at the requested density (dp = Android dp)."""
    D = 4.0  # draw scale in px per dp before final downsample
    title_f = font("mono", int(round(9.5 * D)), "Bold")
    sub_f = font("space", int(round(13 * D)), "Medium")
    btn_f = font("space", int(round(11 * D)), "Bold")
    title_track = 0.8 * D
    btn_track = 0.7 * D

    title_w = tracked_width(title, title_f, title_track)
    sub_w = sub_f.getlength(subtitle)
    text_w = max(title_w, sub_w)
    btn_w_dp = max(62.0, tracked_width(button_label, btn_f, btn_track) / D + 24.0)

    grip_x = 8.0
    grip_w = 18.0
    dot_x = grip_x + grip_w + 2.0 + 4.0  # center
    text_x = grip_x + grip_w + 2.0 + 8.0 + 7.0
    btn_x = text_x + text_w / D + 10.0
    width_dp = btn_x + btn_w_dp + 7.0
    height_dp = 47.0

    W, H = int(round(width_dp * D)), int(round(height_dp * D))
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Soft inner glow at top-left, like the native panel.
    d.rounded_rectangle(
        (0, 0, W - 1, H - 1),
        radius=int(height_dp / 2 * D),
        fill=(21, 23, 28, 248),
        outline=(255, 255, 255, 55),
        width=max(1, int(D)),
    )

    # Dotted drag grip (2 columns x 3 rows)
    gcx = grip_x + grip_w / 2
    for col in (-1, 1):
        for row in (-1, 0, 1):
            gx = (gcx + col * 2.6) * D
            gy = (height_dp / 2 + row * 4.9) * D
            rr = 1.25 * D
            d.ellipse((gx - rr, gy - rr, gx + rr, gy + rr), fill=(110, 116, 128, 255))

    # Status dot
    rr = 4.0 * D
    d.ellipse(
        (dot_x * D - rr, height_dp / 2 * D - rr, dot_x * D + rr, height_dp / 2 * D + rr),
        fill=_rgba(dot_color),
    )

    # Title + subtitle
    draw_tracked(
        img,
        (text_x * D, 19.2 * D),
        title,
        title_f,
        MUTED,
        tracking=title_track,
    )
    d.text((text_x * D, 37.2 * D), subtitle, font=sub_f, fill=_rgba(TEXT), anchor="ls")

    # Button
    bx0, by0 = btn_x * D, 7.0 * D
    bx1, by1 = (btn_x + btn_w_dp) * D, 40.0 * D
    d.rounded_rectangle((bx0, by0, bx1, by1), radius=(by1 - by0) / 2, fill=_rgba(ORANGE))
    btn_text_w = tracked_width(button_label, btn_f, btn_track)
    baseline = (by0 + by1) / 2 + 3.8 * D
    draw_tracked(
        img,
        ((bx0 + bx1) / 2 - btn_text_w / 2, baseline),
        button_label,
        btn_f,
        INK,
        tracking=btn_track,
    )

    out_w = max(1, int(round(W * px_per_dp / D)))
    out_h = max(1, int(round(H * px_per_dp / D)))
    out = img.resize((out_w, out_h), Image.LANCZOS)
    out.info["button_center"] = (
        (btn_x + btn_w_dp / 2) * px_per_dp,
        (7.0 + 16.5) * px_per_dp,
    )
    out.info["dot_center"] = (dot_x * px_per_dp, (height_dp / 2) * px_per_dp)
    return out


def paste_with_shadow(
    dest: Image.Image,
    src: Image.Image,
    xy: tuple[int, int],
    blur: int = 24,
    alpha: int = 150,
    offset: tuple[int, int] = (0, 12),
    radius: int | None = None,
):
    x, y = xy
    w, h = src.size
    if radius is None:
        radius = int(min(w, h) * 0.22)
    add_shadow(dest, (x, y, x + w, y + h), radius, blur=blur, alpha=alpha, offset=offset)
    if radius:
        mask = Image.new("L", (w, h), 0)
        ImageDraw.Draw(mask).rounded_rectangle((0, 0, w - 1, h - 1), radius=radius, fill=255)
        dest.paste(src.convert("RGBA"), (x, y), mask)
    else:
        dest.alpha_composite(src, (x, y))


def rounded_screenshot(
    path: Path,
    height: int,
    radius: int = 26,
    border: tuple[int, int, int] = LINE,
) -> Image.Image:
    shot = Image.open(path).convert("RGB")
    w = int(round(shot.width * height / shot.height))
    shot = shot.resize((w, height), Image.LANCZOS).convert("RGBA")
    mask = Image.new("L", (w, height), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, w - 1, height - 1), radius=radius, fill=255)
    out = Image.new("RGBA", (w, height), (0, 0, 0, 0))
    out.paste(shot, (0, 0), mask)
    d = ImageDraw.Draw(out)
    d.rounded_rectangle((1, 1, w - 2, height - 2), radius=radius - 1, outline=_rgba(border), width=2)
    return out


def arrow_right(img: Image.Image, x0: int, x1: int, y: int, color, width: int = 3, head: int = 9):
    d = ImageDraw.Draw(img)
    d.line((x0, y, x1 - head, y), fill=_rgba(color), width=width)
    d.line((x1 - head, y - head, x1 - head + 1, y), fill=_rgba(color), width=width)
    d.line((x1 - head, y + head, x1 - head + 1, y), fill=_rgba(color), width=width)


# ---------------------------------------------------------------------------
# Static README artwork
# ---------------------------------------------------------------------------


def build_banner():
    W, H = 1600, 640
    img = background(
        W,
        H,
        [
            (430, 300, 760, ORANGE, 0.16),
            (1400, 620, 520, MINT, 0.08),
            (1560, 60, 420, ORANGE, 0.06),
        ],
    )

    # Brand row
    mark = brand_mark(76)
    img.alpha_composite(mark, (88, 62))
    text(img, (184, 66), "LoopTap", font("space", 56, "Bold"), TEXT)
    draw_tracked(img, (188, 147), "AUTO REPEATER", font("mono", 13, "Bold"), FAINT, tracking=3.0)

    # Version chip
    chip = "ANDROID  ·  v1.0.3"
    f_chip = font("mono", 13, "Bold")
    chip_w = tracked_width(chip, f_chip, 1.6)
    panel(
        img,
        (1600 - 88 - int(chip_w) - 40, 82, 1600 - 88, 122),
        radius=20,
        fill=(24, 26, 33, 235),
        outline=(48, 53, 65, 255),
    )
    draw_tracked(img, (1600 - 88 - chip_w - 20, 108), chip, f_chip, MUTED, tracking=1.6)

    # Eyebrow
    draw_tracked(img, (92, 208), "TAP  ·  HOLD  ·  SWIPE  ·  REPEAT", font("mono", 14, "Bold"), ORANGE, tracking=3.0)

    # Headline
    f_head = font("space", 92, "Bold")
    text(img, (88, 228), "Record once.", f_head, TEXT)
    d = ImageDraw.Draw(img)
    x = 92.0
    y = 338.0
    for chunk, color in (("Replay ", TEXT), ("on repeat.", ORANGE)):
        d.text((x, y), chunk, font=f_head, fill=_rgba(color), anchor="la")
        x += d.textlength(chunk, font=f_head) + 2

    # Supporting copy
    text(img, (92, 474), "Android gesture recorder & auto-repeater", font("space", 29, "Medium"), MUTED)
    draw_tracked(
        img,
        (94, 532),
        "BUILT WITH FLUTTER  ·  LOCAL STORAGE  ·  NO INTERNET PERMISSION",
        font("mono", 13, "Medium"),
        FAINT,
        tracking=1.2,
    )

    # Screenshot card on the right
    shot_path = SHOT_DIR / "studio.png"
    if shot_path.exists():
        shot = rounded_screenshot(shot_path, 576, radius=28)
        sx = 1246
        sy = 32
        add_shadow(img, (sx, sy, sx + shot.width, sy + shot.height), 28, blur=38, alpha=200, offset=(0, 22))
        img.alpha_composite(shot, (sx, sy))
        # Warm rim glow behind the card
        glow = Image.new("RGBA", (shot.width + 80, shot.height + 80), (0, 0, 0, 0))
        ImageDraw.Draw(glow).rounded_rectangle(
            (40, 40, 40 + shot.width, 40 + shot.height), radius=34, outline=(255, 107, 61, 36), width=2
        )
        img.alpha_composite(glow, (sx - 40, sy - 40))

    # Overlapping floating pill
    pill = render_pill("READY TO PLAY", "Open target app · tap START", MINT, "START", px_per_dp=1.12)
    px = 926
    py = 458
    paste_with_shadow(img, pill, (px, py), blur=28, alpha=190, offset=(0, 14), radius=pill.height // 2)

    out = IMG_DIR / "banner.png"
    out.parent.mkdir(parents=True, exist_ok=True)
    img.convert("RGB").save(out, optimize=True)
    print(f"wrote {out.relative_to(ROOT)} ({out.stat().st_size // 1024} KB)")


def _card_text_lines(img, x, y, lines, f, fill, line_gap=31):
    for i, line in enumerate(lines):
        text(img, (x, y + i * line_gap), line, f, fill)


def build_workflow():
    W, H = 1600, 640
    img = background(
        W,
        H,
        [
            (230, 480, 640, ORANGE, 0.10),
            (1450, 220, 560, MINT, 0.08),
        ],
    )
    draw_tracked(img, (90, 66), "HOW IT WORKS", font("mono", 14, "Bold"), ORANGE, tracking=3.0)
    text(img, (88, 88), "Three steps. One repeatable loop.", font("space", 54, "Bold"), TEXT)

    card_w, card_h = 452, 386
    gap = 32
    top = 190
    cards = [
        {
            "step": "STEP 01",
            "title": "Record",
            "color": ORANGE,
            "body": [
                "Tap Record, open your target app,",
                "then tap START on the READY pill.",
                "Every tap, hold, and swipe passes",
                "straight through — and is captured.",
            ],
            "pill": ("READY TO RECORD", "Open target app · tap START", ORANGE, "START"),
        },
        {
            "step": "STEP 02",
            "title": "Tune",
            "color": ORANGE_BRIGHT,
            "body": [
                "Choose Count, Timed, or Endless.",
                "Scale timing from 0.5× to 2× and",
                "add a gap between loops. Settings",
                "stay saved on this phone.",
            ],
            "chips": True,
        },
        {
            "step": "STEP 03",
            "title": "Replay",
            "color": MINT,
            "body": [
                "Tap Play, open the same screen, then",
                "tap START. LoopTap repeats the exact",
                "motion on your loop rules until it",
                "finishes or you tap STOP.",
            ],
            "pill": ("PLAYING · LOOP 2/3", "1× speed · tap STOP to end", MINT, "STOP"),
        },
    ]

    for i, card in enumerate(cards):
        x0 = 90 + i * (card_w + gap)
        y0 = top
        x1, y1 = x0 + card_w, y0 + card_h
        gradient_round_rect(
            img,
            (x0, y0, x1, y1),
            28,
            (28, 31, 40),
            (18, 20, 26),
            outline=(57, 63, 78),
            width=2,
        )
        color = card["color"]
        # Step badge + icon
        panel(
            img,
            (x0 + 28, y0 + 28, x0 + 146, y0 + 62),
            radius=17,
            fill=(*color, 28),
            outline=(*color, 80),
        )
        draw_tracked(img, (x0 + 42, y0 + 50), card["step"], font("mono", 12, "Bold"), color, tracking=1.6)

        # Icon circle
        icx, icy, ir = x1 - 58, y0 + 48, 26
        panel(
            img,
            (icx - ir, icy - ir, icx + ir, icy + ir),
            radius=ir,
            fill=(*color, 22),
            outline=(*color, 92),
            width=2,
        )
        d = ImageDraw.Draw(img)
        if i == 0:  # record dot
            d.ellipse((icx - 8, icy - 8, icx + 8, icy + 8), fill=_rgba(color))
        elif i == 1:  # slider lines
            for k, off in enumerate((-9, 0, 9)):
                d.line((icx - 12, icy + off, icx + 12, icy + off), fill=_rgba(color), width=2)
                nx = icx + (-5 if k != 1 else 5)
                d.ellipse((nx - 3, icy + off - 3, nx + 3, icy + off + 3), fill=_rgba(color))
        else:  # play triangle
            d.polygon([(icx - 6, icy - 10), (icx - 6, icy + 10), (icx + 11, icy)], fill=_rgba(color))

        text(img, (x0 + 28, y0 + 86), card["title"], font("space", 36, "Bold"), TEXT)
        _card_text_lines(img, x0 + 28, y0 + 146, card["body"], font("space", 20, "Regular"), MUTED, line_gap=31)

        # Card footer illustration
        fy = y1 - 82
        if "pill" in card:
            title, subtitle, dot, label = card["pill"]
            pill = render_pill(title, subtitle, dot, label, px_per_dp=0.83)
            # Center the pill in the card, shrinking if a long subtitle overflows.
            if pill.width > card_w - 44:
                pill = render_pill(title, subtitle, dot, label, px_per_dp=0.83 * (card_w - 44) / pill.width)
            paste_with_shadow(
                img,
                pill,
                (x0 + (card_w - pill.width) // 2, fy + (58 - pill.height) // 2),
                blur=16,
                alpha=120,
                offset=(0, 8),
                radius=pill.height // 2,
            )
        else:
            # Loop-mode chips + speed/gap chips
            f_chip = font("space", 17, "Bold")
            chips = ["Count", "Timed", "Endless"]
            cx = x0 + 28
            for idx, label in enumerate(chips):
                w = 98 if idx == 0 else 104
                selected = idx == 0
                panel(
                    img,
                    (cx, fy, cx + w, fy + 36),
                    radius=18,
                    fill=(*ORANGE, 255) if selected else (30, 33, 42, 255),
                    outline=(*ORANGE, 255) if selected else (57, 63, 78, 255),
                )
                text(
                    img,
                    (cx + w / 2, fy + 18),
                    label,
                    font("space", 16, "Bold"),
                    INK if selected else MUTED,
                    anchor="mm",
                )
                cx += w + 9
            f_small = font("mono", 13, "Medium")
            draw_tracked(
                img,
                (x0 + 30, fy + 68),
                "SPEED 0.5×–2×   ·   GAP 0–1s",
                f_small,
                FAINT,
                tracking=1.0,
            )

    # Connector chevrons between cards
    for i in range(2):
        gx = 90 + (i + 1) * card_w + i * gap + gap // 2
        gy = top + card_h // 2
        color = ORANGE if i == 0 else MINT
        d = ImageDraw.Draw(img)
        d.ellipse((gx - 15, gy - 15, gx + 15, gy + 15), fill=(21, 23, 28, 255), outline=_rgba(color, 150), width=2)
        d.line((gx - 4, gy - 7, gx + 4, gy), fill=_rgba(color), width=3)
        d.line((gx - 4, gy + 7, gx + 4, gy), fill=_rgba(color), width=3)

    draw_tracked(
        img,
        (800, 610),
        "NO COUNTDOWN  ·  YOU CONTROL START AND STOP",
        font("mono", 13, "Bold"),
        FAINT,
        tracking=2.2,
        align="center",
    )

    out = IMG_DIR / "workflow.png"
    img.convert("RGB").save(out, optimize=True)
    print(f"wrote {out.relative_to(ROOT)} ({out.stat().st_size // 1024} KB)")


def build_pill_flow():
    W, H = 1600, 590
    img = background(
        W,
        H,
        [
            (200, 500, 640, ORANGE, 0.09),
            (1400, 180, 560, MINT, 0.08),
        ],
    )
    draw_tracked(img, (90, 64), "THE FLOATING PILL", font("mono", 14, "Bold"), ORANGE, tracking=3.0)
    text(img, (88, 86), "You control START and STOP.", font("space", 54, "Bold"), TEXT)
    text(
        img,
        (92, 162),
        "No countdown. Open the app, line up the screen, then start when you are ready.",
        font("space", 23, "Regular"),
        MUTED,
    )

    rows = [
        {
            "y": 252,
            "label": "RECORD",
            "color": ORANGE,
            "ready": ("READY TO RECORD", "Open target app · tap START", ORANGE, "START"),
            "live": ("RECORDING", "4 touches captured", RED, "STOP"),
        },
        {
            "y": 394,
            "label": "PLAY",
            "color": MINT,
            "ready": ("READY TO PLAY", "Open target app · tap START", MINT, "START"),
            "live": ("PLAYING · LOOP 2/3", "1× speed · tap STOP to end", MINT, "STOP"),
        },
    ]

    for row in rows:
        y = row["y"]
        color = row["color"]
        # Row label column with vertical accent
        panel(
            img,
            (90, y, 224, y + 64),
            radius=18,
            fill=(*color, 20),
            outline=(*color, 75),
        )
        draw_tracked(img, (108, y + 38), row["label"], font("mono", 15, "Bold"), color, tracking=2.0)

        p1 = render_pill(*row["ready"], px_per_dp=1.0)
        p2 = render_pill(*row["live"], px_per_dp=1.0)
        x1 = 262
        paste_with_shadow(img, p1, (x1, y + 8), blur=22, alpha=150, offset=(0, 12), radius=p1.height // 2)

        # Arrow + tap marker between pills
        ax0 = x1 + p1.width + 26
        ax1 = ax0 + 142
        ay = y + 32
        arrow_right(img, ax0, ax1, ay, (95, 100, 114), width=3, head=9)
        px = ax1 - 22
        # Small tap ring over the arrow
        d = ImageDraw.Draw(img)
        d.ellipse((px - 11, ay - 11, px + 11, ay + 11), outline=_rgba(color, 235), width=2)
        d.ellipse((px - 4, ay - 4, px + 4, ay + 4), fill=_rgba(color, 235))
        draw_tracked(img, ((ax0 + ax1) / 2, ay - 24), "TAP START", font("mono", 11, "Bold"), FAINT, tracking=1.4, align="center")

        x2 = ax1 + 26
        paste_with_shadow(img, p2, (x2, y + 8), blur=22, alpha=150, offset=(0, 12), radius=p2.height // 2)

    # Footer note
    draw_tracked(
        img,
        (800, 542),
        "DRAG THE PILL BY ITS DOTTED GRIP IF IT COVERS A CONTROL",
        font("mono", 13, "Bold"),
        FAINT,
        tracking=1.8,
        align="center",
    )

    out = IMG_DIR / "pill-flow.png"
    img.convert("RGB").save(out, optimize=True)
    print(f"wrote {out.relative_to(ROOT)} ({out.stat().st_size // 1024} KB)")


# ---------------------------------------------------------------------------
# Demo video (1280x720, 30 fps, rendered frame-by-frame with Pillow)
# ---------------------------------------------------------------------------

VW, VH = 1280, 720
VFPS = 30
PILL_X, PILL_Y = 666, 558
PHONE_X, PHONE_Y, PHONE_H = 940, 100, 584


def clamp01(x: float) -> float:
    return max(0.0, min(1.0, x))


def ease_out(x: float) -> float:
    x = clamp01(x)
    return 1 - (1 - x) ** 3


def ease_in_out(x: float) -> float:
    x = clamp01(x)
    return 4 * x * x * x if x < 0.5 else 1 - ((-2 * x + 2) ** 3) / 2


def _composite(frame: Image.Image, layer: Image.Image, xy: tuple[float, float], alpha: float = 1.0, dx: float = 0.0, dy: float = 0.0):
    if alpha <= 0.003:
        return
    x = int(round(xy[0] + dx))
    y = int(round(xy[1] + dy))
    if alpha < 0.997:
        layer = layer.copy()
        a = layer.getchannel("A").point(lambda v: int(v * alpha))
        layer.putalpha(a)
    frame.alpha_composite(layer, dest=(x, y))


def _overlay(base: Image.Image, draw_fn):
    overlay = Image.new("RGBA", base.size, (0, 0, 0, 0))
    draw_fn(ImageDraw.Draw(overlay))
    base.alpha_composite(overlay)


def _bullet(plate: Image.Image, x: int, y: int, number: int, line: str, color=ORANGE):
    _overlay(
        plate,
        lambda d: (
            d.ellipse((x, y, x + 28, y + 28), fill=(*color, 30)),
            d.ellipse((x, y, x + 28, y + 28), outline=(*color, 200), width=2),
        ),
    )
    text(plate, (x + 14, y + 14), str(number), font("mono", 12, "Bold"), color, anchor="mm")
    text(plate, (x + 44, y + 2), line, font("space", 21, "Medium"), TEXT)


def _glow_sprite(color: tuple[int, int, int], size: int = 72) -> Image.Image:
    yy, xx = np.mgrid[0:size, 0:size]
    c = (size - 1) / 2
    dist = np.sqrt((xx - c) ** 2 + (yy - c) ** 2) / (size / 2)
    alpha = (np.clip(1 - dist, 0, 1) ** 2.0 * 255).astype(np.uint8)
    arr = np.zeros((size, size, 4), dtype=np.uint8)
    arr[..., 0], arr[..., 1], arr[..., 2], arr[..., 3] = color[0], color[1], color[2], alpha
    return Image.fromarray(arr)


def _composite_tap(frame: Image.Image, cx: float, cy: float, p: float, color=ORANGE, rmax: int = 30):
    if p <= 0 or p >= 1:
        return
    S = 160
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    c = S // 2
    radius = (10 + (rmax - 10) * ease_out(p)) * 2
    alpha = int(235 * (1 - p) ** 0.8)
    d.ellipse((c - radius, c - radius, c + radius, c + radius), outline=(*color, alpha), width=6)
    if p < 0.5:
        a2 = int(255 * (1 - p / 0.5))
        d.ellipse((c - 13, c - 13, c + 13, c + 13), fill=(*color, a2))
    layer = layer.resize((80, 80), Image.LANCZOS)
    frame.alpha_composite(layer, dest=(int(round(cx - 40)), int(round(cy - 40))))


def _segments_layer(width: int, progress: float, color=MINT) -> Image.Image:
    h = 12
    layer = Image.new("RGBA", (max(1, width), h), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    gap = 6
    sw = (width - gap * 2) / 3
    for i in range(3):
        x0 = i * (sw + gap)
        d.rounded_rectangle((x0, 3, x0 + sw, 8), radius=3, fill=(255, 255, 255, 38))
        frac = clamp01(progress - i)
        if frac > 0:
            d.rounded_rectangle((x0, 3, x0 + sw * frac, 8), radius=3, fill=(*color, 255))
    return layer


def _make_toast(main: str, tag: str, color=MINT, width: int = 340, height: int = 54) -> Image.Image:
    im = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    panel(im, (0, 0, width - 1, height - 1), radius=height // 2, fill=(21, 23, 28, 248), outline=(*color, 140), width=2)
    d = ImageDraw.Draw(im)
    cx, cy = 32, height / 2
    d.ellipse((cx - 13, cy - 13, cx + 13, cy + 13), fill=(*color, 255))
    pts = [(cx - 6, cy + 0.5), (cx - 1.5, cy + 4.5), (cx + 6.5, cy - 5)]
    d.line(pts, fill=(*INK, 255), width=4, joint="curve")
    for px, py in (pts[0], pts[2]):
        d.ellipse((px - 2, py - 2, px + 2, py + 2), fill=(*INK, 255))
    text(im, (54, cy + 1), main, font("space", 18, "Bold"), TEXT, anchor="lm")
    f_tag = font("mono", 11, "Bold")
    tw = tracked_width(tag, f_tag, 1.4)
    draw_tracked(im, (width - 24 - tw, cy + 4), tag, f_tag, color, tracking=1.4)
    return im


class VideoBuilder:
    def __init__(self):
        self.intro_base = background(
            VW,
            VH,
            [(640, 215, 580, ORANGE, 0.15), (640, 565, 540, MINT, 0.06), (1060, 110, 430, ORANGE, 0.05)],
            dots=True,
            dot_step=34,
            dot_alpha=16,
        )
        self.intro_layer = self._make_intro_layer()
        self.outro_base = background(
            VW,
            VH,
            [(220, 520, 620, ORANGE, 0.11), (1080, 210, 600, MINT, 0.09)],
            dots=True,
            dot_step=34,
            dot_alpha=16,
        )
        self.outro_layer = self._make_outro_layer()

        self.rec_base = self._scene_base(
            [(340, 280, 640, ORANGE, 0.13), (1080, 560, 540, ORANGE, 0.10), (1100, 110, 420, MINT, 0.05)]
        )
        self.rec_phone, self.rec_pad = self._phone_layer(SHOT_DIR / "studio.png")
        self.rec_text = self._make_record_text()
        self.rec_ready = render_pill("READY TO RECORD", "Open target app · tap START", ORANGE, "START", px_per_dp=1.12)
        self.rec_live = render_pill("RECORDING", "4 touches captured", RED, "STOP", px_per_dp=1.12)
        self.rec_ready_l = self._pill_layer(self.rec_ready)
        self.rec_live_l = self._pill_layer(self.rec_live)
        self.rec_toast_l = self._pill_layer(_make_toast("Saved to Library", "SAVED", MINT))
        self.glow_red = _glow_sprite(RED)
        self.glow_mint = _glow_sprite(MINT)

        self.tune_base = self._scene_base(
            [(330, 300, 640, ORANGE, 0.09), (1070, 240, 560, ORANGE_BRIGHT, 0.10), (1080, 590, 460, MINT, 0.06)]
        )
        self.tune_phone, self.tune_pad = self._phone_layer(SHOT_DIR / "studio-rules.png")
        self.tune_text = self._make_tune_text()
        self.tune_modes = [self._make_mode_card(m) for m in ("count", "timed", "endless")]
        self.tune_tiles = self._make_tune_tiles()

        self.rep_base = self._scene_base(
            [(330, 290, 640, MINT, 0.07), (1080, 310, 560, MINT, 0.11), (1080, 610, 480, ORANGE, 0.07)]
        )
        self.rep_phone, self.rep_pad = self._phone_layer(SHOT_DIR / "library.png")
        self.rep_text = self._make_replay_text()
        self.rep_ready = render_pill("READY TO PLAY", "Open target app · tap START", MINT, "START", px_per_dp=1.12)
        self.rep_loops = [
            render_pill(f"PLAYING · LOOP {i}/3", "1× speed · tap STOP to end", MINT, "STOP", px_per_dp=1.12)
            for i in (1, 2, 3)
        ]
        self.rep_ready_l = self._pill_layer(self.rep_ready)
        self.rep_loop_l = [self._pill_layer(p) for p in self.rep_loops]
        self.rep_toast_l = self._pill_layer(_make_toast("Playback complete", "3 LOOPS", MINT))

    # -- shared layers ------------------------------------------------------

    def _scene_base(self, glows):
        base = background(VW, VH, glows, dots=True, dot_step=32, dot_alpha=14)
        base.alpha_composite(brand_mark(34), (64, 32))
        text(base, (108, 36), "LoopTap", font("space", 24, "Bold"), TEXT)
        draw_tracked(
            base, (1216, 52), "ANDROID  ·  AUTO-REPEATER", font("mono", 12, "Bold"), FAINT, tracking=1.8, align="right"
        )
        _overlay(base, lambda d: d.line((64, 82, 1216, 82), fill=(*LINE, 150), width=1))
        return base

    def _phone_layer(self, path: Path):
        shot = rounded_screenshot(path, PHONE_H, radius=26)
        pad = 70
        layer = Image.new("RGBA", (shot.width + 2 * pad, shot.height + 2 * pad), (0, 0, 0, 0))
        sh = Image.new("RGBA", layer.size, (0, 0, 0, 0))
        ImageDraw.Draw(sh).rounded_rectangle(
            (pad, pad + 22, pad + shot.width, pad + shot.height + 22), radius=28, fill=(0, 0, 0, 215)
        )
        layer.alpha_composite(sh.filter(ImageFilter.GaussianBlur(34)))
        rim = Image.new("RGBA", layer.size, (0, 0, 0, 0))
        ImageDraw.Draw(rim).rounded_rectangle(
            (pad - 7, pad - 7, pad + shot.width + 6, pad + shot.height + 6), radius=33, outline=(255, 255, 255, 26), width=2
        )
        layer.alpha_composite(rim.filter(ImageFilter.GaussianBlur(2)))
        layer.alpha_composite(shot, (pad, pad))
        return layer, pad

    def _pill_layer(self, img: Image.Image):
        pad = 34
        layer = Image.new("RGBA", (img.width + pad * 2, img.height + pad * 2), (0, 0, 0, 0))
        sh = Image.new("RGBA", layer.size, (0, 0, 0, 0))
        ImageDraw.Draw(sh).rounded_rectangle(
            (pad, pad + 10, pad + img.width, pad + img.height + 10), radius=img.height // 2, fill=(0, 0, 0, 185)
        )
        layer.alpha_composite(sh.filter(ImageFilter.GaussianBlur(18)))
        layer.alpha_composite(img, (pad, pad))
        return layer

    def _pulse(self, frame, layer, px: int, py: int, color: tuple[int, int, int], phase: float, alpha: float, pad: int = 34):
        """Pulsing halo over a pill's status dot. px/py are the pill's top-left."""
        sprite = self.glow_red if color == RED else self.glow_mint
        dot_x, dot_y = layer.info.get("pill_dot", (0, 0))
        a = alpha * (0.42 + 0.38 * (0.5 + 0.5 * math.sin(phase * math.tau)))
        _composite(frame, sprite, (px + dot_x - sprite.width / 2, py + dot_y - sprite.height / 2), a, 0, 0)

    # -- intro / outro ------------------------------------------------------

    def _make_intro_layer(self):
        layer = Image.new("RGBA", (VW, VH), (0, 0, 0, 0))
        cx, cy = 640, 196

        def deco(d):
            d.ellipse((cx - 152, cy - 152, cx + 152, cy + 152), outline=(*ORANGE, 44), width=2)
            d.ellipse((cx - 198, cy - 198, cx + 198, cy + 198), outline=(*MINT, 24), width=1)
            for ang, col, r in ((-138, ORANGE_BRIGHT, 152), (-42, MINT, 198), (-70, ORANGE, 198)):
                px = cx + r * math.cos(math.radians(ang))
                py = cy + r * math.sin(math.radians(ang))
                d.ellipse((px - 4, py - 4, px + 4, py + 4), fill=(*col, 235))

        _overlay(layer, deco)
        mark = brand_mark(108)
        layer.alpha_composite(mark, (cx - 54, cy - 54))
        text(layer, (640, 282), "LoopTap", font("space", 88, "Bold"), TEXT, anchor="mt")
        text(layer, (640, 392), "Android gesture recorder & auto-repeater", font("space", 28, "Regular"), MUTED, anchor="mt")
        _overlay(layer, lambda d: d.rounded_rectangle((608, 450, 672, 454), radius=2, fill=(*ORANGE, 255)))
        draw_tracked(
            layer, (640, 506), "TAP  ·  HOLD  ·  SWIPE  ·  REPEAT", font("mono", 14, "Bold"), ORANGE, tracking=3.0, align="center"
        )
        draw_tracked(
            layer,
            (640, 550),
            "NO COUNTDOWN  ·  YOU CONTROL START AND STOP",
            font("mono", 12, "Medium"),
            FAINT,
            tracking=2.0,
            align="center",
        )
        return layer

    def _make_outro_layer(self):
        layer = Image.new("RGBA", (VW, VH), (0, 0, 0, 0))
        mark = brand_mark(96)
        layer.alpha_composite(mark, (640 - 48, 162))
        text(layer, (640, 284), "LoopTap", font("space", 78, "Bold"), TEXT, anchor="mt")
        text(layer, (640, 386), "Record once. Replay on repeat.", font("space", 29, "Medium"), MUTED, anchor="mt")
        _overlay(layer, lambda d: d.rounded_rectangle((608, 444, 672, 448), radius=2, fill=(*ORANGE, 255)))
        draw_tracked(
            layer,
            (640, 502),
            "ANDROID  ·  FLUTTER  ·  NO INTERNET PERMISSION",
            font("mono", 13, "Bold"),
            FAINT,
            tracking=2.3,
            align="center",
        )
        draw_tracked(
            layer,
            (640, 544),
            "v1.0.3  ·  github.com/TanimowoObaloluwaDavid/looptap",
            font("mono", 12, "Medium"),
            FAINT,
            tracking=1.0,
            align="center",
        )
        return layer

    # -- scene 1: record ----------------------------------------------------

    def _make_record_text(self):
        plate = Image.new("RGBA", (840, 420), (0, 0, 0, 0))
        draw_tracked(plate, (2, 22), "01  ·  RECORD", font("mono", 15, "Bold"), ORANGE, tracking=2.6)
        text(plate, (0, 34), "Record once.", font("space", 64, "Bold"), TEXT)
        text(plate, (3, 146), "Capture real taps, holds, and swipes over any app.", font("space", 22, "Regular"), MUTED)
        text(plate, (3, 180), "The pill waits for you — start when the screen is ready.", font("space", 22, "Regular"), MUTED)
        _bullet(plate, 2, 248, 1, "Tap Record, then open your target app.", ORANGE)
        _bullet(plate, 2, 308, 2, "Tap START on the READY pill — recording begins at once.", ORANGE)
        _bullet(plate, 2, 368, 3, "Use your app as normal, then tap STOP. The take is saved.", ORANGE)
        return plate

    def render_record(self, t: float, dur: float) -> Image.Image:
        frame = self.rec_base.copy()

        # Phone slides in from the right.
        p_enter = ease_out(clamp01(t / 0.7))
        _composite(
            frame, self.rec_phone, (PHONE_X - self.rec_pad, PHONE_Y - self.rec_pad), clamp01(t / 0.45), 64 * (1 - p_enter), 0
        )

        # Left copy.
        t_enter = ease_out(clamp01((t - 0.08) / 0.6))
        _composite(frame, self.rec_text, (64, 104), clamp01((t - 0.04) / 0.5), 0, 14 * (1 - t_enter))

        x, y = PILL_X, PILL_Y
        ready_in = ease_out(clamp01((t - 0.92) / 0.35))
        live_t, stop_t, saved_t = 2.10, 4.55, 4.86

        ready_alpha = ready_in * (1 - clamp01((t - (live_t - 0.12)) / 0.18))
        if ready_alpha > 0:
            _composite(frame, self.rec_ready_l, (x - 34, y - 34 + 10 * (1 - ready_in)), ready_alpha)

        live_alpha = clamp01((t - (live_t - 0.06)) / 0.2) * (1 - clamp01((t - (saved_t - 0.16)) / 0.18))
        if live_alpha > 0:
            _composite(frame, self.rec_live_l, (x - 34, y - 34), live_alpha)
            dot_center = self.rec_live.info["dot_center"]
            self._pulse_abs(frame, x + dot_center[0], y + dot_center[1], RED, (t - live_t) * 1.15, live_alpha)

        # Tap ripples on the phone screen while recording.
        if live_t < t < saved_t + 0.1:
            phone_w = self.rec_phone.width - 2 * self.rec_pad
            for k, (fx, fy) in enumerate(((0.34, 0.52), (0.62, 0.66), (0.30, 0.76), (0.56, 0.44))):
                tap_start = live_t + 0.26 + k * 0.52
                _composite_tap(
                    frame,
                    PHONE_X + fx * phone_w,
                    PHONE_Y + fy * PHONE_H,
                    (t - tap_start) / 0.55,
                    ORANGE_BRIGHT,
                    rmax=22,
                )

        # Tap indicators on START and STOP.
        bx, by = self.rec_ready.info["button_center"]
        _composite_tap(frame, x + bx, y + by, (t - 1.62) / 0.5, ORANGE)
        bx, by = self.rec_live.info["button_center"]
        _composite_tap(frame, x + bx, y + by, (t - (stop_t - 0.28)) / 0.5, ORANGE)

        toast_in = ease_out(clamp01((t - saved_t) / 0.3))
        if toast_in > 0:
            toast_alpha = clamp01((t - saved_t) / 0.2) * (1 - clamp01((t - (dur - 0.35)) / 0.3))
            _composite(frame, self.rec_toast_l, (x - 34, y - 34 + 10 * (1 - toast_in)), toast_alpha)

        return frame

    def _pulse_abs(self, frame, cx: float, cy: float, color, phase: float, alpha: float):
        sprite = self.glow_red if color == RED else self.glow_mint
        a = alpha * (0.40 + 0.36 * (0.5 + 0.5 * math.sin(phase * math.tau)))
        _composite(frame, sprite, (cx - sprite.width / 2, cy - sprite.height / 2), a)

    # -- scene 2: tune ------------------------------------------------------

    def _make_tune_text(self):
        plate = Image.new("RGBA", (840, 220), (0, 0, 0, 0))
        draw_tracked(plate, (2, 22), "02  ·  TUNE", font("mono", 15, "Bold"), ORANGE, tracking=2.6)
        text(plate, (0, 34), "Tune the loop.", font("space", 64, "Bold"), TEXT)
        text(plate, (3, 146), "Count, Timed, or Endless. Choose how long it runs,", font("space", 22, "Regular"), MUTED)
        text(plate, (3, 180), "then set speed and a gap between loops.", font("space", 22, "Regular"), MUTED)
        return plate

    def _make_mode_card(self, mode: str) -> Image.Image:
        w, h = 620, 210
        im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        panel(im, (0, 0, w - 2, h - 2), radius=24, fill=(22, 24, 31, 246), outline=(*LINE, 255), width=1)
        draw_tracked(im, (26, 38), "LOOP MODE", font("mono", 12, "Bold"), ORANGE, tracking=2.0)
        chips = (("Count", "count", 104), ("Timed", "timed", 104), ("Endless", "endless", 118))
        x, y = 26, 56
        for label, key, cw in chips:
            selected = key == mode
            panel(
                im,
                (x, y, x + cw, y + 42),
                radius=21,
                fill=(*ORANGE, 255) if selected else (30, 33, 42, 255),
                outline=(*ORANGE, 255) if selected else (57, 63, 78, 255),
                width=1,
            )
            text(im, (x + cw / 2, y + 21), label, font("space", 18, "Bold"), INK if selected else MUTED, anchor="mm")
            x += cw + 10
        captions = {
            "count": ("Play a set number of loops — 1 to 999.", "Default: 3 loops."),
            "timed": ("Play for a set time — 15, 30, 60, or 300 seconds.", "Default: 60 seconds."),
            "endless": ("Loop until you tap STOP on the pill or in LoopTap.", "No automatic end."),
        }
        line1, line2 = captions[mode]
        text(im, (26, 132), line1, font("space", 19, "Medium"), TEXT)
        text(im, (26, 162), line2, font("space", 19, "Regular"), MUTED)
        return im

    def _make_tune_tiles(self):
        w, h = 620, 92
        im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        panel(im, (0, 0, 300, h - 2), radius=20, fill=(22, 24, 31, 246), outline=(*LINE, 255), width=1)
        panel(im, (320, 0, 618, h - 2), radius=20, fill=(22, 24, 31, 246), outline=(*LINE, 255), width=1)
        draw_tracked(im, (24, 24), "SPEED", font("mono", 11, "Bold"), FAINT, tracking=1.8)
        text(im, (22, 34), "0.5× – 2×", font("space", 29, "Bold"), TEXT)
        draw_tracked(im, (344, 24), "REPEAT GAP", font("mono", 11, "Bold"), FAINT, tracking=1.8)
        text(im, (342, 34), "None – 1s", font("space", 29, "Bold"), TEXT)
        return im

    def render_tune(self, t: float, dur: float) -> Image.Image:
        frame = self.tune_base.copy()

        p_enter = ease_out(clamp01(t / 0.7))
        _composite(
            frame, self.tune_phone, (PHONE_X - self.tune_pad, PHONE_Y - self.tune_pad), clamp01(t / 0.45), 64 * (1 - p_enter), 0
        )

        t_enter = ease_out(clamp01((t - 0.08) / 0.6))
        _composite(frame, self.tune_text, (64, 104), clamp01((t - 0.04) / 0.5), 0, 14 * (1 - t_enter))

        tiles_in = ease_out(clamp01((t - 0.3) / 0.55))
        _composite(frame, self.tune_tiles, (64, 556), clamp01((t - 0.25) / 0.45), 0, 12 * (1 - tiles_in))

        card_alpha = clamp01((t - 0.28) / 0.45)
        card_dy = 12 * (1 - ease_out(clamp01((t - 0.28) / 0.55)))
        switch_times = (1.55, 2.65, 3.75)
        idx = 0
        for k, sw_t in enumerate(switch_times, start=1):
            if t >= sw_t:
                idx = k
        states = (self.tune_modes[0], self.tune_modes[1], self.tune_modes[2], self.tune_modes[0])
        if idx == 0:
            _composite(frame, states[0], (64, 328), card_alpha, 0, card_dy)
        else:
            _composite(frame, states[idx - 1], (64, 328), card_alpha, 0, card_dy)
            a = ease_in_out(clamp01((t - switch_times[idx - 1]) / 0.26))
            _composite(frame, states[idx], (64, 328), card_alpha * a, 0, card_dy)

        # Gentle "live" pulse on the phone callout highlight? Keep clean.
        return frame

    # -- scene 3: replay ----------------------------------------------------

    def _make_replay_text(self):
        plate = Image.new("RGBA", (840, 430), (0, 0, 0, 0))
        draw_tracked(plate, (2, 22), "03  ·  REPLAY", font("mono", 15, "Bold"), MINT, tracking=2.6)
        text(plate, (0, 34), "Replay on repeat.", font("space", 64, "Bold"), TEXT)
        text(plate, (3, 146), "Play the saved take on the same screen. LoopTap repeats", font("space", 22, "Regular"), MUTED)
        text(plate, (3, 180), "the exact motion — at your chosen speed and gap.", font("space", 22, "Regular"), MUTED)
        _bullet(plate, 2, 248, 1, "Tap Play and open the same screen.", MINT)
        _bullet(plate, 2, 308, 2, "Tap START on the READY TO PLAY pill.", MINT)
        _bullet(plate, 2, 368, 3, "Loops follow your rule — tap STOP to end early.", MINT)
        return plate

    def render_replay(self, t: float, dur: float) -> Image.Image:
        frame = self.rep_base.copy()

        p_enter = ease_out(clamp01(t / 0.7))
        _composite(
            frame, self.rep_phone, (PHONE_X - self.rep_pad, PHONE_Y - self.rep_pad), clamp01(t / 0.45), 64 * (1 - p_enter), 0
        )

        t_enter = ease_out(clamp01((t - 0.08) / 0.6))
        _composite(frame, self.rep_text, (64, 104), clamp01((t - 0.04) / 0.5), 0, 14 * (1 - t_enter))

        x, y = PILL_X, PILL_Y
        ready_in = ease_out(clamp01((t - 0.9) / 0.35))
        play_t = 1.85
        loop_len = 0.95
        loops_end = play_t + 3 * loop_len  # 4.70
        done_in_t = loops_end + 0.22

        ready_alpha = ready_in * (1 - clamp01((t - (play_t - 0.12)) / 0.16))
        if ready_alpha > 0:
            _composite(frame, self.rep_ready_l, (x - 34, y - 34 + 10 * (1 - ready_in)), ready_alpha)

        pill_alpha = clamp01((t - (play_t - 0.06)) / 0.18) * (1 - clamp01((t - loops_end) / 0.2))
        if pill_alpha > 0:
            # Choose loop index with a short crossfade at boundaries.
            idx = 0
            if t >= play_t + loop_len:
                idx = 1
            if t >= play_t + 2 * loop_len:
                idx = 2
            if idx == 0:
                _composite(frame, self.rep_loop_l[0], (x - 34, y - 34), pill_alpha)
            else:
                boundary = play_t + idx * loop_len
                a = ease_in_out(clamp01((t - boundary) / 0.14))
                _composite(frame, self.rep_loop_l[idx - 1], (x - 34, y - 34), pill_alpha * (1 - a))
                _composite(frame, self.rep_loop_l[idx], (x - 34, y - 34), pill_alpha * a)
            dot_center = self.rep_loops[0].info["dot_center"]
            self._pulse_abs(frame, x + dot_center[0], y + dot_center[1], MINT, (t - play_t) * 1.25, pill_alpha)

            # Segmented 3-loop progress bar above the pill.
            progress = clamp01((t - play_t) / (3 * loop_len)) * 3
            bar = _segments_layer(self.rep_loops[0].width, progress, MINT)
            _composite(frame, bar, (x, y - 17), pill_alpha)

            # Mint replay ripples on the phone screen.
            phone_w = self.rep_phone.width - 2 * self.rep_pad
            for loop_i in range(3):
                loop_start = play_t + loop_i * loop_len
                for k, (fx, fy) in enumerate(((0.40, 0.59), (0.63, 0.41))):
                    tap_start = loop_start + 0.20 + k * 0.32
                    _composite_tap(
                        frame,
                        PHONE_X + fx * phone_w,
                        PHONE_Y + fy * PHONE_H,
                        (t - tap_start) / 0.46,
                        MINT,
                        rmax=21,
                    )

        # Tap on START before playback begins.
        bx, by = self.rep_ready.info["button_center"]
        _composite_tap(frame, x + bx, y + by, (t - 1.42) / 0.42, MINT)

        toast_in = ease_out(clamp01((t - done_in_t) / 0.3))
        if toast_in > 0:
            toast_alpha = clamp01((t - done_in_t) / 0.2) * (1 - clamp01((t - (dur - 0.35)) / 0.3))
            _composite(frame, self.rep_toast_l, (x - 34, y - 34 + 10 * (1 - toast_in)), toast_alpha)

        return frame

    # -- timeline -----------------------------------------------------------

    def render_frame(self, t: float) -> Image.Image:
        scenes = (
            ("intro", 2.7, 0.25, 0.40, self.render_intro),
            ("record", 6.4, 0.35, 0.35, self.render_record),
            ("tune", 5.4, 0.35, 0.35, self.render_tune),
            ("replay", 6.4, 0.35, 0.35, self.render_replay),
            ("outro", 3.0, 0.35, 0.45, self.render_outro),
        )
        acc = 0.0
        local = 0.0
        fade_in = fade_out = 0.3
        fn = None
        duration = 0.0
        for _name, dur, fi, fo, render in scenes:
            if t < acc + dur or render is scenes[-1][4]:
                local = max(0.0, t - acc)
                duration, fade_in, fade_out, fn = dur, fi, fo, render
                break
            acc += dur
        frame = fn(local, duration)
        fade = min(1.0, local / fade_in, (duration - local) / fade_out)
        fade = ease_in_out(clamp01(fade))
        rgb = frame.convert("RGB")
        if fade < 0.999:
            rgb = Image.blend(Image.new("RGB", (VW, VH), BG_TOP), rgb, fade)
        return rgb

    def render_intro(self, t: float, dur: float) -> Image.Image:
        frame = self.intro_base.copy()
        enter = ease_out(clamp01(t / 0.65))
        _composite(frame, self.intro_layer, (0, 0), clamp01(t / 0.42), 0, 16 * (1 - enter))
        return frame

    def render_outro(self, t: float, dur: float) -> Image.Image:
        frame = self.outro_base.copy()
        enter = ease_out(clamp01((t - 0.05) / 0.65))
        _composite(frame, self.outro_layer, (0, 0), clamp01((t - 0.03) / 0.42), 0, 14 * (1 - enter))
        return frame


def build_video():
    DEMO_DIR.mkdir(parents=True, exist_ok=True)
    out_mp4 = DEMO_DIR / "looptap-demo.mp4"
    out_gif = DEMO_DIR / "looptap-demo.gif"

    builder = VideoBuilder()
    total = 23.9

    # Poster frame: recording in progress with the live pill.
    poster = builder.render_frame(2.7 + 3.3)
    poster.save(DEMO_DIR / "poster.png", optimize=True)
    print(f"wrote {(DEMO_DIR / 'poster.png').relative_to(ROOT)}")

    ffmpeg = shutil.which("ffmpeg")
    if not ffmpeg:
        raise RuntimeError("ffmpeg was not found on PATH")
    cmd = [
        ffmpeg,
        "-y",
        "-loglevel",
        "error",
        "-f",
        "rawvideo",
        "-vcodec",
        "rawvideo",
        "-pix_fmt",
        "rgb24",
        "-s",
        f"{VW}x{VH}",
        "-r",
        str(VFPS),
        "-i",
        "-",
        "-an",
        "-c:v",
        "libx264",
        "-preset",
        "medium",
        "-crf",
        "19",
        "-pix_fmt",
        "yuv420p",
        "-movflags",
        "+faststart",
        str(out_mp4),
    ]
    proc = subprocess.Popen(cmd, stdin=subprocess.PIPE)
    assert proc.stdin is not None
    frames = int(round(total * VFPS))
    for i in range(frames):
        frame = builder.render_frame(i / VFPS)
        proc.stdin.write(frame.tobytes())
        if i % 60 == 0:
            print(f"  rendering frame {i}/{frames}", flush=True)
    proc.stdin.close()
    rc = proc.wait()
    if rc != 0:
        raise RuntimeError(f"ffmpeg exited with code {rc}")
    print(f"wrote {out_mp4.relative_to(ROOT)} ({out_mp4.stat().st_size / 1_048_576:.2f} MB)")

    palette = DEMO_DIR / "_palette.png"
    subprocess.run(
        [
            ffmpeg,
            "-y",
            "-loglevel",
            "error",
            "-i",
            str(out_mp4),
            "-vf",
            "fps=11,scale=760:-1:flags=lanczos,palettegen=stats_mode=diff",
            str(palette),
        ],
        check=True,
    )
    subprocess.run(
        [
            ffmpeg,
            "-y",
            "-loglevel",
            "error",
            "-i",
            str(out_mp4),
            "-i",
            str(palette),
            "-filter_complex",
            "[0:v]fps=11,scale=760:-1:flags=lanczos[x];[x][1:v]paletteuse=dither=bayer:bayer_scale=3:diff_mode=rectangle[out]",
            "-map",
            "[out]",
            "-loop",
            "0",
            str(out_gif),
        ],
        check=True,
    )
    palette.unlink(missing_ok=True)
    print(f"wrote {out_gif.relative_to(ROOT)} ({out_gif.stat().st_size / 1_048_576:.2f} MB)")


def build_static():
    build_banner()
    build_workflow()
    build_pill_flow()


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "all"
    if mode in ("static", "all"):
        build_static()
    if mode in ("video", "all"):
        build_video()
