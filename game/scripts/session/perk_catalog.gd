class_name PerkCatalog
extends RefCounted
## Single data-driven catalog for the 6 canonical Mutation Perks, deterministic
## 1-of-3 draft generation (prioritizing unowned perks), and pure effect math.

const ID_CRYSTAL_FOREST: String = "crystal_forest"
const ID_ION_AURORA: String = "ion_aurora"
const ID_SHOCKWAVE_VENT: String = "shockwave_vent"
const ID_OVERCHARGE_CHAIN: String = "overcharge_chain"
const ID_MAGNETIC_SURGE: String = "magnetic_surge"
const ID_EMERGENCY_WARP_BOOST: String = "emergency_warp_boost"

const BIOME_CRYSTAL_FOREST: String = "crystal_forest"
const BIOME_ION_AURORA: String = "ion_aurora"

const ACCENT_BIOME: String = "biome"
const ACCENT_TACTICAL: String = "tactical"

const DEFAULT_DRAFT_COUNT: int = 3
const DEFAULT_PERK_RNG_SEED: int = 7919

const CRYSTAL_FOREST_RANGE: float = 220.0
const CRYSTAL_FOREST_DPS_RATIO: float = 0.60

const ION_AURORA_COOL_PER_STACK: float = 0.45
const ION_AURORA_COMBO_WINDOW: float = 3.0
const ION_AURORA_COMBO_CAP: int = 10
const ION_AURORA_COMBO_RATE_PER_STACK: float = 0.15

const OVERCHARGE_CHAIN_MAX_DEPTH: int = 2
const MAGNETIC_SURGE_RADIUS: float = 9999.0

const ALL_IDS: Array[String] = [
	ID_CRYSTAL_FOREST,
	ID_ION_AURORA,
	ID_SHOCKWAVE_VENT,
	ID_OVERCHARGE_CHAIN,
	ID_MAGNETIC_SURGE,
	ID_EMERGENCY_WARP_BOOST,
]


class PerkDef:
	var id: String
	var display_name: String
	var short_desc: String
	var role_tag: String
	var biome_id: String
	var accent_kind: String

	func _init(
		p_id: String,
		p_display_name: String,
		p_short_desc: String,
		p_role_tag: String,
		p_biome_id: String,
		p_accent_kind: String
	) -> void:
		id = p_id
		display_name = p_display_name
		short_desc = p_short_desc
		role_tag = p_role_tag
		biome_id = p_biome_id
		accent_kind = p_accent_kind


static var _cached_defs: Array[PerkDef] = []
static var _cached_by_id: Dictionary[String, PerkDef] = {}


static func _ensure_initialized() -> void:
	if not _cached_defs.is_empty():
		return
	var defs: Array[PerkDef] = [
		PerkDef.new(
			ID_CRYSTAL_FOREST,
			"Crystal Forest",
			"Laser ricochets to nearby crystals",
			"BIOME",
			BIOME_CRYSTAL_FOREST,
			ACCENT_BIOME
		),
		PerkDef.new(
			ID_ION_AURORA,
			"Ion Aurora",
			"Faster heat cool & shatter combo bonus",
			"BIOME",
			BIOME_ION_AURORA,
			ACCENT_BIOME
		),
		PerkDef.new(
			ID_SHOCKWAVE_VENT,
			"Shockwave Vent",
			"Heat Vent blasts wider & hits harder",
			"VENT",
			"",
			ACCENT_TACTICAL
		),
		PerkDef.new(
			ID_OVERCHARGE_CHAIN,
			"Overcharge Chain",
			"Large crystals burst nearby crystals",
			"CHAIN",
			"",
			ACCENT_TACTICAL
		),
		PerkDef.new(
			ID_MAGNETIC_SURGE,
			"Magnetic Surge",
			"Boost pulls every Star Shard in arena",
			"MAGNET",
			"",
			ACCENT_TACTICAL
		),
		PerkDef.new(
			ID_EMERGENCY_WARP_BOOST,
			"Emergency Warp Boost",
			"Shield-break warp grants bonus Aether",
			"WARP",
			"",
			ACCENT_TACTICAL
		),
	]
	_cached_defs = defs
	_cached_by_id.clear()
	for def: PerkDef in _cached_defs:
		_cached_by_id[def.id] = def


