class_name EconomyState
extends RefCounted
## Pure deterministic economy state separated strictly into Cycle State (reset
## on Blackout) and Permanent State (retained 100% across Blackouts).
## Ready for save/load persistence without Node or SceneTree dependencies.

const SAVE_SCHEMA_VERSION: int = 1
const MAX_PENDING_PERK_DRAFTS: int = 10
const DEFAULT_SHAKE_SCALE: float = 1.0
const DEFAULT_REDUCED_FLASH: bool = false
const DEFAULT_MASTER_VOLUME: float = 1.0
const DEFAULT_MUTED: bool = false
const DEFAULT_TURBO_STRIKE: bool = false

# --- Cycle State (reset on Blackout) ---
var quota_index: int = 1
var quota_target: int = 45
var quota_paid: int = 0
var runs_remaining: int = UpgradeCatalog.RUNS_PER_QUOTA
var extra_run_ad_used: bool = false
var aether_energy: int = 0
var base_upgrade_levels: Dictionary[String, int] = {}
var active_perks: Array[String] = []
var pending_perk_drafts: int = 0
var current_draft_options: Array[String] = []
var strikes_fired_count: int = 0
var turbo_strike_unlocked: bool = false
var turbo_strike_enabled: bool = false
var planet_restoration: float = 0.0
var nebula_depletion: float = 0.0
var endless_mode: bool = false
var pending_act1_complete: bool = false
var pending_act1_is_repeat: bool = false

# --- Permanent State (retained 100% across Blackouts) ---
var legacy_points: int = 0
var legacy_upgrade_levels: Dictionary[String, int] = {}
var discovered_biomes: Array[String] = []
var best_restoration_pct: float = 0.0
var act1_completed: bool = false
var seen_narrative_beats: Array[String] = []
var settings_shake_scale: float = DEFAULT_SHAKE_SCALE
var settings_reduced_flash: bool = DEFAULT_REDUCED_FLASH
var settings_master_volume: float = DEFAULT_MASTER_VOLUME
var settings_muted: bool = DEFAULT_MUTED
var settings_turbo_strike: bool = DEFAULT_TURBO_STRIKE

var _perk_rng := RandomNumberGenerator.new()


func _init() -> void:
	_perk_rng.seed = PerkCatalog.DEFAULT_PERK_RNG_SEED
	_init_upgrade_maps()
	quota_target = UpgradeCatalog.get_quota_target(quota_index)


func get_upgrade_level(upgrade_id: String) -> int:
	var def: UpgradeCatalog.UpgradeDef = UpgradeCatalog.get_upgrade_def(upgrade_id)
	if def == null:
		return 0
	if def.is_permanent:
		return int(legacy_upgrade_levels.get(upgrade_id, 0))
	return int(base_upgrade_levels.get(upgrade_id, 0))


func get_next_upgrade_cost(upgrade_id: String) -> int:
	return UpgradeCatalog.get_cost_for_next_level(upgrade_id, get_upgrade_level(upgrade_id))


func can_purchase_upgrade(upgrade_id: String) -> bool:
	var def: UpgradeCatalog.UpgradeDef = UpgradeCatalog.get_upgrade_def(upgrade_id)
	if def == null:
		return false
	var cost: int = get_next_upgrade_cost(upgrade_id)
	if cost < 0:
		return false
	if def.currency == UpgradeCatalog.CURRENCY_LEGACY:
		return legacy_points >= cost
	return aether_energy >= cost


func purchase_upgrade(upgrade_id: String) -> bool:
	if not can_purchase_upgrade(upgrade_id):
		return false
	var def: UpgradeCatalog.UpgradeDef = UpgradeCatalog.get_upgrade_def(upgrade_id)
	var cost: int = get_next_upgrade_cost(upgrade_id)
	if def.currency == UpgradeCatalog.CURRENCY_LEGACY:
		legacy_points -= cost
		legacy_upgrade_levels[upgrade_id] = get_upgrade_level(upgrade_id) + 1
	else:
		aether_energy -= cost
		base_upgrade_levels[upgrade_id] = get_upgrade_level(upgrade_id) + 1
	return true


