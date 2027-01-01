#!/usr/bin/env python3
"""
Deterministic pixel-perfect UI 9-slice frames, progress bars, pips,
tileable pulsar chevron strip, crystal crack overlay, and text-free app_icon.svg.
Matches Star-Siphon Issue #9 locked palette (#1c1824 ink, zero pure #000000).
"""

from __future__ import annotations

from pathlib import Path
import numpy as np
from PIL import Image

REPO_ROOT = Path(__file__).resolve().parents[2]
OUT_REFINED = REPO_ROOT / "art_source" / "issue9_assets" / "refined"
OUT_ICONS = REPO_ROOT / "game" / "assets" / "icons"

INK = (28, 24, 36, 255)          # #1c1824
TRANSP = (0, 0, 0, 0)


def rgba_hex(h: str, a: int = 255) -> tuple[int, int, int, int]:
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def make_chamfered_panel(
    w: int,
    h: int,
    fill: tuple[int, int, int, int],
    border_outer: tuple[int, int, int, int],
    border_inner: tuple[int, int, int, int],
    corner_accent: tuple[int, int, int, int],
    highlight_top: tuple[int, int, int, int],
    chamfer: int = 4,
    bracket_len: int = 7,
) -> Image.Image:
    arr = np.zeros((h, w, 4), dtype=np.uint8)
    for y in range(h):
        for x in range(w):
            # Chamfered diamond corner cut
            dx = min(x, w - 1 - x)
            dy = min(y, h - 1 - y)
            if dx + dy < chamfer:
                continue
            # Outer 1px structural ink
            if dx + dy == chamfer or x == 0 or y == 0 or x == w - 1 or y == h - 1:
                arr[y, x] = border_outer
                continue
            # 1px glowing border ring
            if dx + dy == chamfer + 1 or x == 1 or y == 1 or x == w - 2 or y == h - 2:
                if dx < bracket_len or dy < bracket_len:
                    arr[y, x] = corner_accent
                else:
                    arr[y, x] = border_inner
                continue
            # Subtle inner top bevel sheen (clean upgrade.png minimalism)
            if y == 2 and dx >= chamfer - 1:
                arr[y, x] = highlight_top
                continue
            # Subtle bottom inner shadow line
            if y == h - 3 and dx >= chamfer - 1:
                arr[y, x] = (
                    max(12, fill[0] - 8),
                    max(12, fill[1] - 8),
                    max(18, fill[2] - 8),
                    fill[3],
                )
                continue
            # Subtle 1px diagonal corner inner tick
            if dx + dy == chamfer + 2:
                arr[y, x] = border_inner
                continue
            arr[y, x] = fill
    return Image.fromarray(arr, "RGBA")


def make_bar_track(w: int = 32, h: int = 16) -> Image.Image:
    arr = np.zeros((h, w, 4), dtype=np.uint8)
    fill = rgba_hex("#0d1526", 240)
    shadow = rgba_hex("#09101d", 245)
    inner = rgba_hex("#2c4a66", 255)
    for y in range(h):
        for x in range(w):
            dx = min(x, w - 1 - x)
            dy = min(y, h - 1 - y)
            if dx + dy < 2:
                continue
            if dx + dy == 2 or x == 0 or y == 0 or x == w - 1 or y == h - 1:
                arr[y, x] = INK
            elif dx + dy == 3 or x == 1 or y == 1 or x == w - 2 or y == h - 2:
                arr[y, x] = inner
            elif y == 2:
                arr[y, x] = shadow
            else:
                arr[y, x] = fill
    return Image.fromarray(arr, "RGBA")


def make_bar_fill(
    top_hex: str, mid_hex: str, bot_hex: str, shine_hex: str, w: int = 32, h: int = 16
) -> Image.Image:
    arr = np.zeros((h, w, 4), dtype=np.uint8)
    c_top = rgba_hex(top_hex)
    c_mid = rgba_hex(mid_hex)
    c_bot = rgba_hex(bot_hex)
    c_shine = rgba_hex(shine_hex)
    for y in range(h):
        for x in range(w):
            dx = min(x, w - 1 - x)
            dy = min(y, h - 1 - y)
            if dx + dy < 2 or x < 1 or y < 1 or x > w - 2 or y > h - 2:
                continue
            if y == 2 or y == 3:
                arr[y, x] = c_shine
            elif y < h // 2 - 1:
                arr[y, x] = c_top
            elif y < h - 4:
                arr[y, x] = c_mid
            else:
                arr[y, x] = c_bot
            # Diagonal subtle energy notch (spaced 8px horizontally for crisp tech feel)
            if (x + y) % 8 == 0 and 2 <= y <= h - 4:
                arr[y, x] = (
                    min(255, int(arr[y, x, 0]) + 18),
                    min(255, int(arr[y, x, 1]) + 18),
                    min(255, int(arr[y, x, 2]) + 18),
                    255,
                )
    return Image.fromarray(arr, "RGBA")


