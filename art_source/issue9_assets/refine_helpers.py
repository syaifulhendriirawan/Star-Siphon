#!/usr/bin/env python3
"""Shared refinement helpers for Issue #9 pixel-art extraction."""

from __future__ import annotations

import sys
from pathlib import Path
import numpy as np
from PIL import Image

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "art_source" / "issue9_assets"))
from pipeline import crop_tight_and_center, extract_sprite_rgba, lift_pure_black  # noqa: E402


def keep_largest_component(rgba: np.ndarray) -> np.ndarray:
    fg = rgba[:, :, 3] > 0
    h, w = fg.shape
    visited = np.zeros_like(fg)
    best: list[tuple[int, int]] = []
    for y in range(h):
        for x in range(w):
            if fg[y, x] and not visited[y, x]:
                stack = [(x, y)]
                visited[y, x] = True
                comp: list[tuple[int, int]] = []
                while stack:
                    cx, cy = stack.pop()
                    comp.append((cx, cy))
                    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                        nx, ny = cx + dx, cy + dy
                        if 0 <= nx < w and 0 <= ny < h and fg[ny, nx] and not visited[ny, nx]:
                            visited[ny, nx] = True
                            stack.append((nx, ny))
                if len(comp) > len(best):
                    best = comp
    keep = np.zeros_like(fg)
    for cx, cy in best:
        keep[cy, cx] = True
    out = rgba.copy()
    out[~keep] = 0
    return out


def keep_large_components(rgba: np.ndarray, min_px: int = 8) -> np.ndarray:
    """Keep all 4-connected opaque blobs >= min_px (useful for sparkles/twinkles/multi-part icons)."""
    fg = rgba[:, :, 3] > 0
    h, w = fg.shape
    visited = np.zeros_like(fg)
    keep = np.zeros_like(fg)
    for y in range(h):
        for x in range(w):
            if fg[y, x] and not visited[y, x]:
                stack = [(x, y)]
                visited[y, x] = True
                comp: list[tuple[int, int]] = []
                while stack:
                    cx, cy = stack.pop()
                    comp.append((cx, cy))
                    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                        nx, ny = cx + dx, cy + dy
                        if 0 <= nx < w and 0 <= ny < h and fg[ny, nx] and not visited[ny, nx]:
                            visited[ny, nx] = True
                            stack.append((nx, ny))
                if len(comp) >= min_px:
                    for cx, cy in comp:
                        keep[cy, cx] = True
    out = rgba.copy()
    out[~keep] = 0
    return out


def quantize_opaque_rgba(rgba: np.ndarray, max_colors: int = 24, keep_saturated: bool = True) -> np.ndarray:
    out = rgba.copy()
    fg = out[:, :, 3] > 0
    if not np.any(fg):
        return out
    arr = out[:, :, :3].astype(np.float32)
    lum = 0.299 * arr[:, :, 0] + 0.587 * arr[:, :, 1] + 0.114 * arr[:, :, 2]
    is_ink = fg & (lum < 44.0)
    if keep_saturated:
        sat = arr.max(axis=2) - arr.min(axis=2)
        is_vivid = fg & (~is_ink) & (sat > 55.0)
        is_neutral = fg & (~is_ink) & (~is_vivid)
    else:
        is_vivid = np.zeros_like(fg)
        is_neutral = fg & (~is_ink)

    q_arr = out[:, :, :3].copy()

    def _quant(mask: np.ndarray, k: int) -> None:
        if int(mask.sum()) == 0 or k < 2:
            return
        px = out[mask][:, :3]
        strip = Image.fromarray(px.reshape(1, -1, 3), "RGB")
        pal = strip.quantize(colors=k, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
        q_px = strip.quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB")
        q_arr[mask] = np.array(q_px).reshape(-1, 3)

    if keep_saturated and np.any(is_vivid):
        _quant(is_neutral, max(4, max_colors // 2))
        _quant(is_vivid, max(4, max_colors - max_colors // 2))
    else:
        _quant(fg & (~is_ink), max(4, max_colors - 1))

    q_arr[is_ink] = np.array([28, 24, 36], dtype=np.uint8)
    out[:, :, :3] = np.where(fg[:, :, None], q_arr, 0)
    out[:, :, 3] = fg.astype(np.uint8) * 255
    out[:, :, :3], _ = lift_pure_black(out[:, :, :3], mask=fg)
    return out


def extract_grid_sprites(
    raw_path: Path,
    grid_w: int,
    grid_h: int,
    cols: int,
    rows: int,
    slots: list[tuple[str, int, int, int, bool, bool]],
    out_dir: Path,
    thresh: float = 22.0,
    keep_vivid: bool = True,
    keep_multi_min_px: int = 0,
) -> list[dict]:
    """
    Extract sprites from a flat-background NB3 sheet.
    slots item: (name, target_w, target_h, max_colors, mirror_sym, allow_empty)
    """
    from asset_extractor_v2 import extract_virtual_grid

    raw_arr = np.array(Image.open(raw_path).convert("RGB"))
    snapped, mad = extract_virtual_grid(raw_arr, grid_w, grid_h)
    bg_rgb = np.median(snapped[0:5, 0:5].reshape(-1, 3), axis=0)
    bg_hex = "#{:02x}{:02x}{:02x}".format(int(bg_rgb[0]), int(bg_rgb[1]), int(bg_rgb[2]))
    cw, ch = grid_w // cols, grid_h // rows
    out_dir.mkdir(parents=True, exist_ok=True)
    report: list[dict] = []
    for idx, (name, tw, th, max_c, mirror_sym, allow_empty) in enumerate(slots):
        if allow_empty:
            continue
        r, c = divmod(idx, cols)
        cell = snapped[r * ch : (r + 1) * ch, c * cw : (c + 1) * cw]
        rgba = extract_sprite_rgba(cell, bg_key=bg_hex, thresh=thresh)
        if keep_multi_min_px > 0:
            rgba = keep_large_components(rgba, min_px=keep_multi_min_px)
        else:
            rgba = keep_largest_component(rgba)
        if mirror_sym:
            ys, xs = np.where(rgba[:, :, 3] > 0)
            tight = rgba[ys.min() : ys.max() + 1, xs.min() : xs.max() + 1]
            w_t = tight.shape[1]
            for x in range(w_t // 2):
                tight[:, w_t - 1 - x] = tight[:, x]
            rgba = tight
        fitted = crop_tight_and_center(rgba, tw, th, margin=1)
        quant = quantize_opaque_rgba(fitted, max_colors=max_c, keep_saturated=keep_vivid)
        out_p = out_dir / f"{name}.png"
        Image.fromarray(quant, "RGBA").save(out_p)
        fg = quant[:, :, 3] > 0
        cols_n = int(len(np.unique(quant[fg][:, :3], axis=0))) if np.any(fg) else 0
        report.append({
            "name": name,
            "size": [tw, th],
            "colors": cols_n,
            "opaque_px": int(fg.sum()),
            "phase_mad": round(mad, 3),
        })
    return report