func get_effective_shard_to_aether_ratio() -> float:
	var relay_lvl: int = get_upgrade_level(UpgradeCatalog.ID_RELAY_AETHER_RATIO)
	var legacy_lvl: int = get_upgrade_level(UpgradeCatalog.ID_LEGACY_SHARD_YIELD)
	return 1.0 + float(relay_lvl) * 0.15 + float(legacy_lvl) * 0.12


func get_effective_run_duration() -> float:
	var lvl: int = get_upgrade_level(UpgradeCatalog.ID_RELAY_RUN_DURATION)
	return UpgradeCatalog.BASE_RUN_DURATION + float(lvl) * 2.0


func get_effective_laser_dps() -> float:
	var lvl: int = get_upgrade_level(UpgradeCatalog.ID_RIG_LASER_POWER)
	return 70.0 + float(lvl) * 14.0


func get_effective_laser_width_bonus() -> float:
	var lvl: int = get_upgrade_level(UpgradeCatalog.ID_RIG_LASER_POWER)
	return float(lvl) * 1.2


func get_effective_max_heat() -> float:
	var lvl: int = get_upgrade_level(UpgradeCatalog.ID_RIG_HEAT_CONTROL)
	return 100.0 + float(lvl) * 15.0


func get_effective_heat_cool_rate() -> float:
	var lvl: int = get_upgrade_level(UpgradeCatalog.ID_RIG_HEAT_CONTROL)
	var base_rate: float = 24.0 + float(lvl) * 5.0
	var aurora_stacks: int = get_perk_stacks(PerkCatalog.ID_ION_AURORA)
	return base_rate * PerkCatalog.get_ion_aurora_cool_mult(aurora_stacks)


func get_perk_stacks(perk_id: String) -> int:
	if perk_id.is_empty():
		return 0
	return active_perks.count(perk_id)


func has_biome_active(biome_id: String) -> bool:
	if biome_id.is_empty():
		return false
	for perk_id: String in active_perks:
		var def: PerkCatalog.PerkDef = PerkCatalog.get_perk_def(perk_id)
		if def != null and def.biome_id == biome_id:
			return true
	return false


func set_perk_draft_seed(seed_value: int) -> void:
	_perk_rng.seed = seed_value


func prepare_perk_draft() -> Array[String]:
	if pending_perk_drafts <= 0:
		current_draft_options.clear()
		return []
	if _has_valid_draft_options():
		return current_draft_options.duplicate()
	current_draft_options = PerkCatalog.generate_draft_options(
		active_perks,
		_perk_rng,
		PerkCatalog.DEFAULT_DRAFT_COUNT
	)
	return current_draft_options.duplicate()


func apply_perk_choice(perk_id: String) -> Dictionary:
	var def: PerkCatalog.PerkDef = PerkCatalog.get_perk_def(perk_id)
	if def == null or pending_perk_drafts <= 0 or not current_draft_options.has(perk_id):
		return {
			"accepted": false,
			"perk_id": perk_id,
			"stacks": get_perk_stacks(perk_id),
			"biome_id": "",
			"newly_discovered": false,
		}
	active_perks.append(perk_id)
	var stacks: int = get_perk_stacks(perk_id)
	var newly_discovered: bool = false
	if not def.biome_id.is_empty() and not discovered_biomes.has(def.biome_id):
		discovered_biomes.append(def.biome_id)
		newly_discovered = true
	pending_perk_drafts = maxi(0, pending_perk_drafts - 1)
	current_draft_options.clear()
	return {
		"accepted": true,
		"perk_id": perk_id,
		"stacks": stacks,
		"biome_id": def.biome_id,
		"newly_discovered": newly_discovered,
	}


func get_emergency_warp_bonus(base_aether: int) -> int:
	return PerkCatalog.get_emergency_warp_bonus(
		base_aether,
		get_perk_stacks(PerkCatalog.ID_EMERGENCY_WARP_BOOST)
	)


func get_effective_max_shield() -> float:
	var lvl: int = get_upgrade_level(UpgradeCatalog.ID_RIG_SHIELD_MAGNET)
	return 100.0 + float(lvl) * 20.0