def make_pip(fill_hex: str, hi_hex: str, w: int = 12, h: int = 10) -> Image.Image:
    arr = np.zeros((h, w, 4), dtype=np.uint8)
    c_fill = rgba_hex(fill_hex)
    c_hi = rgba_hex(hi_hex)
    for y in range(h):
        for x in range(w):
            dx = min(x, w - 1 - x)
            dy = min(y, h - 1 - y)
            if dx + dy < 1:
                continue
            if dx + dy == 1 or x == 0 or y == 0 or x == w - 1 or y == h - 1:
                arr[y, x] = INK
            elif y == 1 or (x == 1 and y < h - 2):
                arr[y, x] = c_hi
            else:
                arr[y, x] = c_fill
    return Image.fromarray(arr, "RGBA")


def make_pulsar_chevron_tile(size: int = 64) -> Image.Image:
    """Horizontally & vertically tileable warning chevron hazard strip."""
    arr = np.zeros((size, size, 4), dtype=np.uint8)
    edge = rgba_hex("#e05128", 185)
    core = rgba_hex("#ff9347", 215)
    hi = rgba_hex("#ffebb8", 225)
    for y in range(size):
        for x in range(size):
            # Symmetric pointing-right chevron wrapping seamlessly over 64px
            cy = abs(y - size // 2)
            phase = (x - cy) % 32
            if 10 <= phase <= 19:
                if phase in (10, 19):
                    arr[y, x] = edge
                elif 14 <= phase <= 16:
                    arr[y, x] = hi
                else:
                    arr[y, x] = core
    return Image.fromarray(arr, "RGBA")


def make_crystal_crack_overlay(size: int = 48) -> Image.Image:
    """Crisp jagged pale-white/cyan fracture lines for damaged StarCrystals."""
    arr = np.zeros((size, size, 4), dtype=np.uint8)
    c_core = rgba_hex("#fff8dc", 255)
    c_edge = rgba_hex("#1c1824", 255)
    segs = [
        [(24, 10), (22, 16), (26, 22), (23, 29), (25, 36)],
        [(22, 16), (15, 19), (12, 23)],
        [(26, 22), (32, 19), (36, 22)],
        [(23, 29), (17, 32), (14, 35)],
        [(26, 22), (31, 28), (35, 33)],
    ]
    pts = set()
    for seg in segs:
        for (x0, y0), (x1, y1) in zip(seg, seg[1:]):
            steps = max(abs(x1 - x0), abs(y1 - y0))
            for i in range(steps + 1):
                t = i / max(1, steps)
                x = int(round(x0 + (x1 - x0) * t))
                y = int(round(y0 + (y1 - y0) * t))
                if 1 <= x < size - 1 and 1 <= y < size - 1:
                    pts.add((x, y))
    for x, y in pts:
        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            if (x + dx, y + dy) not in pts:
                arr[y + dy, x + dx] = c_edge
    for x, y in pts:
        arr[y, x] = c_core
    return Image.fromarray(arr, "RGBA")


def make_thruster(is_overdrive: bool, w: int = 32, h: int = 32) -> Image.Image:
    """Crisp pixel-art vertical thruster flame cone (pointed downward +Y)."""
    arr = np.zeros((h, w, 4), dtype=np.uint8)
    if is_overdrive:
        outer = rgba_hex("#e05128", 220)
        mid = rgba_hex("#ff9347", 240)
        inner = rgba_hex("#fff3be", 255)
        core = rgba_hex("#fffdf0", 255)
    else:
        outer = rgba_hex("#1a7899", 215)
        mid = rgba_hex("#35c8eb", 240)
        inner = rgba_hex("#8cf0ff", 255)
        core = rgba_hex("#e0fcff", 255)
    cx = (w - 1) / 2.0
    max_y = 29 if is_overdrive else 24
    base_half = 8.5 if is_overdrive else 6.5
    for y in range(2, max_y + 1):
        t = (y - 2) / max(1.0, float(max_y - 2))
        half = base_half * (1.0 - t ** 1.15)
        # Subtle pixel flame notch
        if y in (max_y - 3, max_y - 2):
            half *= 0.85
        for x in range(w):
            d = abs(x - cx)
            if d <= half:
                ratio = d / max(0.5, half)
                if t < 0.38 and ratio < 0.42:
                    arr[y, x] = core
                elif t < 0.62 and ratio < 0.68:
                    arr[y, x] = inner
                elif t < 0.84 and ratio < 0.88:
                    arr[y, x] = mid
                else:
                    arr[y, x] = outer
    return Image.fromarray(arr, "RGBA")


def write_app_icon_svg(path: Path) -> None:
    svg = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" width="128" height="128" shape-rendering="crispEdges">
  <rect width="128" height="128" rx="22" fill="#0d1324"/>
  <rect x="6" y="6" width="116" height="116" rx="18" fill="none" stroke="#2c6f94" stroke-width="3"/>
  <!-- Stars -->
  <rect x="24" y="24" width="3" height="3" fill="#8cf0ff"/>
  <rect x="100" y="22" width="3" height="3" fill="#e0fcff"/>
  <rect x="96" y="54" width="2" height="2" fill="#8cf0ff"/>
  <rect x="22" y="58" width="2" height="2" fill="#b7d8f0"/>
  <!-- Orbital Ring Station -->
  <rect x="34" y="28" width="60" height="8" rx="2" fill="#5a6e8a" stroke="#1c1824" stroke-width="2"/>
  <rect x="22" y="24" width="14" height="16" rx="1" fill="#3a485f" stroke="#1c1824" stroke-width="2"/>
  <rect x="92" y="24" width="14" height="16" rx="1" fill="#3a485f" stroke="#1c1824" stroke-width="2"/>
  <rect x="54" y="20" width="20" height="22" rx="2" fill="#8fa5be" stroke="#1c1824" stroke-width="2"/>
  <rect x="60" y="34" width="8" height="10" fill="#8cf0ff"/>
  <!-- Vertical Orbital Plasma Beam -->
  <rect x="55" y="42" width="18" height="36" fill="#35c8eb" opacity="0.55"/>
  <rect x="60" y="42" width="8" height="38" fill="#e0fcff"/>
  <!-- Glowing Planet -->
  <circle cx="64" cy="96" r="34" fill="#182538" stroke="#1c1824" stroke-width="3"/>
  <clipPath id="pclip"><circle cx="64" cy="96" r="32"/></clipPath>
  <g clip-path="url(#pclip)">
    <path d="M30 82 Q52 72 64 76 Q82 70 98 84 L98 130 L30 130 Z" fill="#25364d"/>
    <path d="M38 78 Q56 64 76 74 Q88 80 78 96 Q62 88 46 98 Z" fill="#1af08e" opacity="0.88"/>
    <path d="M48 74 Q64 66 80 78 Q72 86 58 84 Z" fill="#7affd4"/>
    <ellipse cx="64" cy="75" rx="14" ry="5" fill="#e0fcff" opacity="0.9"/>
  </g>
  <circle cx="64" cy="96" r="33" fill="none" stroke="#35c8eb" stroke-width="2.5" opacity="0.8"/>
</svg>
"""
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(svg, encoding="utf-8")


def main() -> None:
    ui_dir = OUT_REFINED / "ui"
    world_dir = OUT_REFINED / "world"
    ui_dir.mkdir(parents=True, exist_ok=True)
    world_dir.mkdir(parents=True, exist_ok=True)

    # 9-slice panels (minimal clean layout + subtle chamfered pixel brackets)
    make_chamfered_panel(
        48, 48,
        fill=rgba_hex("#0d1526", 232),
        border_outer=INK,
        border_inner=rgba_hex("#2c6f94"),
        corner_accent=rgba_hex("#52dcf7"),
        highlight_top=rgba_hex("#1a2b47", 235),
        chamfer=4, bracket_len=8,
    ).save(ui_dir / "panel_main_9s.png")

    make_chamfered_panel(
        48, 48,
        fill=rgba_hex("#101b30", 242),
        border_outer=INK,
        border_inner=rgba_hex("#357ea3"),
        corner_accent=rgba_hex("#8cf0ff"),
        highlight_top=rgba_hex("#1f3554", 242),
        chamfer=4, bracket_len=9,
    ).save(ui_dir / "panel_card_9s.png")

    make_chamfered_panel(
        48, 48,
        fill=rgba_hex("#0d222b", 244),
        border_outer=INK,
        border_inner=rgba_hex("#18a878"),
        corner_accent=rgba_hex("#7affd4"),
        highlight_top=rgba_hex("#173b40", 244),
        chamfer=4, bracket_len=9,
    ).save(ui_dir / "panel_card_biome_9s.png")

    make_chamfered_panel(
        32, 32,
        fill=rgba_hex("#131f36", 225),
        border_outer=INK,
        border_inner=rgba_hex("#294d6b"),
        corner_accent=rgba_hex("#459ab8"),
        highlight_top=rgba_hex("#1f3252", 228),
        chamfer=2, bracket_len=5,
    ).save(ui_dir / "panel_row_9s.png")

    make_chamfered_panel(
        48, 48,
        fill=rgba_hex("#1f1422", 244),
        border_outer=INK,
        border_inner=rgba_hex("#bf4c2e"),
        corner_accent=rgba_hex("#ff9347"),
        highlight_top=rgba_hex("#36202e", 244),
        chamfer=4, bracket_len=9,
    ).save(ui_dir / "panel_warning_9s.png")

    # 9-slice buttons (48x32)
    make_chamfered_panel(
        48, 32,
        fill=rgba_hex("#19324d", 244),
        border_outer=INK,
        border_inner=rgba_hex("#3596bd"),
        corner_accent=rgba_hex("#8cf0ff"),
        highlight_top=rgba_hex("#2b5278", 244),
        chamfer=3, bracket_len=7,
    ).save(ui_dir / "btn_normal_9s.png")

    make_chamfered_panel(
        48, 32,
        fill=rgba_hex("#23496e", 252),
        border_outer=INK,
        border_inner=rgba_hex("#57d4f2"),
        corner_accent=rgba_hex("#e0fcff"),
        highlight_top=rgba_hex("#386f9e", 252),
        chamfer=3, bracket_len=8,
    ).save(ui_dir / "btn_hover_9s.png")

    make_chamfered_panel(
        48, 32,
        fill=rgba_hex("#102136", 252),
        border_outer=INK,
        border_inner=rgba_hex("#2f7ea1"),
        corner_accent=rgba_hex("#52dcf7"),
        highlight_top=rgba_hex("#0d1a2b", 252),
        chamfer=3, bracket_len=7,
    ).save(ui_dir / "btn_pressed_9s.png")

    make_chamfered_panel(
        48, 32,
        fill=rgba_hex("#1a202c", 190),
        border_outer=INK,
        border_inner=rgba_hex("#3b4659", 210),
        corner_accent=rgba_hex("#546278", 210),
        highlight_top=rgba_hex("#242c3b", 190),
        chamfer=3, bracket_len=6,
    ).save(ui_dir / "btn_disabled_9s.png")

    make_chamfered_panel(
        48, 32,
        fill=rgba_hex("#144d4f", 248),
        border_outer=INK,
        border_inner=rgba_hex("#21d498"),
        corner_accent=rgba_hex("#7affd4"),
        highlight_top=rgba_hex("#1f7370", 248),
        chamfer=3, bracket_len=8,
    ).save(ui_dir / "btn_accent_normal_9s.png")

    make_chamfered_panel(
        48, 32,
        fill=rgba_hex("#1d6b69", 255),
        border_outer=INK,
        border_inner=rgba_hex("#4ef2ba"),
        corner_accent=rgba_hex("#e0fcff"),
        highlight_top=rgba_hex("#2d948c", 255),
        chamfer=3, bracket_len=9,
    ).save(ui_dir / "btn_accent_hover_9s.png")

    # Progress bars & upgrade pips
    make_bar_track().save(ui_dir / "bar_bg_9s.png")
    make_bar_fill("#35c8eb", "#1a95ba", "#136585", "#8cf0ff").save(ui_dir / "bar_fill_cyan_9s.png")
    make_bar_fill("#f7c54e", "#d9872b", "#a35a1d", "#fff3be").save(ui_dir / "bar_fill_amber_9s.png")
    make_bar_fill("#ff7347", "#e04628", "#9e2519", "#ffcca3").save(ui_dir / "bar_fill_red_9s.png")
    make_pip("#182538", "#273b57").save(ui_dir / "pip_empty.png")
    make_pip("#35c8eb", "#a8f4ff").save(ui_dir / "pip_filled_cyan.png")
    make_pip("#f2a84a", "#fff0ad").save(ui_dir / "pip_filled_gold.png")

    # World deterministic overlays
    make_pulsar_chevron_tile(64).save(world_dir / "pulsar_chevron_tile.png")
    make_crystal_crack_overlay(48).save(world_dir / "crystal_crack_overlay.png")
    make_thruster(False, 32, 32).save(world_dir / "thruster_normal.png")
    make_thruster(True, 32, 32).save(world_dir / "thruster_overdrive.png")

    # Crisp text-free SVG app icon
    write_app_icon_svg(OUT_ICONS / "app_icon.svg")
    print("Generated 18 UI 9-slice/pip PNGs, 4 world overlays/thrusters, and app_icon.svg")


if __name__ == "__main__":
    main()
