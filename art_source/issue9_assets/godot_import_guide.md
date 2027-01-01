# Panduan Integrasi Aset Issue #9 ke Godot 4.8

Seluruh aset final sudah dikemas rapi di `game/assets/` dan lolos audit otomatis (`art_source/issue9_assets/audit/audit_report.json`: `overall_pass: true`, total **0,502 MB** mentah PNG).

## 1. Pengaturan Import Godot 4.8 (Wajib!)
Setelah membuka proyek `game/` di Godot Editor, pilih file di bawah lalu atur tab **Import** → klik **Reimport**:

| File | Compress Mode | Filter (`TextureFilter`) | Catatan |
| --- | --- | --- | --- |
| `game/assets/atlases/world_atlas.png` (`512×256`) | **Lossy** (WebP, quality `0.90`) | **Nearest** | Atlas 16 sprite dunia (`rig_*`, `thruster_*`, `crystal_*`, `shard_*`, `station_aether_relay`, `pulsar_chevron_tile`) |
| `game/assets/atlases/ui_atlas.png` (`256×512`) | **Lossy** (WebP, quality `0.90`) | **Nearest** | Atlas 46 aset UI (`portrait_dr_nara`, `panel_*_9s`, `btn_*_9s`, `bar_*_9s`, `pip_*`, 27 ikon) |
| `game/assets/textures/nebula/nebula_far.png` (`640×360`) | **Lossy** (WebP, quality `0.85`) | **Linear** (atau **Nearest**) | *Seamless* horizontal & vertikal; set `CanvasItem -> Texture Repeat: Enabled` |
| `game/assets/textures/nebula/nebula_mid.png` (`640×360`) | **Lossy** (WebP, quality `0.85`) | **Linear** (atau **Nearest**) | *Seamless* transparan untuk lapis *parallax* depan |
| `game/assets/textures/planet/earth_mask.png` (`512×256`) | **Lossy** (WebP, quality `0.90`) | **Linear** | *Seamless* horizontal; siap jadi uniform `sampler2D` di `planet_sphere.gdshader` |

## 2. Koordinat Atlas & *9-Slice*
Sumber kebenaran koordinat (`x`, `y`, `w`, `h`, `pivot`, `emitter_anchor_px`, `nine_slice_margin`):
- `art_source/issue9_assets/manifest.json`
- Di Godot, gunakan **`AtlasTexture`** (memakai `world_atlas.png` / `ui_atlas.png` sebagai *Atlas* + `region = Rect2(x, y, w, h)`) atau **`StyleBoxTexture`** dengan `texture_margin_left/right/top/bottom` sesuai nilai `nine_slice_margin` pada `manifest.json` (`12` untuk panel utama/kartu, `10` untuk tombol, `8` untuk baris, `6` untuk progress bar).

## 3. Ikon Web / PWA (`game/export_presets.cfg`)
Siap dihubungkan ke preset ekspor Web:
- `config/icon="res://assets/icons/app_icon.svg"`
- `progressive_web_app/icon_144x144="res://assets/icons/app_icon_144.png"`
- `progressive_web_app/icon_180x180="res://assets/icons/app_icon_180.png"`
- `progressive_web_app/icon_512x512="res://assets/icons/app_icon_512.png"`

## 4. Pemetaan ke Scene Godot (Langkah Berikutnya Setelah Review Visual)
1. **`MiningRig`** (`mining_rig.tscn` / `mining_rig.gd`): ganti 5 poligon `Hull*` dengan `Sprite2D` (`rig_hard_left` .. `rig_hard_right`) + `thruster_normal`/`thruster_overdrive`.
2. **`StarCrystal` & `StarShardPickup`**: ganti poligon dengan `crystal_normal_{a,b}`, `crystal_large_{a,b}`, `crystal_crack_overlay`, dan `shard_glint_{a,b}`.
3. **`StationHub`** (`CannonAnchor`): ganti 3 `ColorRect` dengan `station_aether_relay` (`emitter_anchor_px: [128, 114]`).
4. **`DrNaraPortrait`** (`dr_nara_portrait.tscn`): ganti `_draw()` geometris dengan `portrait_dr_nara` (`64×64`, set `custom_minimum_size = Vector2(64, 64)` agar piksel 1:1 tajam!).
5. **`ScifiTheme`** (`scifi_theme.gd`): ganti `StyleBoxFlat` dengan `StyleBoxTexture` dari `ui_atlas.png` + tempelkan 27 ikon ke HUD, `UpgradePanel`, dan `PerkDraftOverlay`.
6. **`NebulaBackdrop` & `planet_sphere.gdshader`**: pasang `nebula_far.png` / `nebula_mid.png` + *dithering* `Nebula Depletion`, serta opsi sampling `earth_mask.png` pada planet.
