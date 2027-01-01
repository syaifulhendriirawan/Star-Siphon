class_name SiphonRunArena
extends Node2D
## Playable nebula arena for a single 30-45s Siphon Run.
## Owns the deterministic StarCrystal field, MiningRig auto-fire laser targeting,
## StarShard magnet collection, and run timer.

signal time_remaining_changed(remaining: float, total: float)
signal star_shards_changed(total: int)
signal siphon_heat_changed(
	current: float,
	max_heat: float,
	is_overheated: bool,
	overheat_remaining: float,
	can_vent: bool
)
signal shield_changed(current: float, max_shield: float)
signal run_finished(result: SiphonRunResult)

const STAR_CRYSTAL_SCENE: PackedScene = preload("res://scenes/arena/star_crystal.tscn")
const STAR_SHARD_PICKUP_SCENE: PackedScene = preload("res://scenes/arena/star_shard_pickup.tscn")
const PULSAR_WAVE_SCENE: PackedScene = preload("res://scenes/arena/pulsar_wave.tscn")

@export var run_duration: float = 35.0
@export var arena_bounds: Rect2 = Rect2(-460.0, -210.0, 920.0, 470.0)
@export var spawn_seed: int = 4207
@export var initial_crystal_count: int = 10
@export var min_crystal_count: int = 6
@export var max_crystal_count: int = 12
@export var crystal_respawn_interval: float = 1.6
@export var pulsar_first_delay: float = 6.5
@export var pulsar_wave_interval: float = 7.5

@onready var _backdrop: NebulaBackdrop = $NebulaBackdrop
@onready var _bounds_outline: Line2D = $BoundsOutline
@onready var _crystals_layer: Node2D = $CrystalsLayer
@onready var _shards_layer: Node2D = $ShardsLayer
@onready var _hazards_layer: Node2D = $HazardsLayer
@onready var _effects_layer: Node2D = $EffectsLayer
@onready var _mining_rig: MiningRig = $MiningRig
@onready var _camera: ArenaCamera = $ArenaCamera

var _rng := RandomNumberGenerator.new()
var _is_running: bool = false
var _is_paused: bool = false
var _active_duration: float = 35.0
var _time_remaining: float = 35.0
var _star_shards: int = 0
var _crystals_shattered: int = 0
var _respawn_timer: float = 0.0
var _pulsar_spawn_timer: float = 6.5
var _auto_pulsar_enabled: bool = true
var _nebula_depletion: float = 0.0
var _shake_scale: float = 1.0
var _reduced_flash: bool = false
var crystal_forest_stacks: int = 0
var ion_aurora_stacks: int = 0
var overcharge_chain_stacks: int = 0
var magnetic_surge_stacks: int = 0
var _combo_count: int = 0
var _combo_timer: float = 0.0
var _chain_depth: int = 0


func _ready() -> void:
	if _backdrop != null:
		_backdrop.build(spawn_seed)
		_backdrop.set_depletion(_nebula_depletion)
	_update_bounds_outline()
	if _mining_rig != null:
		_mining_rig.configure_bounds(arena_bounds)
		if not _mining_rig.heat_changed.is_connected(_on_rig_heat_changed):
			_mining_rig.heat_changed.connect(_on_rig_heat_changed)
		if not _mining_rig.heat_vented.is_connected(_on_rig_heat_vented):
			_mining_rig.heat_vented.connect(_on_rig_heat_vented)
		if not _mining_rig.shield_changed.is_connected(_on_rig_shield_changed):
			_mining_rig.shield_changed.connect(_on_rig_shield_changed)
		if not _mining_rig.shield_damaged.is_connected(_on_rig_shield_damaged):
			_mining_rig.shield_damaged.connect(_on_rig_shield_damaged)
		if not _mining_rig.shield_depleted.is_connected(_on_rig_shield_depleted):
			_mining_rig.shield_depleted.connect(_on_rig_shield_depleted)


func _physics_process(delta: float) -> void:
	if not _is_running or _is_paused:
		return

	_update_parallax()
	_step_combo_timer(delta)
	_step_auto_fire_laser(delta)
	_step_star_shards(delta)
	_step_crystal_respawn(delta)
	_step_pulsar_waves(delta)
	if not _is_running:
		return

	_time_remaining = maxf(0.0, _time_remaining - delta)
	time_remaining_changed.emit(_time_remaining, _active_duration)
	if _time_remaining <= 0.0:
		_finish_run(SiphonRunResult.EndReason.TIMER_EXPIRED)


