#!/usr/bin/env python3
"""
Generate mathematically seamless dithered Layered 2.5D nebula textures,
horizontally seamless stylized-Earth continent/vein mask for planet_sphere.gdshader,
and crisp text-free PNG app icons (512, 180, 144) matching app_icon.svg.
"""

from __future__ import annotations

from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

REPO_ROOT = Path(__file__).resolve().parents[2]
NEBULA_DIR = REPO_ROOT / "game" / "assets" / "textures" / "nebula"
PLANET_DIR = REPO_ROOT / "game" / "assets" / "textures" / "planet"
ICON_DIR = REPO_ROOT / "game" / "assets" / "icons"

BAYER_4X4 = np.array([
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
], dtype=np.float32) / 16.0 - 0.5


def tileable_value_noise(h: int, w: int, freq_x: int, freq_y: int, rng: np.random.Generator) -> np.ndarray:
    """Exact periodic 2D value noise via smoothstep interpolation (100% seamless wrap)."""
    grid = rng.random((freq_y, freq_x), dtype=np.float32)
    xs = (np.arange(w, dtype=np.float32) / w) * freq_x
    ys = (np.arange(h, dtype=np.float32) / h) * freq_y
    x0 = np.floor(xs).astype(np.int32) % freq_x
    x1 = (x0 + 1) % freq_x
    y0 = np.floor(ys).astype(np.int32) % freq_y
    y1 = (y0 + 1) % freq_y
    fx = xs - np.floor(xs)
    fy = ys - np.floor(ys)
    ux = fx * fx * (3.0 - 2.0 * fx)
    uy = fy * fy * (3.0 - 2.0 * fy)

    a = grid[y0[:, None], x0[None, :]]
    b = grid[y0[:, None], x1[None, :]]
    c = grid[y1[:, None], x0[None, :]]
    d = grid[y1[:, None], x1[None, :]]
    top = a + (b - a) * ux[None, :]
    bot = c + (d - c) * ux[None, :]
    return top + (bot - top) * uy[:, None]


