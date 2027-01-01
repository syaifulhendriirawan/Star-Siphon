#!/usr/bin/env python3
"""
Issue #9 Asset Pipeline — Star-Siphon (Working Title)

Adapts nb3-pixel-scene-craft V6.2 (phase-locked 3x3 core-median extraction,
strict binary alpha, pure-black lift, seamless wrap validation, forensic audit)
for top-down 2D / Layered 2.5D sci-fi sprites, UI 9-slice frames, icons, and atlases.

Usage:
  uv run --no-project --with pillow --with numpy python art_source/issue9_assets/pipeline.py --help
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from collections import deque
from pathlib import Path
from typing import Dict, List, Tuple

import numpy as np
from PIL import Image, ImageDraw

REPO_ROOT = Path(__file__).resolve().parents[2]
NB3_SCRIPTS = REPO_ROOT / ".agents" / "skills" / "nb3-pixel-scene-craft" / "scripts"
if str(NB3_SCRIPTS) not in sys.path:
    sys.path.insert(0, str(NB3_SCRIPTS))

from asset_extractor_v2 import extract_virtual_grid, verify_tile_seamless  # noqa: E402

INK_RGB = np.array([28, 24, 36], dtype=np.uint8)  # #1c1824 (never pure #000000)
LATIN_SNAKE_RE = re.compile(r"^[a-z0-9_]+\.[a-z0-9]+$")


def hex_to_rgb(h: str) -> np.ndarray:
    h = h.strip().lstrip("#")
    return np.array([int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)], dtype=np.float32)


def lift_pure_black(rgb: np.ndarray, mask: np.ndarray | None = None) -> Tuple[np.ndarray, int]:
    """Replace any pure #000000 pixels with unified structural ink #1c1824."""
    out = rgb.copy()
    is_pb = (out[:, :, 0] == 0) & (out[:, :, 1] == 0) & (out[:, :, 2] == 0)
    if mask is not None:
        is_pb &= mask
    count = int(np.sum(is_pb))
    if count > 0:
        out[is_pb] = INK_RGB
    return out, count


def compute_bg_mask(cell_rgb: np.ndarray, bg_key: str, thresh: float) -> np.ndarray:
    """Detect chroma/flat background pixels either via studio key or custom hex."""
    r = cell_rgb[:, :, 0].astype(np.float32)
    g = cell_rgb[:, :, 1].astype(np.float32)
    b = cell_rgb[:, :, 2].astype(np.float32)

    if bg_key == "green":
        target = np.array([56.0, 200.0, 120.0], dtype=np.float32)
        dist = np.sqrt((r - target[0]) ** 2 + (g - target[1]) ** 2 + (b - target[2]) ** 2)
        return (dist < thresh) | ((g > 150) & (g - r > 55) & (g - b > 30))
    if bg_key == "magenta":
        target = np.array([255.0, 0.0, 255.0], dtype=np.float32)
        dist = np.sqrt((r - target[0]) ** 2 + (g - target[1]) ** 2 + (b - target[2]) ** 2)
        return (dist < thresh * 1.4) | ((r > 190) & (b > 190) & (g < 85))
    target = hex_to_rgb(bg_key)
    dist = np.sqrt((r - target[0]) ** 2 + (g - target[1]) ** 2 + (b - target[2]) ** 2)
    return dist < thresh


def sample_corner_bg_rgb(cell_rgb: np.ndarray) -> np.ndarray:
    """Estimate flat background color from median of the 4 outer corner 3x3 patches."""
    h, w = cell_rgb.shape[:2]
    patches = [
        cell_rgb[0 : min(3, h), 0 : min(3, w)],
        cell_rgb[0 : min(3, h), max(0, w - 3) : w],
        cell_rgb[max(0, h - 3) : h, 0 : min(3, w)],
        cell_rgb[max(0, h - 3) : h, max(0, w - 3) : w],
    ]
    pts = np.concatenate([p.reshape(-1, 3) for p in patches], axis=0)
    return np.median(pts, axis=0).astype(np.float32)