func start_run(duration_override: float = -1.0) -> void:
	_active_duration = duration_override if duration_override > 0.0 else run_duration
	_time_remaining = _active_duration
	_star_shards = 0
	_crystals_shattered = 0
	_combo_count = 0
	_combo_timer = 0.0
	_chain_depth = 0
	_respawn_timer = 0.0
	_pulsar_spawn_timer = pulsar_first_delay
	_is_running = true
	_is_paused = false
	_rng.seed = spawn_seed

	_clear_run_entities()
	if _camera != null:
		_camera.reset_shake()
		_camera.set_paused(false)

	if _mining_rig != null:
		_mining_rig.configure_bounds(arena_bounds)
		_mining_rig.reset_for_run(arena_bounds.get_center())
		_mining_rig.set_active(true)
		_mining_rig.set_paused(false)

	_spawn_initial_crystals()

	star_shards_changed.emit(_star_shards)
	time_remaining_changed.emit(_time_remaining, _active_duration)


func warp_out(reason: SiphonRunResult.EndReason = SiphonRunResult.EndReason.MANUAL_WARP) -> void:
	if not _is_running:
		return
	_finish_run(reason)


func set_paused(paused: bool) -> void:
	_is_paused = paused
	if _mining_rig != null:
		_mining_rig.set_paused(paused)
	if _crystals_layer != null:
		for child: Node in _crystals_layer.get_children():
			if child is StarCrystal:
				(child as StarCrystal).set_paused(paused)
	if _hazards_layer != null:
		for child: Node in _hazards_layer.get_children():
			if child is PulsarWave:
				(child as PulsarWave).set_paused(paused or not _is_running)
	_set_effects_paused(paused)
	if _camera != null:
		_camera.set_paused(paused)


func set_device_type(device_type: String) -> void:
	if _mining_rig != null:
		_mining_rig.set_device_type(device_type)


func set_mobile_boost_held(held: bool) -> void:
	if _mining_rig == null:
		return
	if not _is_running or _is_paused:
		_mining_rig.set_mobile_boost_held(false)
		return
	_mining_rig.set_mobile_boost_held(held)


func request_heat_vent() -> bool:
	if not _is_running or _is_paused or _mining_rig == null:
		return false
	return _mining_rig.try_heat_vent()


func set_auto_pulsar_enabled(enabled: bool) -> void:
	_auto_pulsar_enabled = enabled
	if _auto_pulsar_enabled:
		_pulsar_spawn_timer = pulsar_first_delay


func set_nebula_depletion(ratio: float) -> void:
	_nebula_depletion = clampf(ratio, 0.0, 1.0)
	if _backdrop != null:
		_backdrop.set_depletion(_nebula_depletion)


func set_shake_scale(scale_value: float) -> void:
	_shake_scale = clampf(scale_value, 0.0, 1.0)
	if _camera != null:
		_camera.set_shake_scale(_shake_scale)


func get_shake_scale() -> float:
	return _shake_scale


func set_reduced_flash(enabled: bool) -> void:
	_reduced_flash = enabled
	if _mining_rig != null:
		_mining_rig.reduced_flash = _reduced_flash
	if _crystals_layer != null:
		for child: Node in _crystals_layer.get_children():
			if child is StarCrystal:
				(child as StarCrystal).reduced_flash = _reduced_flash


func is_reduced_flash() -> bool:
	return _reduced_flash


func get_nebula_depletion() -> float:
	return _nebula_depletion


func spawn_pulsar_wave(
	direction: PulsarWave.Direction,
	lane_center: float,
	telegraph_override: float = -1.0,
	speed_override: float = -1.0,
	damage_override: float = -1.0
) -> PulsarWave:
	if _hazards_layer == null:
		return null
	var wave := PULSAR_WAVE_SCENE.instantiate() as PulsarWave
	wave.configure(arena_bounds, direction, lane_center, telegraph_override, speed_override, damage_override)
	wave.set_paused(_is_paused or not _is_running)
	_hazards_layer.add_child(wave)
	return wave


func get_active_pulsar_waves() -> Array[PulsarWave]:
	var waves: Array[PulsarWave] = []
	if _hazards_layer == null:
		return waves
	for child: Node in _hazards_layer.get_children():
		if child is PulsarWave:
			var wave := child as PulsarWave
			if wave.get_phase() != PulsarWave.Phase.FINISHED and not wave.is_queued_for_deletion():
				waves.append(wave)
	return waves


