# Issue #9 Asset Specification — Star-Siphon *(Working Title)*

Locked from `/grill-me` Rounds 1–2 (`Q1`–`Q13`) on 2027-01-01.
Source of truth for all `nb3-pixel-scene-craft` (V6.2 adapted) generation, refinement, atlas packing, and QA audits.

## 1. Pipeline & Non-Negotiable Guardrails
- **Mode**: Adapted NB3 V6.2 for **top-down 2D / Layered 2.5D sci-fi** (no 2:1 isometric 3D greybox / tree pits).
- **Mandatory Pilot Gate**: Verify `C0` (`256×144` logical → `1344×756` @ `5.25×`) at `300%` zoom before batch generation.
- **Extraction**: Phase-locked `3×3` core-median sampling down to logical virtual pixels (strips JPEG ringing, avoids `2.1×` pixel soup), then manual/programmatic alpha cleanup (`alpha ∈ {0, 255}` on crisp pixel sprites, soft alpha only on thruster glow/nebula mid cloud).
- **Outlines**: Unified `1px` dark structural ink **`#1c1824`** (`pure_black == 0` strictly forbidden).
- **Filter Policy**: `Nearest` on pixel sprites/icons/portraits; native `Linear` on UI fonts and `planet_sphere.gdshader` / `nebula_depletion.gdshader`.
- **Naming**: Latin lowercase `snake_case` only, zero spaces or symbols (Playgama `1.3.2`).
- **Scope Boundary**: Produce & package refined assets + `manifest.json` + preview sheets + audits only. Do **not** modify `.tscn`/`.gd` scenes in `game/` until the user approves visual output.
- **Out of Scope (GDD v2 Cut List)**: Harvester Drones, Hull bar/icon, `$`/Credits, Neon Ocean, Dying Star Core boss, final game title logo.

## 2. Locked Color Palette
| Role | Hex Codes | Notes |
| --- | --- | --- |
| Structural Ink Outline (`1px`) | `#1c1824` | Never pure `#000000` |
| Deep Space / Nebula Far | `#0a0d1b`, `#141933`, `#1c2642`, `#2a1c3f` | Low contrast; dithered for WebGL2 |
| Rig & Station Steel Hull | `#3a485f`, `#5a6e8a`, `#8fa5be`, `#c6d4e3` | Cool slate-steel shading |
| Rig & Station Trim Accent | `#d97f2b`, `#f2a84a` | Sparse industrial amber |
| Reactor / Cockpit / Shard Cyan | `#1a7899`, `#35c8eb`, `#8cf0ff`, `#e0fcff` | High-readability foreground energy |
| Normal `StarCrystal` (Amber-Gold) | `#8f4a19`, `#d9872b`, `#f7c54e`, `#fff3be` | Contrasts sharply against purple-blue nebula |
| Large `StarCrystal` (Magenta) | `#751d52`, `#cc3b8c`, `#f576bd`, `#ffd4ed` | Matches `star_crystal.gd` |
| Hazard `PulsarWave` (Orange-Red) | `#8c2419`, `#e05128`, `#ff9347`, `#ffebb8` | Telegraphed hazard lane |
| Earth `Crystal Forest` Biome | `#109e68`, `#1af08e`, `#7affd4` | Neon emerald-teal |
| Earth `Ion Aurora` Biome | `#33f2ff`, `#e647f5` | Cyan-magenta polar aurora |
| Dr. Nara (Version A — Locked) | Hair `#a8b4c4`/`#e2e8f0`, Skin `#d9a98c`/`#b57e63`, Coat `#cfd9e6`/`#f0f5fa`, Collar `#2f5a87`, Visor `#47e6fa`/`#d9fcff` | Senior scientist, short silver hair, thin cyan visor, white orbital lab coat |

## 3. Virtual Pixel Dimensions & Exact Asset Manifest

### A. `game/assets/atlases/world_atlas.png` (target ≤ `1024×1024`, hard cap ≤ `2048 px`, Godot import: *Lossy WebP*)
1. `mining_rig` (5 banking frames, `64×64` each, facing UP `-Y`):
   - `rig_hard_left`, `rig_tilt_left`, `rig_neutral`, `rig_tilt_right`, `rig_hard_right`
2. `thruster` (2 overlay frames, `32×32` each):
   - `thruster_normal` (cyan plasma cone), `thruster_overdrive` (hot amber-white cone)
3. `star_crystal` (2 normal variants `48×48`, 2 large variants `64×64`, 1 optional hit-crack overlay `48×48`):
   - `crystal_normal_a`, `crystal_normal_b`, `crystal_large_a`, `crystal_large_b`, `crystal_crack_overlay`
4. `star_shard` (2 glint frames, `24×24` each):
   - `shard_glint_a`, `shard_glint_b`
