class_name EconomyState
extends RefCounted
## Pure deterministic economy state separated strictly into Cycle State (reset
## on Blackout) and Permanent State (retained 100% across Blackouts).
## Ready for save/load persistence without Node or SceneTree dependencies.

const SAVE_SCHEMA_VERSION: int = 1

# --- Cycle State (reset on Blackout) ---
var quota_index: int = 1
var quota_target: int = 45
var quota_paid: int = 0
var runs_remaining: int = UpgradeCatalog.RUNS_PER_QUOTA
var extra_run_ad_used: bool = false
var aether_energy: int = 0
var base_upgrade_levels: Dictionary[String, int] = {}
var active_perks: Array[String] = []
var strikes_fired_count: int = 0
var turbo_strike_unlocked: bool = false
var turbo_strike_enabled: bool = false
var planet_restoration: float = 0.0
var nebula_depletion: float = 0.0
var endless_mode: bool = false

# --- Permanent State (retained 100% across Blackouts) ---
var legacy_points: int = 0
var legacy_upgrade_levels: Dictionary[String, int] = {}
var discovered_biomes: Array[String] = []
var best_restoration_pct: float = 0.0
var act1_completed: bool = false
var seen_narrative_beats: Array[String] = []


func _init() -> void:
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
	return 24.0 + float(lvl) * 5.0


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


func apply_quota_credit(credit: int) -> Array[Dictionary]:
	var completions: Array[Dictionary] = []
	var remaining_credit: int = maxi(0, credit)
	var resonance_lvl: int = get_upgrade_level(UpgradeCatalog.ID_LEGACY_RESONANCE_GAIN)
	while remaining_credit > 0:
		var q_needed: int = maxi(0, quota_target - quota_paid)
		if q_needed <= 0:
			quota_index += 1
			quota_paid = 0
			quota_target = UpgradeCatalog.get_quota_target(quota_index)
			continue
		if remaining_credit < q_needed:
			quota_paid += remaining_credit
			remaining_credit = 0
			break
		remaining_credit -= q_needed
		var completed_index: int = quota_index
		var legacy_gained: int = UpgradeCatalog.get_legacy_reward(completed_index, resonance_lvl)
		legacy_points += legacy_gained
		quota_index += 1
		quota_paid = 0
		quota_target = UpgradeCatalog.get_quota_target(quota_index)
		runs_remaining = UpgradeCatalog.RUNS_PER_QUOTA
		completions.append({
			"quota_index": completed_index,
			"legacy_gained": legacy_gained,
		})
	return completions


func reset_cycle_for_blackout() -> void:
	best_restoration_pct = maxf(best_restoration_pct, clampf(planet_restoration, 0.0, 1.0))
	quota_index = 1
	quota_target = UpgradeCatalog.get_quota_target(1)
	quota_paid = 0
	runs_remaining = UpgradeCatalog.RUNS_PER_QUOTA
	extra_run_ad_used = false
	aether_energy = get_starting_aether_bonus()
	for id: String in UpgradeCatalog.BASE_AETHER_IDS:
		base_upgrade_levels[id] = 0
	active_perks.clear()
	strikes_fired_count = 0
	turbo_strike_unlocked = false
	turbo_strike_enabled = false
	planet_restoration = 0.0
	nebula_depletion = 0.0
	endless_mode = false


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
			"strikes_fired_count": strikes_fired_count,
			"turbo_strike_unlocked": turbo_strike_unlocked,
			"turbo_strike_enabled": turbo_strike_enabled,
			"planet_restoration": planet_restoration,
			"nebula_depletion": nebula_depletion,
			"endless_mode": endless_mode,
		},
		"permanent": {
			"legacy_points": legacy_points,
			"legacy_upgrade_levels": legacy_copy,
			"discovered_biomes": discovered_biomes.duplicate(),
			"best_restoration_pct": best_restoration_pct,
			"act1_completed": act1_completed,
			"seen_narrative_beats": seen_narrative_beats.duplicate(),
		},
	}


