class_name UpgradeCatalog
extends RefCounted
## Single data-driven catalog for Earth Quota targets, pacing constants,
## and the 8 cycle + 3 permanent upgrades.

const QUOTA_TARGETS: Array[int] = [45, 90, 150, 225, 320]
const ACT1_QUOTA_COUNT: int = 5
const LEGACY_BASE_REWARDS: Array[int] = [1, 2, 2, 3, 4]
const RUNS_PER_QUOTA: int = 3
const BASE_RUN_DURATION: float = 35.0
const DEFAULT_STRIKE_COST: int = 15
const RESTORATION_PER_QUOTA: float = 0.075
const DEPLETION_PER_QUOTA: float = 0.090
const TURBO_UNLOCK_STRIKE_COUNT: int = 3

const TAB_RIG: String = "RIG"
const TAB_RELAY: String = "RELAY"
const TAB_BIO: String = "BIO"
const TAB_LEGACY: String = "LEGACY"
const TABS: Array[String] = [TAB_RIG, TAB_RELAY, TAB_BIO, TAB_LEGACY]

const CURRENCY_AETHER: String = "aether"
const CURRENCY_LEGACY: String = "legacy"

const ID_RIG_LASER_POWER: String = "rig_laser_power"
const ID_RIG_HEAT_CONTROL: String = "rig_heat_control"
const ID_RIG_SHIELD_MAGNET: String = "rig_shield_magnet"
const ID_RELAY_AETHER_RATIO: String = "relay_aether_ratio"
const ID_RELAY_OVERDRIVE: String = "relay_overdrive"
const ID_RELAY_RUN_DURATION: String = "relay_run_duration"
const ID_BIO_GLOW_SPREAD: String = "bio_glow_spread"
const ID_BIO_QUOTA_EFFICIENCY: String = "bio_quota_efficiency"
const ID_LEGACY_RESONANCE_GAIN: String = "legacy_resonance_gain"
const ID_LEGACY_STARTING_AETHER: String = "legacy_starting_aether"
const ID_LEGACY_SHARD_YIELD: String = "legacy_shard_yield"

const BASE_AETHER_IDS: Array[String] = [
	ID_RIG_LASER_POWER,
	ID_RIG_HEAT_CONTROL,
	ID_RIG_SHIELD_MAGNET,
	ID_RELAY_AETHER_RATIO,
	ID_RELAY_OVERDRIVE,
	ID_RELAY_RUN_DURATION,
	ID_BIO_GLOW_SPREAD,
	ID_BIO_QUOTA_EFFICIENCY,
]

const LEGACY_IDS: Array[String] = [
	ID_LEGACY_RESONANCE_GAIN,
	ID_LEGACY_STARTING_AETHER,
	ID_LEGACY_SHARD_YIELD,
]


class UpgradeDef:
	var id: String
	var display_name: String
	var short_stat: String
	var currency: String
	var is_permanent: bool
	var max_level: int
	var costs: Array[int]
	var tabs: Array[String]

	func _init(
		p_id: String,
		p_display_name: String,
		p_short_stat: String,
		p_currency: String,
		p_is_permanent: bool,
		p_costs: Array[int],
		p_tabs: Array[String]
	) -> void:
		id = p_id
		display_name = p_display_name
		short_stat = p_short_stat
		currency = p_currency
		is_permanent = p_is_permanent
		costs = p_costs.duplicate()
		max_level = costs.size()
		tabs = p_tabs.duplicate()


static var _cached_defs: Array[UpgradeDef] = []
static var _cached_by_id: Dictionary[String, UpgradeDef] = {}