5. `aether_relay_station` (`256×128`, natural height `108` px preserved without squishing):
   - `station_aether_relay` (orbital ring + central downward plasma cannon emitter, zero beam, `emitter_anchor_px: [128, 114]`)
6. `pulsar_wave` (`32×32` icon + `64×64` tileable chevron strip):
   - `pulsar_chevron_tile` (`64×64` horizontal-tileable hazard strip)

### B. `game/assets/atlases/ui_atlas.png` (target ≤ `1024×1024`, hard cap ≤ `2048 px`, Godot import: *Lossy WebP*)
1. **Character Portrait (`64×64`, 1 locked design across all screens)**:
   - `portrait_dr_nara` (Version A: senior scientist, short silver hair, thin cyan visor, white lab coat, blue collar)
2. **9-Slice Chamfered Clean Sci-Fi UI Frames** (crisp pixel edges, minimal layout inspired by `upgrade.png` + subtle corner bevels inspired by `mockup-ui/1–4`):
   - `panel_main_9s` (`48×48`, 9-slice margin 12)
   - `panel_card_9s` (`48×48`, 9-slice margin 12)
   - `panel_card_biome_9s` (`48×48`, 9-slice margin 12, emerald-cyan border)
   - `panel_row_9s` (`32×32`, 9-slice margin 8)
   - `panel_warning_9s` (`48×48`, 9-slice margin 12, amber-red border)
   - `btn_normal_9s`, `btn_hover_9s`, `btn_pressed_9s`, `btn_disabled_9s` (`48×32`, 9-slice margin 10)
   - `btn_accent_normal_9s`, `btn_accent_hover_9s` (`48×32`, 9-slice margin 10, glowing cyan/emerald action)
   - `bar_bg_9s` (`32×16`, 9-slice margin 6)
   - `bar_fill_cyan_9s`, `bar_fill_amber_9s`, `bar_fill_red_9s` (`32×16`, 9-slice margin 6)
   - `pip_empty` (`12×10`), `pip_filled_cyan` (`12×10`), `pip_filled_gold` (`12×10`)
3. **27 Unique Custom Icons (`32×32` each, zero emoji)**:
   - **10 HUD & Action Icons**: `icon_star_shard`, `icon_aether`, `icon_legacy`, `icon_shield`, `icon_heat`, `icon_settings`, `icon_pulsar_warning`, `icon_warp`, `icon_orbital_beam`, `icon_turbo`
   - **11 Upgrade Icons** (`upgrade_catalog.gd`):
     - `icon_upg_rig_laser_power`
     - `icon_upg_rig_heat_control`
     - `icon_upg_rig_shield_magnet`
     - `icon_upg_relay_aether_ratio`
     - `icon_upg_relay_overdrive`
     - `icon_upg_relay_run_duration`
     - `icon_upg_bio_glow_spread`
     - `icon_upg_bio_quota_efficiency`
     - `icon_upg_legacy_resonance_gain`
     - `icon_upg_legacy_starting_aether`
     - `icon_upg_legacy_shard_yield`
   - **6 Mutation Perk Icons** (`perk_catalog.gd`):
     - `icon_perk_crystal_forest`
     - `icon_perk_ion_aurora`
     - `icon_perk_shockwave_vent`
     - `icon_perk_overcharge_chain`
     - `icon_perk_magnetic_surge`
     - `icon_perk_emergency_warp_boost`

### C. Standalone Textures & Icons
- `game/assets/textures/nebula/nebula_far.png` (`640×360`, opaque, seamless wrap, soft IGN/ordered dithering)
- `game/assets/textures/nebula/nebula_mid.png` (`640×360`, RGBA transparent wispy clouds + sparse stars, seamless wrap, dithered)
- `game/assets/textures/planet/earth_mask.png` (`512×256`, grayscale stylized-Earth continents + fissure veins mask, zero text/grid/targets)
- `game/assets/icons/app_icon_512.png`, `app_icon_180.png`, `app_icon_144.png`, `game/assets/icons/app_icon.svg` (text-free orbital glowing planet + vertical plasma beam emblem)

## 4. Storage Layout & Git Policy
- `art_source/issue9_assets/raw/` — Raw NB3 outputs (`.gitignore`)
- `art_source/issue9_assets/work/` — Temporary extraction/packing intermediates (`.gitignore`)
- `art_source/issue9_assets/pilot/` — `C0` pilot swatch raw + extracted + 300% zoom inspection sheet (tracked)
- `art_source/issue9_assets/refined/` — Individual refined RGBA PNG sprites (tracked)
- `art_source/issue9_assets/audit/` — Audit JSON + contact sheets (tracked)
- `art_source/issue9_assets/manifest.json` — Complete atlas rectangle, frame, pivot, and 9-slice metadata (tracked)
- `game/assets/` — Packed production atlases, nebula/planet textures, and web icons (tracked)