func is_running() -> bool:
	return _is_running


func is_paused() -> bool:
	return _is_paused


func get_time_remaining() -> float:
	return _time_remaining


func get_star_shards() -> int:
	return _star_shards


func get_crystals_shattered() -> int:
	return _crystals_shattered


func get_arena_bounds() -> Rect2:
	return arena_bounds


func get_mining_rig() -> MiningRig:
	return _mining_rig


func get_camera_trauma() -> float:
	return _camera.get_trauma() if _camera != null else 0.0


func get_camera_offset() -> Vector2:
	return _camera.offset if _camera != null else Vector2.ZERO


func get_camera_rotation() -> float:
	return _camera.rotation if _camera != null else 0.0


func _count_active_effects(effect_type: Variant) -> int:
	var count: int = 0
	if _effects_layer == null:
		return count
	for child: Node in _effects_layer.get_children():
		if is_instance_of(child, effect_type) and not child.is_queued_for_deletion():
			count += 1
	return count


func _set_effects_paused(paused: bool) -> void:
	if _effects_layer == null:
		return
	for child: Node in _effects_layer.get_children():
		if child is TimedArenaEffect:
			(child as TimedArenaEffect).set_paused(paused)


func get_active_vent_effect_count() -> int:
	return _count_active_effects(HeatVentRing)


func get_combo_count() -> int:
	return _combo_count


func get_active_combo_effect_count() -> int:
	return _count_active_effects(ComboPopEffect)


func get_active_chain_effect_count() -> int:
	return _count_active_effects(OverchargeChainEffect)


func get_live_crystals() -> Array[StarCrystal]:
	var crystals: Array[StarCrystal] = []
	if _crystals_layer == null:
		return crystals
	for child: Node in _crystals_layer.get_children():
		if child is StarCrystal and (child as StarCrystal).is_alive():
			crystals.append(child as StarCrystal)
	return crystals


func clear_harvestables() -> void:
	if _crystals_layer != null:
		for child: Node in _crystals_layer.get_children():
			child.queue_free()
	if _shards_layer != null:
		for child: Node in _shards_layer.get_children():
			child.queue_free()


func spawn_crystal_at(
	world_pos: Vector2,
	hp: float = 42.0,
	reward: int = 3,
	is_large: bool = false
) -> StarCrystal:
	var crystal := STAR_CRYSTAL_SCENE.instantiate() as StarCrystal
	crystal.max_hp = hp
	crystal.shard_reward = reward
	crystal.is_large = is_large
	crystal.reduced_flash = _reduced_flash
	crystal.position = _crystals_layer.to_local(world_pos)
	crystal.set_paused(_is_paused)
	crystal.shattered.connect(_on_crystal_shattered.bind(crystal))
	_crystals_layer.add_child(crystal)
	return crystal


func spawn_shard_at(world_pos: Vector2) -> StarShardPickup:
	var shard := STAR_SHARD_PICKUP_SCENE.instantiate() as StarShardPickup
	shard.position = _shards_layer.to_local(world_pos)
	shard.collected.connect(_on_shard_collected)
	_shards_layer.add_child(shard)
	return shard


func get_crystal_count() -> int:
	var count: int = 0
	for child: Node in _crystals_layer.get_children():
		if child is StarCrystal and (child as StarCrystal).is_alive():
			count += 1
	return count


func get_first_crystal() -> StarCrystal:
	for child: Node in _crystals_layer.get_children():
		if child is StarCrystal and (child as StarCrystal).is_alive():
			return child as StarCrystal
	return null


func add_star_shards(amount: int) -> void:
	if amount <= 0:
		return
	_star_shards += amount
	star_shards_changed.emit(_star_shards)


func _finish_run(reason: SiphonRunResult.EndReason) -> void:
	_is_running = false
	if _mining_rig != null:
		_mining_rig.set_active(false)
	if _hazards_layer != null:
		for child: Node in _hazards_layer.get_children():
			if child is PulsarWave:
				(child as PulsarWave).set_paused(true)
	_set_effects_paused(true)
	var elapsed: float = maxf(0.0, _active_duration - _time_remaining)
	var result := SiphonRunResult.new(
		_star_shards,
		_active_duration,
		elapsed,
		_time_remaining,
		reason,
		_crystals_shattered
	)
	run_finished.emit(result)


