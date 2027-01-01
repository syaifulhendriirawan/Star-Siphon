#!/usr/bin/env python3
"""Extract & palette-quantize the 5 approved C0 hero sprites with symmetry polish."""

from __future__ import annotations

import json
import sys
from pathlib import Path
import numpy as np
from PIL import Image

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "art_source" / "issue9_assets"))
from pipeline import crop_tight_and_center, extract_sprite_rgba, lift_pure_black  # noqa: E402


def keep_largest_component(rgba: np.ndarray) -> np.ndarray:
    """Drop stray neighboring crop specks by keeping only the largest 4-connected opaque blob."""
    fg = rgba[:, :, 3] > 0
    h, w = fg.shape
    visited = np.zeros_like(fg)
    best_comp: list[tuple[int, int]] = []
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
                if len(comp) > len(best_comp):
                    best_comp = comp
    keep = np.zeros_like(fg)
    for cx, cy in best_comp:
        keep[cy, cx] = True
    out = rgba.copy()
    out[~keep] = 0
    return out


def quantize_opaque_rgba(rgba: np.ndarray, max_colors: int = 24, keep_saturated: bool = True) -> np.ndarray:
    """Quantize opaque pixels cleanly while preserving #1c1824 ink and vivid accents."""
    out = rgba.copy()
    fg = out[:, :, 3] > 0
    if not np.any(fg):
        return out
    arr = out[:, :, :3].astype(np.float32)
    lum = 0.299 * arr[:, :, 0] + 0.587 * arr[:, :, 1] + 0.114 * arr[:, :, 2]
    is_ink = fg & (lum < 44.0)
    if keep_saturated:
        cmax = arr.max(axis=2)
        cmin = arr.min(axis=2)
        sat = cmax - cmin
        is_vivid = fg & (~is_ink) & (sat > 55.0)
        is_neutral = fg & (~is_ink) & (~is_vivid)
    else:
        is_vivid = np.zeros_like(fg)
        is_neutral = fg & (~is_ink)

    q_arr = out[:, :, :3].copy()

    def _quant_subset(mask: np.ndarray, k: int) -> None:
        if int(mask.sum()) == 0 or k < 2:
            return
        px = out[mask][:, :3]
        strip = Image.fromarray(px.reshape(1, -1, 3), "RGB")
        pal = strip.quantize(colors=k, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
        q_px = strip.quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB")
        q_arr[mask] = np.array(q_px).reshape(-1, 3)

    if keep_saturated and np.any(is_vivid):
        _quant_subset(is_neutral, max(4, max_colors // 2))
        _quant_subset(is_vivid, max(4, max_colors - max_colors // 2))
    else:
        _quant_subset(fg & (~is_ink), max(4, max_colors - 1))

    q_arr[is_ink] = np.array([28, 24, 36], dtype=np.uint8)
    out[:, :, :3] = np.where(fg[:, :, None], q_arr, 0)
    out[:, :, 3] = fg.astype(np.uint8) * 255
    out[:, :, :3], _ = lift_pure_black(out[:, :, :3], mask=fg)
    return out


def mirror_symmetric_rgba(rgba: np.ndarray) -> np.ndarray:
    """Enforce exact left-right symmetry using the cleaner left half."""
    h, w = rgba.shape[:2]
    out = rgba.copy()
    mid = w // 2
    for x in range(mid):
        out[:, w - 1 - x] = out[:, x]
    return out


def main() -> None:
    c0_path = REPO_ROOT / "art_source" / "issue9_assets" / "pilot" / "c0_1x.png"
    c0 = np.array(Image.open(c0_path).convert("RGB"))

    world_dir = REPO_ROOT / "art_source" / "issue9_assets" / "refined" / "world"
    ui_dir = REPO_ROOT / "art_source" / "issue9_assets" / "refined" / "ui"
    world_dir.mkdir(parents=True, exist_ok=True)
    ui_dir.mkdir(parents=True, exist_ok=True)

    # Precise non-overlapping crops on c0_1x.png (256x144)
    # Sample exact flat background color from top-left corner
    bg_rgb = np.median(c0[0:6, 0:6].reshape(-1, 3), axis=0)
    bg_hex = "#{:02x}{:02x}{:02x}".format(int(bg_rgb[0]), int(bg_rgb[1]), int(bg_rgb[2]))

    # 1. MiningRig neutral (x: 8..84, y: 30..116) -> 64x64 mirrored + quantized
    rig_crop = c0[30:116, 8:84]
    rig_rgba = extract_sprite_rgba(rig_crop, bg_key=bg_hex, thresh=22.0)
    rig_rgba = keep_largest_component(rig_rgba)
    # Tighten, mirror for exact 1px left/right symmetry, fit cleanly into 64x64
    ys, xs = np.where(rig_rgba[:, :, 3] > 0)
    rig_tight = rig_rgba[ys.min() : ys.max() + 1, xs.min() : xs.max() + 1]
    rig_sym = mirror_symmetric_rgba(rig_tight)
    rig_64 = crop_tight_and_center(rig_sym, 64, 64, margin=1)
    rig_64 = quantize_opaque_rgba(rig_64, max_colors=24, keep_saturated=True)
    Image.fromarray(rig_64, "RGBA").save(world_dir / "rig_neutral.png")

    # 2. StarCrystal normal A (x: 88..146, y: 14..70) -> 48x48
    cn_crop = c0[14:70, 88:146]
    cn_rgba = keep_largest_component(extract_sprite_rgba(cn_crop, bg_key=bg_hex, thresh=22.0))
    cn_48 = crop_tight_and_center(cn_rgba, 48, 48, margin=1)
    cn_48 = quantize_opaque_rgba(cn_48, max_colors=18, keep_saturated=False)
    Image.fromarray(cn_48, "RGBA").save(world_dir / "crystal_normal_a.png")

    # 3. StarCrystal large A (x: 82..144, y: 71..138) -> 64x64
    cl_crop = c0[71:138, 82:144]
    cl_rgba = keep_largest_component(extract_sprite_rgba(cl_crop, bg_key=bg_hex, thresh=22.0))
    cl_64 = crop_tight_and_center(cl_rgba, 64, 64, margin=1)
    cl_64 = quantize_opaque_rgba(cl_64, max_colors=20, keep_saturated=False)
    Image.fromarray(cl_64, "RGBA").save(world_dir / "crystal_large_a.png")

    # 4. StarShard glint A (x: 136..170, y: 52..92) -> 24x24
    sh_crop = c0[52:92, 136:170]
    sh_rgba = keep_largest_component(extract_sprite_rgba(sh_crop, bg_key=bg_hex, thresh=22.0))
    sh_24 = crop_tight_and_center(sh_rgba, 24, 24, margin=1)
    sh_24 = quantize_opaque_rgba(sh_24, max_colors=12, keep_saturated=False)
    Image.fromarray(sh_24, "RGBA").save(world_dir / "shard_glint_a.png")

    # 5. Dr. Nara portrait (exact inner square inside frame -> 64x64)
    # Locate the outer square box in x: 168..252, y: 28..116
    p_zone = c0[28:116, 168:252]
    p_dist = np.sqrt(np.sum((p_zone.astype(float) - bg_rgb) ** 2, axis=2))
    pys, pxs = np.where(p_dist > 14.0)
    bx0, bx1 = 168 + int(pxs.min()), 168 + int(pxs.max()) + 1
    by0, by1 = 28 + int(pys.min()), 28 + int(pys.max()) + 1
    box = c0[by0:by1, bx0:bx1]
    # Trim 2px dark outer padding so crisp cyan frame stays on exact 64x64 edge
    inner = np.array(Image.fromarray(box[1:-1, 1:-1], "RGB").resize((64, 64), Image.Resampling.NEAREST))
    nara_rgba = np.zeros((64, 64, 4), dtype=np.uint8)
    nara_rgba[:, :, :3] = inner
    nara_rgba[:, :, 3] = 255
    nara_rgba = quantize_opaque_rgba(nara_rgba, max_colors=28)
    # Enforce exact 1px #1c1824 outer + 1px #35c8eb inner frame on Dr. Nara portrait
    ink = np.array([28, 24, 36, 255], dtype=np.uint8)
    cyan = np.array([53, 200, 235, 255], dtype=np.uint8)
    nara_rgba[0, :] = ink
    nara_rgba[-1, :] = ink
    nara_rgba[:, 0] = ink
    nara_rgba[:, -1] = ink
    nara_rgba[1, 1:-1] = cyan
    nara_rgba[-2, 1:-1] = cyan
    nara_rgba[1:-1, 1] = cyan
    nara_rgba[1:-1, -2] = cyan
    Image.fromarray(nara_rgba, "RGBA").save(ui_dir / "portrait_dr_nara.png")

    stats = {}
    for p in (
        world_dir / "rig_neutral.png",
        world_dir / "crystal_normal_a.png",
        world_dir / "crystal_large_a.png",
        world_dir / "shard_glint_a.png",
        ui_dir / "portrait_dr_nara.png",
    ):
        a = np.array(Image.open(p).convert("RGBA"))
        fg = a[:, :, 3] > 0
        cols = int(len(np.unique(a[fg][:, :3], axis=0))) if np.any(fg) else 0
        stats[p.name] = {"size": [a.shape[1], a.shape[0]], "colors": cols, "opaque_px": int(fg.sum())}
    print(json.dumps({"bg_hex": bg_hex, "nara_box": [bx0, by0, bx1, by1], "extracted": stats}, indent=2))


if __name__ == "__main__":
    main()