func get_effective_magnet_radius() -> float:
	var lvl: int = get_upgrade_level(UpgradeCatalog.ID_RIG_SHIELD_MAGNET)
	return 150.0 + float(lvl) * 28.0


func get_effective_boost_dps_mult() -> float:
	var lvl: int = get_upgrade_level(UpgradeCatalog.ID_RELAY_OVERDRIVE)
	return 1.75 + float(lvl) * 0.20


func get_effective_boost_range_mult() -> float:
	var lvl: int = get_upgrade_level(UpgradeCatalog.ID_RELAY_OVERDRIVE)
	return 1.35 + float(lvl) * 0.08


func get_glow_spread_mult() -> float:
	var lvl: int = get_upgrade_level(UpgradeCatalog.ID_BIO_GLOW_SPREAD)
	return 1.0 + float(lvl) * 0.04


func get_quota_efficiency_mult() -> float:
	var lvl: int = get_upgrade_level(UpgradeCatalog.ID_BIO_QUOTA_EFFICIENCY)
	return 1.0 + float(lvl) * 0.10


func get_starting_aether_bonus() -> int:
	var lvl: int = get_upgrade_level(UpgradeCatalog.ID_LEGACY_STARTING_AETHER)
	return lvl * 8


func get_remaining_quota() -> int:
	return maxi(0, quota_target - quota_paid)


func is_deadline_reached() -> bool:
	return runs_remaining <= 0 and quota_paid < quota_target


func get_effective_strike_cost(base_cost: int = UpgradeCatalog.DEFAULT_STRIKE_COST) -> int:
	var clamped_base: int = maxi(1, base_cost)
	var remaining: int = get_remaining_quota()
	if remaining <= 0:
		return clamped_base
	var max_needed: int = UpgradeCatalog.get_max_raw_spend_for_quota(
		remaining,
		get_quota_efficiency_mult()
	)
	return mini(clamped_base, max_needed)


func project_orbital_strike(
	energy_amount: int = -1,
	base_cost: int = UpgradeCatalog.DEFAULT_STRIKE_COST
) -> Dictionary:
	var desired: int = get_effective_strike_cost(base_cost) if energy_amount < 0 else energy_amount
	var spend_info: Dictionary = UpgradeCatalog.compute_strike_spend_and_credit(
		desired,
		aether_energy,
		get_remaining_quota(),
		get_quota_efficiency_mult()
	)
	if not bool(spend_info["valid"]):
		return {
			"valid": false,
			"spend": 0,
			"credit": 0,
			"target_restoration": planet_restoration,
			"target_depletion": nebula_depletion,
		}
	var credit: int = int(spend_info["credit"])
	var gains: Vector2 = _compute_world_gains_for_credit(credit)
	return {
		"valid": true,
		"spend": int(spend_info["spend"]),
		"credit": credit,
		"target_restoration": clampf(planet_restoration + gains.x, 0.0, 1.0),
		"target_depletion": clampf(nebula_depletion + gains.y, 0.0, 1.0),
	}


func record_peak_restoration() -> void:
	best_restoration_pct = maxf(best_restoration_pct, clampf(planet_restoration, 0.0, 1.0))


func apply_quota_credit(credit: int) -> Array[Dictionary]:
	var completions: Array[Dictionary] = []
	var resonance_lvl: int = get_upgrade_level(UpgradeCatalog.ID_LEGACY_RESONANCE_GAIN)
	for step: Dictionary in _step_quota_credit(credit, quota_index, quota_paid):
		quota_index = int(step["next_index"])
		quota_paid = int(step["next_paid"])
		quota_target = int(step["next_target"])
		if int(step["slice_credit"]) > 0 and bool(step["completed"]):
			var completed_index: int = int(step["quota_index"])
			var legacy_gained: int = UpgradeCatalog.get_legacy_reward(completed_index, resonance_lvl)
			legacy_points += legacy_gained
			runs_remaining = UpgradeCatalog.RUNS_PER_QUOTA
			extra_run_ad_used = false
			completions.append({
				"quota_index": completed_index,
				"legacy_gained": legacy_gained,
			})
	record_peak_restoration()
	return completions