static func get_all_defs() -> Array[PerkDef]:
	_ensure_initialized()
	return _cached_defs.duplicate()


static func get_perk_def(perk_id: String) -> PerkDef:
	_ensure_initialized()
	return _cached_by_id.get(perk_id, null) as PerkDef


static func generate_draft_options(
	active_perks: Array[String],
	rng: RandomNumberGenerator,
	count: int = DEFAULT_DRAFT_COUNT
) -> Array[String]:
	_ensure_initialized()
	var target_count: int = clampi(count, 0, _cached_defs.size())
	if target_count == 0:
		return []
	var unowned: Array[String] = []
	var owned: Array[String] = []
	for def: PerkDef in _cached_defs:
		if active_perks.has(def.id):
			owned.append(def.id)
		else:
			unowned.append(def.id)

	var active_rng: RandomNumberGenerator = rng
	if active_rng == null:
		active_rng = RandomNumberGenerator.new()
		active_rng.seed = DEFAULT_PERK_RNG_SEED

	_shuffle_strings(unowned, active_rng)
	_shuffle_strings(owned, active_rng)

	var picked: Array[String] = []
	for perk_id: String in unowned:
		if picked.size() >= target_count:
			break
		picked.append(perk_id)
	for perk_id: String in owned:
		if picked.size() >= target_count:
			break
		if not picked.has(perk_id):
			picked.append(perk_id)
	return picked


static func get_crystal_forest_bounces(stacks: int) -> int:
	return maxi(0, stacks)


static func get_ion_aurora_cool_mult(stacks: int) -> float:
	return 1.0 + float(maxi(0, stacks)) * ION_AURORA_COOL_PER_STACK


static func get_ion_aurora_combo_bonus(base_reward: int, combo_count: int, stacks: int) -> int:
	if stacks <= 0 or combo_count < 2 or base_reward <= 0:
		return 0
	var steps: int = mini(ION_AURORA_COMBO_CAP - 1, combo_count - 1)
	var ratio: float = float(stacks) * ION_AURORA_COMBO_RATE_PER_STACK * float(steps)
	return maxi(1, roundi(float(base_reward) * ratio))


static func get_shockwave_vent_radius_mult(stacks: int) -> float:
	if stacks <= 0:
		return 1.0
	return minf(3.0, 1.75 + 0.35 * float(stacks - 1))


static func get_shockwave_vent_damage_mult(stacks: int) -> float:
	if stacks <= 0:
		return 1.0
	return 2.0 + 0.50 * float(stacks - 1)


static func get_overcharge_chain_radius(stacks: int) -> float:
	if stacks <= 0:
		return 0.0
	return 155.0 + 25.0 * float(stacks - 1)


static func get_overcharge_chain_damage(stacks: int) -> float:
	if stacks <= 0:
		return 0.0
	return 50.0 + 20.0 * float(stacks - 1)


static func get_magnetic_surge_accel_mult(stacks: int) -> float:
	if stacks <= 0:
		return 1.0
	return 2.2 + 0.4 * float(stacks - 1)


static func get_magnetic_surge_speed_mult(stacks: int) -> float:
	if stacks <= 0:
		return 1.0
	return 1.8 + 0.3 * float(stacks - 1)


const EMERGENCY_WARP_BONUS_PER_STACK: float = 0.25
const EMERGENCY_WARP_MAX_RATIO: float = 0.75
const EMERGENCY_WARP_MIN_FLOOR: int = 4

static func get_emergency_warp_bonus(base_aether: int, stacks: int) -> int:
	if stacks <= 0 or base_aether <= 0:
		return 0
	var bonus_ratio: float = minf(EMERGENCY_WARP_BONUS_PER_STACK * float(stacks), EMERGENCY_WARP_MAX_RATIO)
	return maxi(EMERGENCY_WARP_MIN_FLOOR, roundi(float(base_aether) * bonus_ratio))


static func _shuffle_strings(items: Array[String], rng: RandomNumberGenerator) -> void:
	for i: int in range(items.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		if i != j:
			var tmp: String = items[i]
			items[i] = items[j]
			items[j] = tmp