func _clear_run_entities() -> void:
	for child: Node in _crystals_layer.get_children():
		child.queue_free()
	for child: Node in _shards_layer.get_children():
		child.queue_free()
	if _hazards_layer != null:
		for child: Node in _hazards_layer.get_children():
			child.queue_free()
	if _effects_layer != null:
		for child: Node in _effects_layer.get_children():
			child.queue_free()


func _spawn_initial_crystals() -> void:
	var rig_center: Vector2 = arena_bounds.get_center()
	# Guarantee one welcoming crystal near the rig so action begins within the first second.
	spawn_crystal_at(rig_center + Vector2(145.0, -35.0), 36.0, 3)
	for _i: int in range(maxi(0, initial_crystal_count - 1)):
		_spawn_random_crystal(rig_center, 115.0)


func _step_crystal_respawn(delta: float) -> void:
	var live_count: int = get_crystal_count()
	if live_count >= max_crystal_count:
		_respawn_timer = 0.0
		return
	_respawn_timer += delta
	var should_spawn: bool = live_count < min_crystal_count or _respawn_timer >= crystal_respawn_interval
	if should_spawn:
		_respawn_timer = 0.0
		var rig_pos: Vector2 = _mining_rig.global_position if _mining_rig != null else arena_bounds.get_center()
		_spawn_random_crystal(rig_pos, 140.0)


func _spawn_random_crystal(avoid_pos: Vector2, min_avoid_dist: float) -> void:
	var inset_bounds: Rect2 = arena_bounds.grow(-36.0)
	var chosen_pos: Vector2 = inset_bounds.get_center()
	var best_dist: float = -1.0
	for _attempt: int in range(16):
		var candidate := Vector2(
			_rng.randf_range(inset_bounds.position.x, inset_bounds.end.x),
			_rng.randf_range(inset_bounds.position.y, inset_bounds.end.y)
		)
		var dist_to_avoid: float = candidate.distance_to(avoid_pos)
		if dist_to_avoid > best_dist:
			best_dist = dist_to_avoid
			chosen_pos = candidate
		if dist_to_avoid < min_avoid_dist:
			continue
		if _is_too_close_to_existing_crystal(candidate, 72.0):
			continue
		chosen_pos = candidate
		break

	var is_large: bool = _rng.randf() < 0.25
	var hp: float = 64.0 if is_large else 38.0
	var reward: int = 5 if is_large else 3
	spawn_crystal_at(chosen_pos, hp, reward, is_large)


func _is_too_close_to_existing_crystal(world_pos: Vector2, min_spacing: float) -> bool:
	for child: Node in _crystals_layer.get_children():
		if child is StarCrystal and (child as StarCrystal).is_alive():
			if (child as StarCrystal).global_position.distance_to(world_pos) < min_spacing:
				return true
	return false


func _step_auto_fire_laser(delta: float) -> void:
	if _mining_rig == null:
		return
	var rig_pos: Vector2 = _mining_rig.global_position
	var max_range: float = _mining_rig.get_effective_laser_range()
	var nearest: StarCrystal = null
	var nearest_dist: float = max_range

	for child: Node in _crystals_layer.get_children():
		if child is StarCrystal:
			var crystal := child as StarCrystal
			if not crystal.is_alive():
				continue
			var dist: float = rig_pos.distance_to(crystal.global_position)
			if dist <= nearest_dist:
				nearest_dist = dist
				nearest = crystal

	if nearest != null:
		var base_dps: float = _mining_rig.get_effective_laser_dps()
		_mining_rig.update_laser_beam(true, nearest.global_position)
		nearest.apply_damage(base_dps * delta)
		_step_crystal_forest_ricochet(nearest, base_dps * delta)
	else:
		_mining_rig.update_laser_beam(false)


func _step_crystal_forest_ricochet(primary: StarCrystal, primary_damage: float) -> void:
	if _mining_rig == null:
		return
	var max_bounces: int = PerkCatalog.get_crystal_forest_bounces(crystal_forest_stacks)
	var segments: Array[PackedVector2Array] = []
	if max_bounces <= 0:
		_mining_rig.update_ricochet_beams(segments)
		return
	var visited: Array[StarCrystal] = [primary]
	var prev_pos: Vector2 = primary.global_position
	var bounce_damage: float = primary_damage * PerkCatalog.CRYSTAL_FOREST_DPS_RATIO
	for _hop: int in range(max_bounces):
		var best: StarCrystal = null
		var best_dist: float = PerkCatalog.CRYSTAL_FOREST_RANGE
		for child: Node in _crystals_layer.get_children():
			if not (child is StarCrystal):
				continue
			var cand := child as StarCrystal
			if not cand.is_alive() or visited.has(cand):
				continue
			var dist: float = prev_pos.distance_to(cand.global_position)
			if dist <= best_dist:
				best_dist = dist
				best = cand
		if best == null:
			break
		segments.append(PackedVector2Array([prev_pos, best.global_position]))
		prev_pos = best.global_position
		visited.append(best)
		best.apply_damage(bounce_damage)
	_mining_rig.update_ricochet_beams(segments)