func would_complete_quota(credit: int, target_quota_index: int) -> bool:
	if endless_mode or target_quota_index < 1 or quota_index > target_quota_index:
		return false
	for step: Dictionary in _step_quota_credit(credit, quota_index, quota_paid, target_quota_index):
		if int(step["quota_index"]) == target_quota_index and bool(step["completed"]):
			return true
	return false


func has_seen_narrative(beat_id: String) -> bool:
	return not beat_id.is_empty() and seen_narrative_beats.has(beat_id)


func mark_narrative_seen(beat_id: String) -> bool:
	if not NarrativeCatalog.has_beat(beat_id) or seen_narrative_beats.has(beat_id):
		return false
	seen_narrative_beats.append(beat_id)
	return true


func mark_act1_quota_completed() -> bool:
	if endless_mode:
		return false
	var newly_completed: bool = not act1_completed
	pending_act1_is_repeat = act1_completed
	act1_completed = true
	pending_act1_complete = true
	return newly_completed


func start_endless_mode() -> void:
	endless_mode = true
	pending_act1_complete = false
	pending_act1_is_repeat = false


func start_new_cycle() -> void:
	reset_cycle_for_blackout()


func reset_cycle_for_blackout() -> void:
	record_peak_restoration()
	quota_index = 1
	quota_target = UpgradeCatalog.get_quota_target(1)
	quota_paid = 0
	runs_remaining = UpgradeCatalog.RUNS_PER_QUOTA
	extra_run_ad_used = false
	aether_energy = get_starting_aether_bonus()
	for id: String in UpgradeCatalog.BASE_AETHER_IDS:
		base_upgrade_levels[id] = 0
	active_perks.clear()
	pending_perk_drafts = 0
	current_draft_options.clear()
	strikes_fired_count = 0
	turbo_strike_unlocked = false
	turbo_strike_enabled = false
	planet_restoration = 0.0
	nebula_depletion = 0.0
	endless_mode = false
	pending_act1_complete = false
	pending_act1_is_repeat = false


func has_station_progress() -> bool:
	if (
		aether_energy > 0
		or quota_paid > 0
		or quota_index > 1
		or runs_remaining < UpgradeCatalog.RUNS_PER_QUOTA
		or strikes_fired_count > 0
		or legacy_points > 0
		or not discovered_biomes.is_empty()
		or not active_perks.is_empty()
		or act1_completed
		or endless_mode
		or pending_perk_drafts > 0
		or pending_act1_complete
	):
		return true
	for id: String in UpgradeCatalog.BASE_AETHER_IDS:
		if int(base_upgrade_levels.get(id, 0)) > 0:
			return true
	for id: String in UpgradeCatalog.LEGACY_IDS:
		if int(legacy_upgrade_levels.get(id, 0)) > 0:
			return true
	return false


func to_save_dict() -> Dictionary:
	var base_copy: Dictionary = {}
	for id: String in UpgradeCatalog.BASE_AETHER_IDS:
		base_copy[id] = int(base_upgrade_levels.get(id, 0))
	var legacy_copy: Dictionary = {}
	for id: String in UpgradeCatalog.LEGACY_IDS:
		legacy_copy[id] = int(legacy_upgrade_levels.get(id, 0))
	return {
		"schema_version": SAVE_SCHEMA_VERSION,
		"cycle": {
			"quota_index": quota_index,
			"quota_target": quota_target,
			"quota_paid": quota_paid,
			"runs_remaining": runs_remaining,
			"extra_run_ad_used": extra_run_ad_used,
			"aether_energy": aether_energy,
			"base_upgrade_levels": base_copy,
			"active_perks": active_perks.duplicate(),
			"pending_perk_drafts": pending_perk_drafts,
			"current_draft_options": current_draft_options.duplicate(),
			"perk_rng_state": str(_perk_rng.state),
			"strikes_fired_count": strikes_fired_count,
			"turbo_strike_unlocked": turbo_strike_unlocked,
			"turbo_strike_enabled": turbo_strike_enabled,
			"planet_restoration": planet_restoration,
			"nebula_depletion": nebula_depletion,
			"endless_mode": endless_mode,
			"pending_act1_complete": pending_act1_complete,
			"pending_act1_is_repeat": pending_act1_is_repeat,
		},
		"permanent": {
			"legacy_points": legacy_points,
			"legacy_upgrade_levels": legacy_copy,
			"discovered_biomes": discovered_biomes.duplicate(),
			"best_restoration_pct": best_restoration_pct,
			"act1_completed": act1_completed,
			"seen_narrative_beats": seen_narrative_beats.duplicate(),
			"settings": {
				"shake_scale": clampf(settings_shake_scale, 0.0, 1.0),
				"reduced_flash": settings_reduced_flash,
				"master_volume": clampf(settings_master_volume, 0.0, 1.0),
				"muted": settings_muted,
				"turbo_strike": settings_turbo_strike,
			},
		},
	}