def extract_sprite_rgba(
    cell_rgb: np.ndarray,
    bg_key: str = "auto",
    thresh: float = 34.0,
    clean_enclosed: bool = False,
) -> np.ndarray:
    """Flood-fill outer background to strict binary alpha {0, 255} with fringe despill."""
    h, w = cell_rgb.shape[:2]
    if bg_key == "auto":
        corner = sample_corner_bg_rgb(cell_rgb)
        key_hex = "#{:02x}{:02x}{:02x}".format(int(corner[0]), int(corner[1]), int(corner[2]))
        chroma = compute_bg_mask(cell_rgb, key_hex, thresh)
        fringe_key = key_hex
    else:
        chroma = compute_bg_mask(cell_rgb, bg_key, thresh)
        fringe_key = bg_key

    bg = np.zeros((h, w), dtype=bool)
    q: deque[Tuple[int, int]] = deque()
    for x in range(w):
        for y in (0, h - 1):
            if chroma[y, x] and not bg[y, x]:
                bg[y, x] = True
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if chroma[y, x] and not bg[y, x]:
                bg[y, x] = True
                q.append((x, y))
    while q:
        x, y = q.popleft()
        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny < h and chroma[ny, nx] and not bg[ny, nx]:
                bg[ny, nx] = True
                q.append((nx, ny))

    if clean_enclosed:
        strict_chroma = compute_bg_mask(cell_rgb, fringe_key, thresh * 0.72)
        bg |= strict_chroma

    fg = ~bg
    # Strip 1px background-tinted fringe strictly on exposed outer edge
    if bg_key in ("green", "magenta"):
        dil_bg = np.zeros_like(bg)
        dil_bg[1:, :] |= bg[:-1, :]
        dil_bg[:-1, :] |= bg[1:, :]
        dil_bg[:, 1:] |= bg[:, :-1]
        dil_bg[:, :-1] |= bg[:, 1:]
        fringe = fg & dil_bg & compute_bg_mask(cell_rgb, fringe_key, thresh * 1.35)
        fg &= ~fringe

    out_rgb, _ = lift_pure_black(cell_rgb, mask=fg)
    rgba = np.zeros((h, w, 4), dtype=np.uint8)
    rgba[:, :, :3] = out_rgb
    rgba[:, :, 3] = fg.astype(np.uint8) * 255
    rgba[~fg, :3] = 0
    return rgba


def crop_tight_and_center(rgba: np.ndarray, target_w: int, target_h: int, margin: int = 1) -> np.ndarray:
    """Crop tight to opaque pixels and center on target_w x target_h without distorting pixels."""
    ys, xs = np.where(rgba[:, :, 3] > 0)
    if len(xs) == 0:
        return np.zeros((target_h, target_w, 4), dtype=np.uint8)
    crop = rgba[ys.min() : ys.max() + 1, xs.min() : xs.max() + 1]
    ch, cw = crop.shape[:2]

    max_w = max(1, target_w - margin * 2)
    max_h = max(1, target_h - margin * 2)
    if cw > max_w or ch > max_h:
        # Downscale cleanly with NEAREST only if slightly oversized
        scale = min(max_w / float(cw), max_h / float(ch))
        nw = max(1, int(round(cw * scale)))
        nh = max(1, int(round(ch * scale)))
        crop = np.array(Image.fromarray(crop, "RGBA").resize((nw, nh), Image.Resampling.NEAREST))
        ch, cw = crop.shape[:2]

    canvas = np.zeros((target_h, target_w, 4), dtype=np.uint8)
    ox = (target_w - cw) // 2
    oy = (target_h - ch) // 2
    canvas[oy : oy + ch, ox : ox + cw] = crop
    return canvas