def tileable_fbm(h: int, w: int, base_fx: int, base_fy: int, octaves: int, seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    acc = np.zeros((h, w), dtype=np.float32)
    amp = 0.5
    norm = 0.0
    fx, fy = base_fx, base_fy
    for _ in range(octaves):
        acc += tileable_value_noise(h, w, fx, fy, rng) * amp
        norm += amp
        amp *= 0.5
        fx *= 2
        fy *= 2
    return acc / max(norm, 1e-6)


def smoothstep(e0: float, e1: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - e0) / max(1e-6, e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def bayer_tile(h: int, w: int) -> np.ndarray:
    return np.tile(BAYER_4X4, (h // 4 + 1, w // 4 + 1))[:h, :w]


def ign_dither(h: int, w: int) -> np.ndarray:
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    return np.mod(52.9829189 * np.mod(xx * 0.06711056 + yy * 0.00583715, 1.0), 1.0) - 0.5


def build_nebula_far(w: int = 640, h: int = 360) -> Image.Image:
    n_a = tileable_fbm(h, w, 4, 2, 5, seed=107)
    n_b = tileable_fbm(h, w, 5, 3, 5, seed=313)
    n_wisp = tileable_fbm(h, w, 8, 4, 4, seed=709)

    lobe_a = smoothstep(0.30, 0.78, n_a)
    lobe_b = smoothstep(0.38, 0.84, n_b)
    wisp = smoothstep(0.56, 0.88, n_wisp) * lobe_a

    # Locked low-contrast dark nebula palette (no pure #000000)
    deep = np.array([10.0, 13.0, 27.0], dtype=np.float32)      # #0a0d1b
    indigo = np.array([20.0, 25.0, 51.0], dtype=np.float32)    # #141933
    teal = np.array([24.0, 48.0, 74.0], dtype=np.float32)      # dark slate-teal
    violet = np.array([46.0, 28.0, 70.0], dtype=np.float32)    # #2e1c46
    ridge = np.array([38.0, 86.0, 114.0], dtype=np.float32)    # subtle cyan dust wisp

    rgb = deep[None, None, :] * np.ones((h, w, 1), dtype=np.float32)
    rgb = rgb * (1.0 - lobe_a[..., None] * 0.80) + indigo * (lobe_a[..., None] * 0.80)
    rgb = rgb * (1.0 - lobe_b[..., None] * 0.60) + violet * (lobe_b[..., None] * 0.60)
    teal_mask = smoothstep(0.42, 0.86, n_a * 0.65 + (1.0 - n_b) * 0.35)
    rgb = rgb * (1.0 - teal_mask[..., None] * 0.55) + teal * (teal_mask[..., None] * 0.55)
    rgb = rgb * (1.0 - wisp[..., None] * 0.38) + ridge * (wisp[..., None] * 0.38)

    # Combined subtle ordered Bayer + IGN dithering prevents 8-bit WebGL2 banding
    dither = bayer_tile(h, w) * 3.2 + ign_dither(h, w) * 1.4
    rgb = np.clip(rgb + dither[..., None], 8.0, 255.0)

    # Sparse crisp far stars (keep 2px away from wrap edge so wrap stays clean)
    rng = np.random.default_rng(404)
    for _ in range(160):
        sx = int(rng.integers(2, w - 2))
        sy = int(rng.integers(2, h - 2))
        bright = float(rng.uniform(110.0, 210.0))
        tint = np.array([bright * 0.82, bright * 0.91, bright], dtype=np.float32)
        if rng.random() < 0.16:
            tint = np.array([bright, bright * 0.88, bright * 0.72], dtype=np.float32)
        rgb[sy, sx] = np.maximum(rgb[sy, sx], tint)
        if bright > 175.0:
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                rgb[sy + dy, sx + dx] = np.maximum(rgb[sy + dy, sx + dx], tint * 0.45)

    return Image.fromarray(rgb.astype(np.uint8), "RGB")


def build_nebula_mid(w: int = 640, h: int = 360) -> Image.Image:
    n_c = tileable_fbm(h, w, 4, 2, 4, seed=911)
    n_d = tileable_fbm(h, w, 6, 3, 4, seed=577)

    # Soft wispy semi-transparent cosmic veil for subtle parallax motion
    alpha_f = smoothstep(0.54, 0.90, n_c * 0.70 + n_d * 0.30)
    teal_veil = np.array([44.0, 108.0, 142.0], dtype=np.float32)
    violet_veil = np.array([98.0, 52.0, 128.0], dtype=np.float32)
    mix_v = smoothstep(0.35, 0.70, n_d)[..., None]
    rgb = teal_veil * (1.0 - mix_v) + violet_veil * mix_v
    rgb = np.clip(rgb + bayer_tile(h, w)[..., None] * 6.0, 18.0, 255.0)
    alpha = np.clip(alpha_f * 92.0 + bayer_tile(h, w) * 14.0, 0.0, 110.0)
    alpha[alpha < 8.0] = 0.0

    rgba = np.zeros((h, w, 4), dtype=np.uint8)
    rgba[:, :, :3] = rgb.astype(np.uint8)
    rgba[:, :, 3] = alpha.astype(np.uint8)

    # Mid-depth crisp diamond twinkling stars
    rng = np.random.default_rng(888)
    for _ in range(56):
        sx = int(rng.integers(4, w - 4))
        sy = int(rng.integers(4, h - 4))
        col = np.array([205, 240, 255, 215], dtype=np.uint8)
        if rng.random() < 0.25:
            col = np.array([255, 224, 178, 195], dtype=np.uint8)
        rgba[sy, sx] = col
        if rng.random() < 0.5:
            dim = np.array([col[0], col[1], col[2], 115], dtype=np.uint8)
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                rgba[sy + dy, sx + dx] = dim

    return Image.fromarray(rgba, "RGBA")


def build_earth_mask(w: int = 512, h: int = 256) -> Image.Image:
    """
    Horizontally seamless GRAYSCALE stylized-Earth continents + ridges + fissure veins
    for planet_sphere.gdshader (zero text, zero grid lines, zero targets).
    Dark values = oceans/ash basins, mid-bright = continents/ridges, brightest = fissure veins.
    """
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    lon = (xx / w) * 2.0 * np.pi - np.pi
    lat = (yy / h - 0.5) * np.pi

    warp_x = (tileable_fbm(h, w, 4, 2, 5, seed=2027) - 0.5) * 0.85
    warp_y = (tileable_fbm(h, w, 4, 2, 5, seed=2029) - 0.5) * 0.55
    n_detail = tileable_fbm(h, w, 8, 4, 6, seed=1337)
    n_coast = tileable_fbm(h, w, 16, 8, 5, seed=7717)
    n_ridge = tileable_fbm(h, w, 16, 8, 4, seed=4242)

    def lobe(lon_c: float, lat_c: float, rx: float, ry: float, weight: float = 1.0) -> np.ndarray:
        dlon = np.arctan2(np.sin(lon + warp_x - lon_c), np.cos(lon + warp_x - lon_c))
        dlat = lat + warp_y - lat_c
        d2 = (dlon / rx) ** 2 + (dlat / ry) ** 2
        return np.exp(-d2 * 1.15) * weight

    land = np.maximum.reduce([
        lobe(-1.82, -0.46, 0.68, 0.46, 0.96),   # North America
        lobe(-1.26, 0.05, 0.24, 0.24, 0.72),    # Central America
        lobe(-1.10, 0.48, 0.36, 0.50, 0.94),    # South America
        lobe(0.28, -0.48, 0.62, 0.28, 0.92),    # Europe
        lobe(0.38, 0.16, 0.48, 0.48, 0.98),     # Africa
        lobe(1.42, -0.42, 0.96, 0.44, 1.00),    # Asia
        lobe(2.24, 0.54, 0.40, 0.26, 0.88),     # Australia
        lobe(-0.56, -1.04, 0.32, 0.20, 0.84),   # Greenland
    ])
    land_h = land + (n_detail - 0.5) * 0.78 + (n_coast - 0.5) * 0.34
    cont = smoothstep(0.42, 0.50, land_h)
    ocean_tex = (0.06 + 0.08 * n_detail)
    elev = cont * (0.46 + 0.34 * n_coast) + (1.0 - cont) * ocean_tex

    # Fine tectonic fissure veins carved across continents (for bioluminescent glow)
    vein_raw = np.abs(n_ridge * 2.0 - 1.0)
    veins = (1.0 - smoothstep(0.025, 0.085, vein_raw)) * (0.18 + 0.82 * cont)
    polar = smoothstep(1.08, 1.42, np.abs(lat) + (n_detail - 0.5) * 0.22) * 0.30

    lum = np.clip(elev + veins * 0.38 + polar, 0.04, 1.0)
    gray = np.clip(lum * 245.0, 12.0, 250.0).astype(np.uint8)
    rgb = np.stack([gray, gray, gray], axis=2)
    return Image.fromarray(rgb, "RGB")


def build_app_icon_png(size: int = 512) -> Image.Image:
    """Crisp text-free emblem matching app_icon.svg (orbital station + plasma beam + glowing planet)."""
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    s = size / 128.0

    def p(v: float) -> int:
        return int(round(v * s))

    # Rounded dark indigo backdrop (#0d1324)
    d.rounded_rectangle([0, 0, size - 1, size - 1], radius=p(22), fill=(13, 19, 36, 255))
    d.rounded_rectangle([p(5), p(5), size - p(6), size - p(6)], radius=p(18), outline=(44, 111, 148, 255), width=max(2, p(2.5)))

    # Subtle stars
    for sx, sy, sr, col in [
        (24, 24, 2.2, (140, 240, 255, 235)),
        (100, 22, 2.2, (224, 252, 255, 255)),
        (96, 54, 1.5, (140, 240, 255, 200)),
        (22, 58, 1.5, (183, 216, 240, 190)),
        (18, 86, 1.2, (140, 240, 255, 160)),
        (108, 80, 1.2, (140, 240, 255, 160)),
    ]:
        d.ellipse([p(sx - sr), p(sy - sr), p(sx + sr), p(sy + sr)], fill=col)

    # Composite refined pixel-art Aether Relay + glowing planet clipped cleanly
    cx, cy, r = p(64), p(98), p(36)
    planet_layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    pd = ImageDraw.Draw(planet_layer)
    pd.ellipse([cx - r - p(5), cy - r - p(5), cx + r + p(5), cy + r + p(5)], fill=(53, 200, 235, 55))
    pd.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(22, 34, 52, 255))
    # Subtle ash continent bands
    pd.ellipse([p(30), p(68), p(74), p(108)], fill=(40, 56, 80, 255))
    pd.ellipse([p(62), p(76), p(102), p(122)], fill=(36, 52, 74, 255))
    # Bioluminescent bloom radiating from orbital beam impact point
    pd.ellipse([p(38), p(63), p(90), p(98)], fill=(16, 158, 104, 195))
    pd.ellipse([p(44), p(63), p(84), p(90)], fill=(26, 240, 142, 230))
    pd.ellipse([p(50), p(63), p(78), p(82)], fill=(122, 255, 212, 245))
    pd.ellipse([cx - r, cy - r, cx + r, cy + r], outline=(53, 200, 235, 235), width=max(2, p(2.4)))
    pmask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(pmask).rounded_rectangle([p(6), p(6), size - p(7), size - p(7)], radius=p(18), fill=255)
    im.alpha_composite(Image.composite(planet_layer, Image.new("RGBA", (size, size), (0, 0, 0, 0)), pmask))

    # Tapered glowing orbital plasma beam onto planet impact point (seamless overlap)
    beam = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    bd = ImageDraw.Draw(beam)
    bd.polygon([(p(58), p(36)), (p(70), p(36)), (p(76), p(72)), (p(52), p(72))], fill=(53, 200, 235, 95))
    bd.polygon([(p(60), p(36)), (p(68), p(36)), (p(71), p(72)), (p(57), p(72))], fill=(53, 200, 235, 195))
    bd.polygon([(p(62), p(36)), (p(66), p(36)), (p(67), p(72)), (p(61), p(72))], fill=(224, 252, 255, 255))
    bd.ellipse([p(52), p(65), p(76), p(77)], fill=(224, 252, 255, 245))
    im.alpha_composite(beam)

    # Paste our ACTUAL refined pixel-art Aether Relay station on top (razor-sharp NEAREST)!
    station_path = REPO_ROOT / "art_source" / "issue9_assets" / "refined" / "world" / "station_aether_relay.png"
    if station_path.exists():
        st = Image.open(station_path).convert("RGBA")
        # Fit wide across upper half of icon (440px wide -> 220px tall scaled cleanly)
        sw = p(114)
        sh = int(round(st.height * (sw / float(st.width))))
        st_s = st.resize((sw, sh), Image.Resampling.NEAREST)
        im.alpha_composite(st_s, ((size - sw) // 2, p(6)))
    return im


def main() -> None:
    NEBULA_DIR.mkdir(parents=True, exist_ok=True)
    PLANET_DIR.mkdir(parents=True, exist_ok=True)
    ICON_DIR.mkdir(parents=True, exist_ok=True)

    build_nebula_far().save(NEBULA_DIR / "nebula_far.png")
    build_nebula_mid().save(NEBULA_DIR / "nebula_mid.png")
    build_earth_mask().save(PLANET_DIR / "earth_mask.png")

    icon_512 = build_app_icon_png(512)
    icon_512.save(ICON_DIR / "app_icon_512.png")
    for sz in (180, 144):
        resized = np.array(icon_512.resize((sz, sz), Image.Resampling.LANCZOS))
        fg = resized[:, :, 3] > 0
        pb = fg & (resized[:, :, 0] == 0) & (resized[:, :, 1] == 0) & (resized[:, :, 2] == 0)
        resized[pb, :3] = (28, 24, 36)
        resized[~fg, :3] = 0
        Image.fromarray(resized, "RGBA").save(ICON_DIR / f"app_icon_{sz}.png")
    print("Generated nebula_far.png, nebula_mid.png, earth_mask.png, app_icon_{512,180,144}.png")


if __name__ == "__main__":
    main()
