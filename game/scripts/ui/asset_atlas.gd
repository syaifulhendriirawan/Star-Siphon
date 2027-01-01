class_name AssetAtlas
extends RefCounted
## Centralized cached loader for Star-Siphon Issue #9 sprite atlases
## (`world_atlas.png` and `ui_atlas.png`, packed from art_source/issue9_assets/manifest.json).
## Uses filter_clip=true on AtlasTexture regions to avoid edge bleeding.

const WORLD_ATLAS_PATH: String = "res://assets/atlases/world_atlas.png"
const UI_ATLAS_PATH: String = "res://assets/atlases/ui_atlas.png"

const WORLD_RECTS: Dictionary = {
	"station_aether_relay": Rect2(2, 2, 256, 128),
	"crystal_large_a": Rect2(260, 2, 64, 64),
	"crystal_large_b": Rect2(326, 2, 64, 64),
	"pulsar_chevron_tile": Rect2(392, 2, 64, 64),
	"rig_hard_left": Rect2(2, 132, 64, 64),
	"rig_hard_right": Rect2(68, 132, 64, 64),
	"rig_neutral": Rect2(134, 132, 64, 64),
	"rig_tilt_left": Rect2(200, 132, 64, 64),
	"rig_tilt_right": Rect2(266, 132, 64, 64),
	"crystal_crack_overlay": Rect2(332, 132, 48, 48),
	"crystal_normal_a": Rect2(382, 132, 48, 48),
	"crystal_normal_b": Rect2(432, 132, 48, 48),
	"thruster_normal": Rect2(2, 198, 32, 32),
	"thruster_overdrive": Rect2(36, 198, 32, 32),
	"shard_glint_a": Rect2(70, 198, 24, 24),
	"shard_glint_b": Rect2(96, 198, 24, 24),
}

const UI_RECTS: Dictionary = {
	"portrait_dr_nara": Rect2(2, 2, 64, 64),
	"panel_card_9s": Rect2(68, 2, 48, 48),
	"panel_card_biome_9s": Rect2(118, 2, 48, 48),
	"panel_main_9s": Rect2(168, 2, 48, 48),
	"panel_warning_9s": Rect2(2, 68, 48, 48),
	"btn_accent_hover_9s": Rect2(52, 68, 48, 32),
	"btn_accent_normal_9s": Rect2(102, 68, 48, 32),
	"btn_disabled_9s": Rect2(152, 68, 48, 32),
	"btn_hover_9s": Rect2(202, 68, 48, 32),
	"btn_normal_9s": Rect2(2, 118, 48, 32),
	"btn_pressed_9s": Rect2(52, 118, 48, 32),
	"icon_aether": Rect2(102, 118, 32, 32),
	"icon_heat": Rect2(136, 118, 32, 32),
	"icon_legacy": Rect2(170, 118, 32, 32),
	"icon_orbital_beam": Rect2(204, 118, 32, 32),
	"icon_perk_crystal_forest": Rect2(2, 152, 32, 32),
	"icon_perk_emergency_warp_boost": Rect2(36, 152, 32, 32),
	"icon_perk_ion_aurora": Rect2(70, 152, 32, 32),
	"icon_perk_magnetic_surge": Rect2(104, 152, 32, 32),
	"icon_perk_overcharge_chain": Rect2(138, 152, 32, 32),
	"icon_perk_shockwave_vent": Rect2(172, 152, 32, 32),
	"icon_pulsar_warning": Rect2(206, 152, 32, 32),
	"icon_settings": Rect2(2, 186, 32, 32),
	"icon_shield": Rect2(36, 186, 32, 32),
	"icon_star_shard": Rect2(70, 186, 32, 32),
	"icon_turbo": Rect2(104, 186, 32, 32),
	"icon_upg_bio_glow_spread": Rect2(138, 186, 32, 32),
	"icon_upg_bio_quota_efficiency": Rect2(172, 186, 32, 32),
	"icon_upg_legacy_resonance_gain": Rect2(206, 186, 32, 32),
	"icon_upg_legacy_shard_yield": Rect2(2, 220, 32, 32),
	"icon_upg_legacy_starting_aether": Rect2(36, 220, 32, 32),
	"icon_upg_relay_aether_ratio": Rect2(70, 220, 32, 32),
	"icon_upg_relay_overdrive": Rect2(104, 220, 32, 32),
	"icon_upg_relay_run_duration": Rect2(138, 220, 32, 32),
	"icon_upg_rig_heat_control": Rect2(172, 220, 32, 32),
	"icon_upg_rig_laser_power": Rect2(206, 220, 32, 32),
	"icon_upg_rig_shield_magnet": Rect2(2, 254, 32, 32),
	"icon_warp": Rect2(36, 254, 32, 32),
	"panel_row_9s": Rect2(70, 254, 32, 32),
	"bar_bg_9s": Rect2(104, 254, 32, 16),
	"bar_fill_amber_9s": Rect2(138, 254, 32, 16),
	"bar_fill_cyan_9s": Rect2(172, 254, 32, 16),
	"bar_fill_red_9s": Rect2(206, 254, 32, 16),
	"pip_empty": Rect2(240, 254, 12, 10),
	"pip_filled_cyan": Rect2(2, 288, 12, 10),
	"pip_filled_gold": Rect2(16, 288, 12, 10),
}