func from_save_dict(data: Dictionary) -> bool:
	var normalized: Dictionary = _normalize_save_schema(data)
	if normalized.is_empty():
		return false
	var raw_cycle: Variant = normalized.get("cycle", null)
	var raw_permanent: Variant = normalized.get("permanent", null)
	if not (raw_cycle is Dictionary) or not (raw_permanent is Dictionary):
		return false

	var cycle: Dictionary = raw_cycle as Dictionary
	var permanent: Dictionary = raw_permanent as Dictionary
	_init_upgrade_maps()

	quota_index = maxi(1, _read_int(cycle, "quota_index", 1))
	quota_target = UpgradeCatalog.get_quota_target(quota_index)
	quota_paid = clampi(_read_int(cycle, "quota_paid", 0), 0, maxi(0, quota_target - 1))
	runs_remaining = clampi(_read_int(cycle, "runs_remaining", UpgradeCatalog.RUNS_PER_QUOTA), 0, UpgradeCatalog.RUNS_PER_QUOTA + 1)
	extra_run_ad_used = _read_bool(cycle, "extra_run_ad_used", false)
	aether_energy = maxi(0, _read_int(cycle, "aether_energy", 0))
	_load_clamped_levels(cycle.get("base_upgrade_levels", {}), UpgradeCatalog.BASE_AETHER_IDS, base_upgrade_levels)

	active_perks = _read_string_array(cycle.get("active_perks", []))
	pending_perk_drafts = clampi(_read_int(cycle, "pending_perk_drafts", 0), 0, MAX_PENDING_PERK_DRAFTS)
	current_draft_options = _read_string_array(cycle.get("current_draft_options", []))
	if pending_perk_drafts == 0 or not _has_valid_draft_options():
		current_draft_options.clear()
	_read_perk_rng_state(cycle)
	_load_settings(permanent, cycle)
	strikes_fired_count = maxi(0, _read_int(cycle, "strikes_fired_count", 0))
	turbo_strike_unlocked = _read_bool(cycle, "turbo_strike_unlocked", strikes_fired_count >= UpgradeCatalog.TURBO_UNLOCK_STRIKE_COUNT)
	var cycle_turbo_default: bool = settings_turbo_strike
	if cycle.has("turbo_strike_enabled"):
		cycle_turbo_default = _read_bool(cycle, "turbo_strike_enabled", settings_turbo_strike)
	turbo_strike_enabled = turbo_strike_unlocked and cycle_turbo_default
	planet_restoration = clampf(_read_float(cycle, "planet_restoration", 0.0), 0.0, 1.0)
	nebula_depletion = clampf(_read_float(cycle, "nebula_depletion", 0.0), 0.0, 1.0)
	endless_mode = _read_bool(cycle, "endless_mode", false)
	pending_act1_complete = _read_bool(cycle, "pending_act1_complete", false)
	pending_act1_is_repeat = _read_bool(cycle, "pending_act1_is_repeat", false)

	legacy_points = maxi(0, _read_int(permanent, "legacy_points", 0))
	_load_clamped_levels(permanent.get("legacy_upgrade_levels", {}), UpgradeCatalog.LEGACY_IDS, legacy_upgrade_levels)

	discovered_biomes = _read_string_array(permanent.get("discovered_biomes", []))
	best_restoration_pct = clampf(_read_float(permanent, "best_restoration_pct", 0.0), 0.0, 1.0)
	record_peak_restoration()
	act1_completed = _read_bool(permanent, "act1_completed", false)
	if endless_mode:
		pending_act1_complete = false
		pending_act1_is_repeat = false
	elif pending_act1_complete:
		act1_completed = true
		endless_mode = false
	else:
		pending_act1_is_repeat = false
	seen_narrative_beats = _read_valid_narrative_beats(permanent.get("seen_narrative_beats", []))
	return true