func from_save_dict(data: Dictionary) -> void:
	_init_upgrade_maps()
	var cycle: Dictionary = data.get("cycle", {}) as Dictionary
	var permanent: Dictionary = data.get("permanent", {}) as Dictionary

	quota_index = maxi(1, int(cycle.get("quota_index", 1)))
	quota_target = UpgradeCatalog.get_quota_target(quota_index)
	quota_paid = clampi(int(cycle.get("quota_paid", 0)), 0, maxi(0, quota_target - 1))
	runs_remaining = clampi(int(cycle.get("runs_remaining", UpgradeCatalog.RUNS_PER_QUOTA)), 0, UpgradeCatalog.RUNS_PER_QUOTA + 1)
	extra_run_ad_used = bool(cycle.get("extra_run_ad_used", false))
	aether_energy = maxi(0, int(cycle.get("aether_energy", 0)))

	var raw_base: Variant = cycle.get("base_upgrade_levels", {})
	if raw_base is Dictionary:
		var base_dict: Dictionary = raw_base as Dictionary
		for id: String in UpgradeCatalog.BASE_AETHER_IDS:
			var def: UpgradeCatalog.UpgradeDef = UpgradeCatalog.get_upgrade_def(id)
			var max_lvl: int = def.max_level if def != null else 0
			base_upgrade_levels[id] = clampi(int(base_dict.get(id, 0)), 0, max_lvl)

	active_perks = _read_string_array(cycle.get("active_perks", []))
	strikes_fired_count = maxi(0, int(cycle.get("strikes_fired_count", 0)))
	turbo_strike_unlocked = bool(cycle.get("turbo_strike_unlocked", strikes_fired_count >= UpgradeCatalog.TURBO_UNLOCK_STRIKE_COUNT))
	turbo_strike_enabled = turbo_strike_unlocked and bool(cycle.get("turbo_strike_enabled", false))
	planet_restoration = clampf(float(cycle.get("planet_restoration", 0.0)), 0.0, 1.0)
	nebula_depletion = clampf(float(cycle.get("nebula_depletion", 0.0)), 0.0, 1.0)
	endless_mode = bool(cycle.get("endless_mode", false))

	legacy_points = maxi(0, int(permanent.get("legacy_points", 0)))
	var raw_legacy: Variant = permanent.get("legacy_upgrade_levels", {})
	if raw_legacy is Dictionary:
		var legacy_dict: Dictionary = raw_legacy as Dictionary
		for id: String in UpgradeCatalog.LEGACY_IDS:
			var def: UpgradeCatalog.UpgradeDef = UpgradeCatalog.get_upgrade_def(id)
			var max_lvl: int = def.max_level if def != null else 0
			legacy_upgrade_levels[id] = clampi(int(legacy_dict.get(id, 0)), 0, max_lvl)

	discovered_biomes = _read_string_array(permanent.get("discovered_biomes", []))
	best_restoration_pct = clampf(float(permanent.get("best_restoration_pct", 0.0)), 0.0, 1.0)
	act1_completed = bool(permanent.get("act1_completed", false))
	seen_narrative_beats = _read_string_array(permanent.get("seen_narrative_beats", []))


func _compute_world_gains_for_credit(credit: int) -> Vector2:
	var glow_mult: float = get_glow_spread_mult()
	var remaining_credit: int = maxi(0, credit)
	var sim_index: int = quota_index
	var sim_paid: int = quota_paid
	var sim_target: int = quota_target
	var rest_gain: float = 0.0
	var depl_gain: float = 0.0
	while remaining_credit > 0:
		var q_needed: int = maxi(0, sim_target - sim_paid)
		if q_needed <= 0:
			sim_index += 1
			sim_paid = 0
			sim_target = UpgradeCatalog.get_quota_target(sim_index)
			continue
		var slice_credit: int = mini(remaining_credit, q_needed)
		var q_fraction: float = float(slice_credit) / float(maxi(1, sim_target))
		rest_gain += q_fraction * UpgradeCatalog.RESTORATION_PER_QUOTA * glow_mult
		depl_gain += q_fraction * UpgradeCatalog.DEPLETION_PER_QUOTA * glow_mult
		remaining_credit -= slice_credit
		sim_paid += slice_credit
		if sim_paid >= sim_target:
			sim_index += 1
			sim_paid = 0
			sim_target = UpgradeCatalog.get_quota_target(sim_index)
	return Vector2(rest_gain, depl_gain)


func _init_upgrade_maps() -> void:
	base_upgrade_levels.clear()
	for id: String in UpgradeCatalog.BASE_AETHER_IDS:
		base_upgrade_levels[id] = 0
	legacy_upgrade_levels.clear()
	for id: String in UpgradeCatalog.LEGACY_IDS:
		legacy_upgrade_levels[id] = 0


func _read_string_array(raw: Variant) -> Array[String]:
	var result: Array[String] = []
	if raw is Array:
		for item: Variant in raw as Array:
			result.append(str(item))
	return result