const NINE_SLICE_MARGINS: Dictionary = {
	"panel_main_9s": 12.0,
	"panel_card_9s": 12.0,
	"panel_card_biome_9s": 12.0,
	"panel_warning_9s": 12.0,
	"panel_row_9s": 8.0,
	"btn_normal_9s": 10.0,
	"btn_hover_9s": 10.0,
	"btn_pressed_9s": 10.0,
	"btn_disabled_9s": 10.0,
	"btn_accent_normal_9s": 10.0,
	"btn_accent_hover_9s": 10.0,
	"bar_bg_9s": 6.0,
	"bar_fill_cyan_9s": 6.0,
	"bar_fill_amber_9s": 6.0,
	"bar_fill_red_9s": 6.0,
}

const UPGRADE_ICON_IDS: Dictionary = {
	"rig_laser_power": "icon_upg_rig_laser_power",
	"rig_heat_control": "icon_upg_rig_heat_control",
	"rig_shield_magnet": "icon_upg_rig_shield_magnet",
	"relay_aether_ratio": "icon_upg_relay_aether_ratio",
	"relay_overdrive": "icon_upg_relay_overdrive",
	"relay_run_duration": "icon_upg_relay_run_duration",
	"bio_glow_spread": "icon_upg_bio_glow_spread",
	"bio_quota_efficiency": "icon_upg_bio_quota_efficiency",
	"legacy_resonance_gain": "icon_upg_legacy_resonance_gain",
	"legacy_starting_aether": "icon_upg_legacy_starting_aether",
	"legacy_shard_yield": "icon_upg_legacy_shard_yield",
}

const PERK_ICON_IDS: Dictionary = {
	"crystal_forest": "icon_perk_crystal_forest",
	"ion_aurora": "icon_perk_ion_aurora",
	"shockwave_vent": "icon_perk_shockwave_vent",
	"overcharge_chain": "icon_perk_overcharge_chain",
	"magnetic_surge": "icon_perk_magnetic_surge",
	"emergency_warp_boost": "icon_perk_emergency_warp_boost",
}

static var _world_tex: Texture2D = null
static var _ui_tex: Texture2D = null
static var _world_cache: Dictionary = {}
static var _ui_cache: Dictionary = {}


static func get_world_texture() -> Texture2D:
	if _world_tex == null:
		_world_tex = load(WORLD_ATLAS_PATH) as Texture2D
	return _world_tex


static func get_ui_texture() -> Texture2D:
	if _ui_tex == null:
		_ui_tex = load(UI_ATLAS_PATH) as Texture2D
	return _ui_tex


static func get_world_region(region_id: String) -> AtlasTexture:
	if _world_cache.has(region_id):
		return _world_cache[region_id] as AtlasTexture
	var rect: Variant = WORLD_RECTS.get(region_id, null)
	var tex: Texture2D = get_world_texture()
	if rect == null or tex == null:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = rect as Rect2
	atlas.filter_clip = true
	_world_cache[region_id] = atlas
	return atlas


static func get_ui_region(region_id: String) -> AtlasTexture:
	if _ui_cache.has(region_id):
		return _ui_cache[region_id] as AtlasTexture
	var rect: Variant = UI_RECTS.get(region_id, null)
	var tex: Texture2D = get_ui_texture()
	if rect == null or tex == null:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = rect as Rect2
	atlas.filter_clip = true
	_ui_cache[region_id] = atlas
	return atlas


static func get_upgrade_icon(upgrade_id: String) -> AtlasTexture:
	var icon_id: String = str(UPGRADE_ICON_IDS.get(upgrade_id, ""))
	if icon_id.is_empty():
		return null
	return get_ui_region(icon_id)


static func get_perk_icon(perk_id: String) -> AtlasTexture:
	var icon_id: String = str(PERK_ICON_IDS.get(perk_id, ""))
	if icon_id.is_empty():
		return null
	return get_ui_region(icon_id)


static func make_nine_slice(
	region_id: String,
	content_left: float = 0.0,
	content_top: float = 0.0,
	content_right: float = 0.0,
	content_bottom: float = 0.0,
	modulate_color: Color = Color.WHITE
) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	var tex: AtlasTexture = get_ui_region(region_id)
	if tex != null:
		sb.texture = tex
	var m: float = float(NINE_SLICE_MARGINS.get(region_id, 8.0))
	sb.texture_margin_left = m
	sb.texture_margin_top = m
	sb.texture_margin_right = m
	sb.texture_margin_bottom = m
	sb.content_margin_left = content_left
	sb.content_margin_top = content_top
	sb.content_margin_right = content_right
	sb.content_margin_bottom = content_bottom
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.modulate_color = modulate_color
	return sb