func _step_combo_timer(delta: float) -> void:
	if _combo_timer <= 0.0:
		return
	_combo_timer = maxf(0.0, _combo_timer - delta)
	if _combo_timer <= 0.0:
		_combo_count = 0


func _step_star_shards(delta: float) -> void:
	if _mining_rig == null:
		return
	var rig_pos: Vector2 = _mining_rig.global_position
	var magnet_radius: float = _mining_rig.get_effective_magnet_radius()
	var accel_mult: float = 1.0
	var speed_mult: float = 1.0
	if magnetic_surge_stacks > 0 and _mining_rig.is_boosting():
		magnet_radius = PerkCatalog.MAGNETIC_SURGE_RADIUS
		accel_mult = PerkCatalog.get_magnetic_surge_accel_mult(magnetic_surge_stacks)
		speed_mult = PerkCatalog.get_magnetic_surge_speed_mult(magnetic_surge_stacks)
	var pickup_radius: float = _mining_rig.pickup_radius
	for child: Node in _shards_layer.get_children():
		if child is StarShardPickup:
			(child as StarShardPickup).step_pickup(
				delta,
				rig_pos,
				magnet_radius,
				pickup_radius,
				accel_mult,
				speed_mult
			)


func _on_crystal_shattered(
	world_pos: Vector2,
	shard_count: int,
	source_crystal: StarCrystal = null
) -> void:
	_crystals_shattered += 1
	var count: int = maxi(1, shard_count)
	if ion_aurora_stacks > 0:
		_combo_count = mini(PerkCatalog.ION_AURORA_COMBO_CAP, _combo_count + 1)
		_combo_timer = PerkCatalog.ION_AURORA_COMBO_WINDOW
		count += PerkCatalog.get_ion_aurora_combo_bonus(count, _combo_count, ion_aurora_stacks)
		if _combo_count >= 2 and _effects_layer != null:
			var pop := ComboPopEffect.new()
			pop.position = _effects_layer.to_local(world_pos)
			pop.configure(_combo_count)
			pop.set_paused(_is_paused)
			_effects_layer.add_child(pop)
	for i: int in range(count):
		var shard := STAR_SHARD_PICKUP_SCENE.instantiate() as StarShardPickup
		shard.position = _shards_layer.to_local(world_pos)
		var base_angle: float = (TAU * float(i)) / float(count)
		var scatter_angle: float = base_angle + _rng.randf_range(-0.35, 0.35)
		var scatter_speed: float = _rng.randf_range(90.0, 175.0)
		shard.launch(Vector2.RIGHT.rotated(scatter_angle) * scatter_speed)
		shard.collected.connect(_on_shard_collected)
		_shards_layer.add_child(shard)
	if (
		overcharge_chain_stacks > 0
		and source_crystal != null
		and source_crystal.is_large
		and _chain_depth < PerkCatalog.OVERCHARGE_CHAIN_MAX_DEPTH
	):
		_trigger_overcharge_chain(world_pos)


func _trigger_overcharge_chain(origin_world_pos: Vector2) -> void:
	var radius: float = PerkCatalog.get_overcharge_chain_radius(overcharge_chain_stacks)
	var damage: float = PerkCatalog.get_overcharge_chain_damage(overcharge_chain_stacks)
	if radius <= 0.0 or damage <= 0.0:
		return
	var targets: Array[StarCrystal] = []
	var arc_locals: Array[Vector2] = []
	for child: Node in _crystals_layer.get_children():
		if not (child is StarCrystal):
			continue
		var crystal := child as StarCrystal
		if crystal.is_alive() and crystal.global_position.distance_to(origin_world_pos) <= radius:
			targets.append(crystal)
			arc_locals.append(crystal.global_position - origin_world_pos)
	if _effects_layer != null:
		var fx := OverchargeChainEffect.new()
		fx.position = _effects_layer.to_local(origin_world_pos)
		fx.configure(radius, arc_locals)
		fx.set_paused(_is_paused)
		_effects_layer.add_child(fx)
	_chain_depth += 1
	for crystal: StarCrystal in targets:
		if crystal.is_alive():
			crystal.apply_damage(damage)
	_chain_depth -= 1