def cmd_inspect_pilot(args: argparse.Namespace) -> None:
    raw_path = Path(args.raw).resolve()
    out_dir = Path(args.out_dir).resolve()
    out_dir.mkdir(parents=True, exist_ok=True)
    gw, gh = [int(v) for v in args.grid.lower().split("x")]

    raw_im = Image.open(raw_path).convert("RGB")
    raw_arr = np.array(raw_im)
    snapped, mad = extract_virtual_grid(raw_arr, gw, gh)
    lifted, pb_lifted = lift_pure_black(snapped)

    im_1x = Image.fromarray(lifted, "RGB")
    im_1x.save(out_dir / "c0_1x.png")
    im_1x.resize((gw * 3, gh * 3), Image.Resampling.NEAREST).save(out_dir / "c0_300pct.png")
    im_1x.resize((gw * 5, gh * 5), Image.Resampling.NEAREST).save(out_dir / "c0_5x.png")

    pb_raw = int(np.sum((raw_arr[:, :, 0] == 0) & (raw_arr[:, :, 1] == 0) & (raw_arr[:, :, 2] == 0)))
    pb_after = int(np.sum((lifted[:, :, 0] == 0) & (lifted[:, :, 1] == 0) & (lifted[:, :, 2] == 0)))
    unique_colors = int(len(np.unique(lifted.reshape(-1, 3), axis=0)))

    report = {
        "raw_path": str(raw_path),
        "raw_size": list(raw_im.size),
        "logical_grid": [gw, gh],
        "phase_mad": round(mad, 3),
        "pure_black_raw": pb_raw,
        "pure_black_lifted": pb_lifted,
        "pure_black_final": pb_after,
        "unique_colors_1x": unique_colors,
        "outputs": [
            str(out_dir / "c0_1x.png"),
            str(out_dir / "c0_300pct.png"),
            str(out_dir / "c0_5x.png"),
        ],
    }
    (out_dir / "c0_report.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
    print(json.dumps(report, indent=2))


def cmd_extract_sheet(args: argparse.Namespace) -> None:
    raw_path = Path(args.raw).resolve()
    out_dir = Path(args.out_dir).resolve()
    out_dir.mkdir(parents=True, exist_ok=True)
    gw, gh = [int(v) for v in args.grid.lower().split("x")]
    tw, th = [int(v) for v in args.target.lower().split("x")]
    raw_arr = np.array(Image.open(raw_path).convert("RGB"))
    snapped, mad = extract_virtual_grid(raw_arr, gw, gh)

    names = [n.strip() for n in args.names.split(",") if n.strip()]
    cw, ch = gw // args.cols, gh // args.rows
    results: List[Dict] = []
    for idx, name in enumerate(names):
        r, c = divmod(idx, args.cols)
        cell = snapped[r * ch : (r + 1) * ch, c * cw : (c + 1) * cw]
        rgba = extract_sprite_rgba(
            cell,
            bg_key=args.key,
            thresh=args.thresh,
            clean_enclosed=args.clean_enclosed,
        )
        if args.center:
            rgba = crop_tight_and_center(rgba, tw, th, margin=args.margin)
        elif rgba.shape[1] != tw or rgba.shape[0] != th:
            rgba = crop_tight_and_center(rgba, tw, th, margin=args.margin)
        out_p = out_dir / f"{name}.png"
        Image.fromarray(rgba, "RGBA").save(out_p)
        a = rgba[:, :, 3]
        fg = a > 0
        results.append({
            "name": name,
            "size": [int(rgba.shape[1]), int(rgba.shape[0])],
            "opaque_px": int(fg.sum()),
            "non_binary_alpha": int(np.sum((a > 0) & (a < 255))),
            "pure_black_px": int(np.sum(fg & (rgba[:, :, 0] == 0) & (rgba[:, :, 1] == 0) & (rgba[:, :, 2] == 0))),
        })
    print(json.dumps({"grid": [gw, gh], "phase_mad": round(mad, 3), "sprites": results}, indent=2))


def cmd_pack_atlas(args: argparse.Namespace) -> None:
    src_dir = Path(args.src_dir).resolve()
    out_atlas = Path(args.out_atlas).resolve()
    out_manifest = Path(args.out_manifest).resolve()
    preview_path = Path(args.preview).resolve() if args.preview else None
    pad = args.pad
    max_size = args.max_size

    spec_items = json.loads(Path(args.spec_json).read_text(encoding="utf-8"))
    images: List[Tuple[Dict, Image.Image]] = []
    for item in spec_items:
        p = src_dir / item["file"]
        im = Image.open(p).convert("RGBA")
        images.append((item, im))

    # Shelf-pack tallest first for dense atlas packing
    images.sort(key=lambda pair: (-pair[1].height, -pair[1].width, pair[0]["id"]))

    def try_pack(atlas_w: int) -> Tuple[int, int, List[Dict]] | None:
        x, y, shelf_h = pad, pad, 0
        placed: List[Dict] = []
        for item, im in images:
            w, h = im.size
            if w + pad * 2 > atlas_w:
                return None
            if x + w + pad > atlas_w:
                x = pad
                y += shelf_h + pad
                shelf_h = 0
            placed.append({**item, "x": x, "y": y, "w": w, "h": h, "_im": im})
            x += w + pad
            shelf_h = max(shelf_h, h)
        total_h = y + shelf_h + pad
        if total_h > max_size:
            return None
        return atlas_w, total_h, placed

    def next_pow2(n: int) -> int:
        p = 64
        while p < n:
            p *= 2
        return p

    chosen = None
    for cand_w in (256, 384, 512, 640, 768, 1024, 1536, 2048):
        if cand_w > max_size:
            break
        res = try_pack(cand_w)
        if res is not None:
            pw, ph = next_pow2(res[0]), next_pow2(res[1])
            if pw <= max_size and ph <= max_size:
                if chosen is None or (pw * ph) < (chosen[0] * chosen[1]):
                    chosen = (pw, ph, res[2])

    if chosen is None:
        raise RuntimeError(f"Could not fit sprites within {max_size}x{max_size} atlas")

    atlas_w, atlas_h, placed = chosen
    atlas = Image.new("RGBA", (atlas_w, atlas_h), (0, 0, 0, 0))
    entries = []
    for entry in placed:
        im = entry.pop("_im")
        atlas.paste(im, (entry["x"], entry["y"]))
        entries.append(entry)

    out_atlas.parent.mkdir(parents=True, exist_ok=True)
    atlas.save(out_atlas)

    if preview_path is not None:
        preview_path.parent.mkdir(parents=True, exist_ok=True)
        # Checkerboard backing at 2x zoom with thin box bounds
        scale = 2 if max(atlas_w, atlas_h) <= 512 else 1
        pw, ph = atlas_w * scale, atlas_h * scale
        bg = Image.new("RGBA", (pw, ph), (28, 34, 48, 255))
        draw = ImageDraw.Draw(bg)
        tile = 16
        for ty in range(0, ph, tile):
            for tx in range(0, pw, tile):
                if ((tx // tile) + (ty // tile)) % 2 == 0:
                    draw.rectangle([tx, ty, tx + tile - 1, ty + tile - 1], fill=(38, 46, 64, 255))
        bg.alpha_composite(atlas.resize((pw, ph), Image.Resampling.NEAREST))
        for e in entries:
            x0, y0 = e["x"] * scale, e["y"] * scale
            x1, y1 = (e["x"] + e["w"]) * scale - 1, (e["y"] + e["h"]) * scale - 1
            draw.rectangle([x0, y0, x1, y1], outline=(53, 200, 235, 160))
        bg.save(preview_path)

    manifest_data = {}
    if out_manifest.exists():
        manifest_data = json.loads(out_manifest.read_text(encoding="utf-8"))
    manifest_data[args.atlas_key] = {
        "path": str(out_atlas.relative_to(REPO_ROOT)).replace("\\", "/"),
        "size": [atlas_w, atlas_h],
        "pad": pad,
        "count": len(entries),
        "sprites": {e["id"]: e for e in sorted(entries, key=lambda d: d["id"])},
    }
    out_manifest.parent.mkdir(parents=True, exist_ok=True)
    out_manifest.write_text(json.dumps(manifest_data, indent=2), encoding="utf-8")
    print(json.dumps({"atlas": args.atlas_key, "size": [atlas_w, atlas_h], "count": len(entries)}, indent=2))


def cmd_audit_assets(args: argparse.Namespace) -> None:
    assets_dir = (REPO_ROOT / "game" / "assets").resolve()
    refined_dir = (REPO_ROOT / "art_source" / "issue9_assets" / "refined").resolve()
    manifest_path = (REPO_ROOT / "art_source" / "issue9_assets" / "manifest.json").resolve()
    report_path = (REPO_ROOT / "art_source" / "issue9_assets" / "audit" / "audit_report.json").resolve()
    report_path.parent.mkdir(parents=True, exist_ok=True)

    issues: List[str] = []
    file_reports: List[Dict] = []
    total_bytes = 0

    for p in sorted(assets_dir.rglob("*")):
        if not p.is_file():
            continue
        total_bytes += p.stat().st_size
        if not LATIN_SNAKE_RE.match(p.name):
            issues.append(f"Non-Latin/non-snake_case filename: {p.relative_to(REPO_ROOT)}")
        if p.suffix.lower() == ".png":
            im = Image.open(p)
            w, h = im.size
            arr = np.array(im.convert("RGBA"))
            a = arr[:, :, 3]
            fg = a > 0
            pb = int(np.sum(fg & (arr[:, :, 0] == 0) & (arr[:, :, 1] == 0) & (arr[:, :, 2] == 0)))
            non_bin = int(np.sum((a > 0) & (a < 255)))
            rec = {
                "file": str(p.relative_to(REPO_ROOT)).replace("\\", "/"),
                "size": [w, h],
                "bytes": p.stat().st_size,
                "pure_black_px": pb,
                "non_binary_alpha": non_bin,
            }
            if max(w, h) > 2048:
                issues.append(f"Exceeds 2048 px cap: {rec['file']} ({w}x{h})")
            if pb > 0:
                issues.append(f"Pure #000000 pixels ({pb}) in {rec['file']}")
            if "atlases" in p.parts and non_bin > 0 and "thruster" not in p.name:
                # Atlases allow thruster glow semi-alpha only if explicitly intentional
                rec["note"] = "contains_semi_alpha_pixels"
            file_reports.append(rec)

    seamless_checks = []
    for name in ("nebula_far.png", "nebula_mid.png"):
        tp = assets_dir / "textures" / "nebula" / name
        if tp.exists():
            sc = verify_tile_seamless(tp)
            seamless_checks.append(sc)
            if not sc["pass"]:
                issues.append(f"Seamless check failed: {name} -> {sc}")

    refined_count = len(list(refined_dir.rglob("*.png"))) if refined_dir.exists() else 0
    manifest_ok = manifest_path.exists()
    if not manifest_ok:
        issues.append("Missing manifest.json")

    report = {
        "overall_pass": len(issues) == 0,
        "total_assets_bytes": total_bytes,
        "total_assets_mb": round(total_bytes / (1024 * 1024), 3),
        "refined_png_count": refined_count,
        "manifest_exists": manifest_ok,
        "seamless_checks": seamless_checks,
        "files": file_reports,
        "issues": issues,
    }
    report_path.write_text(json.dumps(report, indent=2), encoding="utf-8")
    print(json.dumps(report, indent=2))
    if issues:
        sys.exit(1)


def main() -> None:
    ap = argparse.ArgumentParser(description="Star-Siphon Issue #9 Pixel Asset Pipeline")
    sub = ap.add_subparsers(dest="cmd", required=True)

    p_pi = sub.add_parser("inspect-pilot")
    p_pi.add_argument("--raw", required=True)
    p_pi.add_argument("--grid", default="256x144")
    p_pi.add_argument("--out-dir", required=True)

    p_ex = sub.add_parser("extract-sheet")
    p_ex.add_argument("--raw", required=True)
    p_ex.add_argument("--grid", required=True)
    p_ex.add_argument("--target", required=True)
    p_ex.add_argument("--cols", type=int, required=True)
    p_ex.add_argument("--rows", type=int, required=True)
    p_ex.add_argument("--names", required=True)
    p_ex.add_argument("--key", default="green")
    p_ex.add_argument("--thresh", type=float, default=38.0)
    p_ex.add_argument("--margin", type=int, default=1)
    p_ex.add_argument("--clean-enclosed", action="store_true")
    p_ex.add_argument("--center", action="store_true")
    p_ex.add_argument("--out-dir", required=True)

    p_pa = sub.add_parser("pack-atlas")
    p_pa.add_argument("--src-dir", required=True)
    p_pa.add_argument("--spec-json", required=True)
    p_pa.add_argument("--atlas-key", required=True)
    p_pa.add_argument("--out-atlas", required=True)
    p_pa.add_argument("--out-manifest", required=True)
    p_pa.add_argument("--preview", default="")
    p_pa.add_argument("--pad", type=int, default=2)
    p_pa.add_argument("--max-size", type=int, default=2048)

    sub.add_parser("audit-all")

    args = ap.parse_args()
    if args.cmd == "inspect-pilot":
        cmd_inspect_pilot(args)
    elif args.cmd == "extract-sheet":
        cmd_extract_sheet(args)
    elif args.cmd == "pack-atlas":
        cmd_pack_atlas(args)
    elif args.cmd == "audit-all":
        cmd_audit_assets(args)


if __name__ == "__main__":
    main()