func _compute_world_gains_for_credit(credit: int) -> Vector2:
	var glow_mult: float = get_glow_spread_mult()
	var rest_gain: float = 0.0
	var depl_gain: float = 0.0
	for step: Dictionary in _step_quota_credit(credit, quota_index, quota_paid):
		var slice_credit: int = int(step["slice_credit"])
		if slice_credit <= 0:
			continue
		var q_fraction: float = float(slice_credit) / float(maxi(1, int(step["quota_target"])))
		rest_gain += q_fraction * UpgradeCatalog.RESTORATION_PER_QUOTA * glow_mult
		depl_gain += q_fraction * UpgradeCatalog.DEPLETION_PER_QUOTA * glow_mult
	return Vector2(rest_gain, depl_gain)


func _step_quota_credit(
	credit: int,
	start_index: int,
	start_paid: int,
	stop_after_index: int = -1
) -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	var remaining_credit: int = maxi(0, credit)
	var sim_index: int = maxi(1, start_index)
	var sim_paid: int = maxi(0, start_paid)
	var sim_target: int = UpgradeCatalog.get_quota_target(sim_index)
	while remaining_credit > 0:
		if stop_after_index > 0 and sim_index > stop_after_index:
			break
		var q_needed: int = maxi(0, sim_target - sim_paid)
		if q_needed <= 0:
			var adv_index: int = sim_index + 1
			var adv_target: int = UpgradeCatalog.get_quota_target(adv_index)
			steps.append({
				"quota_index": sim_index,
				"slice_credit": 0,
				"quota_target": sim_target,
				"completed": true,
				"next_index": adv_index,
				"next_paid": 0,
				"next_target": adv_target,
			})
			sim_index = adv_index
			sim_paid = 0
			sim_target = adv_target
			continue
		var slice_credit: int = mini(remaining_credit, q_needed)
		remaining_credit -= slice_credit
		var new_paid: int = sim_paid + slice_credit
		var completed: bool = new_paid >= sim_target
		var next_index: int = sim_index + 1 if completed else sim_index
		var next_paid: int = 0 if completed else new_paid
		var next_target: int = UpgradeCatalog.get_quota_target(next_index)
		steps.append({
			"quota_index": sim_index,
			"slice_credit": slice_credit,
			"quota_target": sim_target,
			"completed": completed,
			"next_index": next_index,
			"next_paid": next_paid,
			"next_target": next_target,
		})
		sim_index = next_index
		sim_paid = next_paid
		sim_target = next_target
	return steps


func _normalize_save_schema(data: Dictionary) -> Dictionary:
	var raw_version: Variant = data.get("schema_version", SAVE_SCHEMA_VERSION)
	if not _is_number(raw_version):
		return {}
	var ver_f: float = float(raw_version)
	if not is_finite(ver_f) or ver_f != floorf(ver_f):
		return {}
	var schema_ver: int = int(ver_f)
	if schema_ver < 1 or schema_ver > SAVE_SCHEMA_VERSION:
		return {}
	return data