static func _ensure_initialized() -> void:
	if not _cached_defs.is_empty():
		return
	var defs: Array[UpgradeDef] = [
		UpgradeDef.new(
			ID_RIG_LASER_POWER,
			"Laser Power",
			"+14 DPS / +1.2px beam",
			CURRENCY_AETHER,
			false,
			[12, 22, 36, 54, 78] as Array[int],
			[TAB_RIG] as Array[String]
		),
		UpgradeDef.new(
			ID_RIG_HEAT_CONTROL,
			"Heat Control",
			"+15 Heat / +5/s cool",
			CURRENCY_AETHER,
			false,
			[10, 20, 32, 48, 70] as Array[int],
			[TAB_RIG] as Array[String]
		),
		UpgradeDef.new(
			ID_RIG_SHIELD_MAGNET,
			"Shield & Magnet",
			"+20 Shield / +28px mag",
			CURRENCY_AETHER,
			false,
			[12, 24, 38, 56, 80] as Array[int],
			[TAB_RIG] as Array[String]
		),
		UpgradeDef.new(
			ID_RELAY_AETHER_RATIO,
			"Aether Ratio",
			"+0.15x Aether ratio",
			CURRENCY_AETHER,
			false,
			[15, 28, 44, 65, 92] as Array[int],
			[TAB_RELAY] as Array[String]
		),
		UpgradeDef.new(
			ID_RELAY_OVERDRIVE,
			"Overdrive Output",
			"+0.20x DPS / +0.08x range",
			CURRENCY_AETHER,
			false,
			[14, 26, 42, 62, 88] as Array[int],
			[TAB_RELAY] as Array[String]
		),
		UpgradeDef.new(
			ID_RELAY_RUN_DURATION,
			"Run Duration",
			"+2.0s run time",
			CURRENCY_AETHER,
			false,
			[16, 30, 48, 70, 98] as Array[int],
			[TAB_RELAY] as Array[String]
		),
		UpgradeDef.new(
			ID_BIO_GLOW_SPREAD,
			"Mutation Glow",
			"+4% world spread",
			CURRENCY_AETHER,
			false,
			[15, 28, 45, 68, 96] as Array[int],
			[TAB_BIO] as Array[String]
		),
		UpgradeDef.new(
			ID_BIO_QUOTA_EFFICIENCY,
			"Quota Efficiency",
			"+10% quota eff.",
			CURRENCY_AETHER,
			false,
			[18, 32, 50, 74, 104] as Array[int],
			[TAB_BIO] as Array[String]
		),
		UpgradeDef.new(
			ID_LEGACY_RESONANCE_GAIN,
			"Legacy Resonance",
			"+1 Legacy / quota",
			CURRENCY_LEGACY,
			true,
			[1, 2, 3, 5, 7] as Array[int],
			[TAB_BIO, TAB_LEGACY] as Array[String]
		),
		UpgradeDef.new(
			ID_LEGACY_STARTING_AETHER,
			"Relay Reserve",
			"+8 Aether on reset",
			CURRENCY_LEGACY,
			true,
			[1, 2, 3, 4, 6] as Array[int],
			[TAB_LEGACY] as Array[String]
		),
		UpgradeDef.new(
			ID_LEGACY_SHARD_YIELD,
			"Core Calibration",
			"+0.12x Aether yield",
			CURRENCY_LEGACY,
			true,
			[1, 2, 4, 6, 8] as Array[int],
			[TAB_LEGACY] as Array[String]
		),
	]
	_cached_defs = defs
	_cached_by_id.clear()
	for def: UpgradeDef in _cached_defs:
		_cached_by_id[def.id] = def


static func get_quota_target(quota_index: int) -> int:
	var q: int = maxi(1, quota_index)
	if q <= QUOTA_TARGETS.size():
		return QUOTA_TARGETS[q - 1]
	var extra: int = q - QUOTA_TARGETS.size()
	return QUOTA_TARGETS[-1] + extra * 95 + extra * extra * 18


static func get_legacy_reward(quota_index: int, resonance_level: int) -> int:
	var q: int = maxi(1, quota_index)
	var base_reward: int = LEGACY_BASE_REWARDS[q - 1] if q <= LEGACY_BASE_REWARDS.size() else LEGACY_BASE_REWARDS[-1] + (q - LEGACY_BASE_REWARDS.size())
	return base_reward + maxi(0, resonance_level)


static func get_all_defs() -> Array[UpgradeDef]:
	_ensure_initialized()
	return _cached_defs.duplicate()


static func get_upgrade_def(upgrade_id: String) -> UpgradeDef:
	_ensure_initialized()
	return _cached_by_id.get(upgrade_id, null) as UpgradeDef


static func get_upgrades_for_tab(tab_id: String) -> Array[UpgradeDef]:
	_ensure_initialized()
	var results: Array[UpgradeDef] = []
	for def: UpgradeDef in _cached_defs:
		if def.tabs.has(tab_id):
			results.append(def)
	return results


static func get_cost_for_next_level(upgrade_id: String, current_level: int) -> int:
	var def: UpgradeDef = get_upgrade_def(upgrade_id)
	if def == null:
		return -1
	var lvl: int = maxi(0, current_level)
	if lvl >= def.max_level:
		return -1
	return def.costs[lvl]


static func get_max_raw_spend_for_quota(remaining_quota: int, efficiency_mult: float) -> int:
	if remaining_quota <= 0:
		return 0
	var safe_eff: float = maxf(1.0, efficiency_mult)
	return maxi(1, int(ceil(float(remaining_quota) / safe_eff)))


static func compute_strike_spend_and_credit(
	raw_desired: int,
	aether_available: int,
	remaining_quota: int,
	efficiency_mult: float
) -> Dictionary:
	if raw_desired <= 0 or aether_available <= 0 or raw_desired > aether_available:
		return {
			"valid": false,
			"spend": 0,
			"credit": 0,
		}
	var safe_eff: float = maxf(1.0, efficiency_mult)
	var spend: int = raw_desired
	if remaining_quota > 0:
		spend = mini(raw_desired, get_max_raw_spend_for_quota(remaining_quota, safe_eff))
	if spend <= 0 or spend > aether_available:
		return {
			"valid": false,
			"spend": 0,
			"credit": 0,
		}
	var credit: int = maxi(spend, roundi(float(spend) * safe_eff))
	return {
		"valid": true,
		"spend": spend,
		"credit": credit,
	}