func _on_shard_collected(amount: int) -> void:
	add_star_shards(amount)


func _on_rig_heat_vented(
	origin_world_pos: Vector2,
	_vented_heat: float,
	heat_ratio: float,
	radius: float,
	damage: float
) -> void:
	if not _is_running or _is_paused:
		return
	var targets: Array[StarCrystal] = []
	for child: Node in _crystals_layer.get_children():
		if child is StarCrystal:
			var crystal := child as StarCrystal
			if crystal.is_alive() and crystal.global_position.distance_to(origin_world_pos) <= radius:
				targets.append(crystal)
	for crystal: StarCrystal in targets:
		if crystal.is_alive():
			crystal.apply_damage(damage)

	if _effects_layer != null:
		var ring := HeatVentRing.new()
		ring.position = _effects_layer.to_local(origin_world_pos)
		ring.configure(radius, heat_ratio)
		ring.set_paused(_is_paused)
		_effects_layer.add_child(ring)
	if _camera != null:
		_camera.add_trauma(lerpf(0.28, 0.55, heat_ratio))


func _step_pulsar_waves(delta: float) -> void:
	if _mining_rig != null and _hazards_layer != null:
		var rig_pos: Vector2 = _mining_rig.global_position
		var rig_radius: float = _mining_rig.rig_hit_radius
		for child: Node in _hazards_layer.get_children():
			if not _is_running:
				break
			if child is PulsarWave:
				var wave := child as PulsarWave
				var reached_end: bool = wave.step_wave(delta)
				if wave.is_hitting_point(rig_pos, rig_radius):
					if _mining_rig.take_shield_damage(wave.wave_damage):
						wave.mark_rig_hit()
				if reached_end:
					wave.finalize_wave()

	if not _is_running or not _auto_pulsar_enabled:
		return
	_pulsar_spawn_timer -= delta
	if _pulsar_spawn_timer <= 0.0:
		_pulsar_spawn_timer = maxf(0.1, pulsar_wave_interval)
		_spawn_scheduled_pulsar_wave()


func _spawn_scheduled_pulsar_wave() -> void:
	var dir_index: int = _rng.randi_range(0, 3)
	var direction: PulsarWave.Direction = dir_index as PulsarWave.Direction
	var rig_pos: Vector2 = _mining_rig.global_position if _mining_rig != null else arena_bounds.get_center()
	var lane_center: float
	if direction == PulsarWave.Direction.LEFT_TO_RIGHT or direction == PulsarWave.Direction.RIGHT_TO_LEFT:
		lane_center = rig_pos.y + _rng.randf_range(-42.0, 42.0)
	else:
		lane_center = rig_pos.x + _rng.randf_range(-64.0, 64.0)
	spawn_pulsar_wave(direction, lane_center)


func _on_rig_heat_changed(
	current: float,
	max_heat: float,
	is_overheated: bool,
	overheat_remaining: float,
	can_vent: bool
) -> void:
	siphon_heat_changed.emit(current, max_heat, is_overheated, overheat_remaining, can_vent)


func _on_rig_shield_changed(current: float, max_shield: float) -> void:
	shield_changed.emit(current, max_shield)


func _on_rig_shield_damaged(_amount: float, remaining: float) -> void:
	if _camera != null:
		_camera.add_trauma(0.60 if remaining <= 0.0 else 0.45)


func _on_rig_shield_depleted() -> void:
	if _is_running:
		_finish_run(SiphonRunResult.EndReason.SHIELD_DEPLETED)


func _update_parallax() -> void:
	if _mining_rig == null or _backdrop == null:
		return
	_backdrop.update_parallax(_mining_rig.global_position - arena_bounds.get_center())


func _update_bounds_outline() -> void:
	if _bounds_outline == null:
		return
	var r: Rect2 = arena_bounds
	_bounds_outline.default_color = Color(0.22, 0.68, 0.86, 0.22)
	_bounds_outline.width = 2.0
	_bounds_outline.closed = true
	_bounds_outline.points = PackedVector2Array([
		r.position,
		Vector2(r.end.x, r.position.y),
		r.end,
		Vector2(r.position.x, r.end.y),
	])