func _load_settings(permanent: Dictionary, cycle: Dictionary) -> void:
	var fallback_turbo: bool = _read_bool(cycle, "turbo_strike_enabled", DEFAULT_TURBO_STRIKE)
	var raw_settings: Variant = permanent.get("settings", null)
	if not (raw_settings is Dictionary):
		settings_shake_scale = DEFAULT_SHAKE_SCALE
		settings_reduced_flash = DEFAULT_REDUCED_FLASH
		settings_master_volume = DEFAULT_MASTER_VOLUME
		settings_muted = DEFAULT_MUTED
		settings_turbo_strike = fallback_turbo
		return
	var settings: Dictionary = raw_settings as Dictionary
	settings_shake_scale = clampf(_read_float(settings, "shake_scale", DEFAULT_SHAKE_SCALE), 0.0, 1.0)
	settings_reduced_flash = _read_bool(settings, "reduced_flash", DEFAULT_REDUCED_FLASH)
	settings_master_volume = clampf(_read_float(settings, "master_volume", DEFAULT_MASTER_VOLUME), 0.0, 1.0)
	settings_muted = _read_bool(settings, "muted", DEFAULT_MUTED)
	if settings.has("turbo_strike"):
		settings_turbo_strike = _read_bool(settings, "turbo_strike", DEFAULT_TURBO_STRIKE)
	else:
		settings_turbo_strike = fallback_turbo


func _load_clamped_levels(raw: Variant, ids: Array[String], target: Dictionary[String, int]) -> void:
	if not (raw is Dictionary):
		return
	var source: Dictionary = raw as Dictionary
	for id: String in ids:
		var def: UpgradeCatalog.UpgradeDef = UpgradeCatalog.get_upgrade_def(id)
		var max_lvl: int = def.max_level if def != null else 0
		target[id] = clampi(_read_int(source, id, 0), 0, max_lvl)


func _is_number(value: Variant) -> bool:
	var t: int = typeof(value)
	return t == TYPE_INT or t == TYPE_FLOAT


func _read_int(dict: Dictionary, key: String, fallback: int) -> int:
	var v: Variant = dict.get(key, fallback)
	if _is_number(v) and is_finite(float(v)):
		return int(v)
	return fallback


func _read_float(dict: Dictionary, key: String, fallback: float) -> float:
	var v: Variant = dict.get(key, fallback)
	if _is_number(v) and is_finite(float(v)):
		return float(v)
	return fallback


func _read_bool(dict: Dictionary, key: String, fallback: bool) -> bool:
	var v: Variant = dict.get(key, fallback)
	if typeof(v) == TYPE_BOOL:
		return bool(v)
	return fallback


func _init_upgrade_maps() -> void:
	base_upgrade_levels.clear()
	for id: String in UpgradeCatalog.BASE_AETHER_IDS:
		base_upgrade_levels[id] = 0
	legacy_upgrade_levels.clear()
	for id: String in UpgradeCatalog.LEGACY_IDS:
		legacy_upgrade_levels[id] = 0


func _has_valid_draft_options() -> bool:
	if current_draft_options.size() != PerkCatalog.DEFAULT_DRAFT_COUNT:
		return false
	var seen: Dictionary[String, bool] = {}
	for perk_id: String in current_draft_options:
		if PerkCatalog.get_perk_def(perk_id) == null or seen.has(perk_id):
			return false
		seen[perk_id] = true
	return true


func _read_perk_rng_state(cycle: Dictionary) -> void:
	if not cycle.has("perk_rng_state"):
		_perk_rng.seed = PerkCatalog.DEFAULT_PERK_RNG_SEED
		return
	var raw_state: Variant = cycle.get("perk_rng_state", null)
	if typeof(raw_state) == TYPE_STRING:
		var text: String = raw_state as String
		if text.is_valid_int():
			_perk_rng.state = text.to_int()
			return
	elif typeof(raw_state) == TYPE_INT:
		_perk_rng.state = int(raw_state)
		return
	_perk_rng.seed = PerkCatalog.DEFAULT_PERK_RNG_SEED


func _read_valid_narrative_beats(raw: Variant) -> Array[String]:
	var result: Array[String] = []
	for beat_id: String in _read_string_array(raw):
		if NarrativeCatalog.has_beat(beat_id) and not result.has(beat_id):
			result.append(beat_id)
	return result


func _read_string_array(raw: Variant) -> Array[String]:
	var result: Array[String] = []
	if raw is Array:
		for item: Variant in raw as Array:
			if typeof(item) == TYPE_STRING:
				result.append(item as String)
	return result
