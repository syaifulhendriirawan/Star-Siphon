class_name SiphonRunArena
extends Node2D
## Playable nebula arena for a single 30-45s Siphon Run.
## Owns the Layered 2.5D placeholder backdrop, deterministic StarCrystal field,
## MiningRig auto-fire laser targeting, StarShard magnet collection, and run timer.

signal time_remaining_changed(remaining: float, total: float)
signal star_shards_changed(total: int)
signal run_finished(result: SiphonRunResult)

const STAR_CRYSTAL_SCENE: PackedScene = preload("res://scenes/arena/star_crystal.tscn")
const STAR_SHARD_PICKUP_SCENE: PackedScene = preload("res://scenes/arena/star_shard_pickup.tscn")

@export var run_duration: float = 35.0
@export var arena_bounds: Rect2 = Rect2(-460.0, -210.0, 920.0, 470.0)
@export var spawn_seed: int = 4207
@export var initial_crystal_count: int = 10
@export var min_crystal_count: int = 6
@export var max_crystal_count: int = 12
@export var crystal_respawn_interval: float = 1.6

@onready var _camera: Camera2D = $ArenaCamera
@onready var _backdrop_far: Node2D = $BackdropFar
@onready var _backdrop_mid: Node2D = $BackdropMid
@onready var _bounds_outline: Line2D = $BoundsOutline
@onready var _crystals_layer: Node2D = $CrystalsLayer
@onready var _shards_layer: Node2D = $ShardsLayer
@onready var _mining_rig: MiningRig = $MiningRig

var _rng := RandomNumberGenerator.new()
var _is_running: bool = false
var _is_paused: bool = false
var _active_duration: float = 35.0
var _time_remaining: float = 35.0
var _star_shards: int = 0
var _crystals_shattered: int = 0
var _respawn_timer: float = 0.0


func _ready() -> void:
	_build_placeholder_backdrop()
	_update_bounds_outline()
	if _mining_rig != null:
		_mining_rig.configure_bounds(arena_bounds)


func _physics_process(delta: float) -> void:
	if not _is_running or _is_paused:
		return

	_update_parallax()
	_step_auto_fire_laser(delta)
	_step_star_shards(delta)
	_step_crystal_respawn(delta)

	_time_remaining = maxf(0.0, _time_remaining - delta)
	time_remaining_changed.emit(_time_remaining, _active_duration)
	if _time_remaining <= 0.0:
		_finish_run("timer_expired")


func start_run(duration_override: float = -1.0) -> void:
	_active_duration = duration_override if duration_override > 0.0 else run_duration
	_time_remaining = _active_duration
	_star_shards = 0
	_crystals_shattered = 0
	_respawn_timer = 0.0
	_is_running = true
	_is_paused = false
	_rng.seed = spawn_seed

	_clear_run_entities()

	if _mining_rig != null:
		_mining_rig.configure_bounds(arena_bounds)
		_mining_rig.reset_for_run(arena_bounds.get_center())
		_mining_rig.set_active(true)
		_mining_rig.set_paused(false)

	_spawn_initial_crystals()

	star_shards_changed.emit(_star_shards)
	time_remaining_changed.emit(_time_remaining, _active_duration)


func warp_out(reason: String = "manual_warp") -> void:
	if not _is_running:
		return
	_finish_run(reason)


func set_paused(paused: bool) -> void:
	_is_paused = paused
	if _mining_rig != null:
		_mining_rig.set_paused(paused)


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


func get_camera() -> Camera2D:
	return _camera


func get_mining_rig() -> MiningRig:
	return _mining_rig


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


func _finish_run(reason: String) -> void:
	_is_running = false
	if _mining_rig != null:
		_mining_rig.set_active(false)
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


func _spawn_initial_crystals() -> void:
	var rig_center: Vector2 = arena_bounds.get_center()
	# Guarantee one welcoming crystal near the rig so action begins within the first second.
	_spawn_crystal_at(rig_center + Vector2(145.0, -35.0), 36.0, 3)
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
	var chosen_pos: Vector2 = Vector2(
		_rng.randf_range(inset_bounds.position.x, inset_bounds.end.x),
		_rng.randf_range(inset_bounds.position.y, inset_bounds.end.y)
	)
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

	var is_rich: bool = _rng.randf() < 0.25
	var hp: float = 64.0 if is_rich else 38.0
	var reward: int = 5 if is_rich else 3
	_spawn_crystal_at(chosen_pos, hp, reward)


func _spawn_crystal_at(world_pos: Vector2, hp: float, reward: int) -> void:
	var crystal := STAR_CRYSTAL_SCENE.instantiate() as StarCrystal
	crystal.max_hp = hp
	crystal.shard_reward = reward
	crystal.position = _crystals_layer.to_local(world_pos)
	crystal.shattered.connect(_on_crystal_shattered)
	_crystals_layer.add_child(crystal)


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
		_mining_rig.update_laser_beam(true, nearest.global_position)
		nearest.apply_damage(_mining_rig.get_effective_laser_dps() * delta)
	else:
		_mining_rig.update_laser_beam(false)


func _step_star_shards(delta: float) -> void:
	if _mining_rig == null:
		return
	var rig_pos: Vector2 = _mining_rig.global_position
	var magnet_radius: float = _mining_rig.get_effective_magnet_radius()
	var pickup_radius: float = _mining_rig.pickup_radius
	for child: Node in _shards_layer.get_children():
		if child is StarShardPickup:
			(child as StarShardPickup).step_pickup(delta, rig_pos, magnet_radius, pickup_radius)


func _on_crystal_shattered(world_pos: Vector2, shard_count: int) -> void:
	_crystals_shattered += 1
	var count: int = maxi(1, shard_count)
	for i: int in range(count):
		var shard := STAR_SHARD_PICKUP_SCENE.instantiate() as StarShardPickup
		shard.position = _shards_layer.to_local(world_pos)
		var base_angle: float = (TAU * float(i)) / float(count)
		var scatter_angle: float = base_angle + _rng.randf_range(-0.35, 0.35)
		var scatter_speed: float = _rng.randf_range(90.0, 175.0)
		shard.launch(Vector2.RIGHT.rotated(scatter_angle) * scatter_speed)
		shard.collected.connect(_on_shard_collected)
		_shards_layer.add_child(shard)


func _on_shard_collected(amount: int) -> void:
	add_star_shards(amount)


func _update_parallax() -> void:
	if _mining_rig == null:
		return
	var offset: Vector2 = _mining_rig.global_position - arena_bounds.get_center()
	if _backdrop_far != null:
		_backdrop_far.position = -offset * 0.03
	if _backdrop_mid != null:
		_backdrop_mid.position = -offset * 0.08


func _build_placeholder_backdrop() -> void:
	# Full-bleed dark space plate so 16:9, ultrawide, and 1:1 viewports never show black bars.
	var deep_space := Polygon2D.new()
	deep_space.name = "DeepSpaceFill"
	deep_space.color = Color(0.03, 0.04, 0.08, 1.0)
	deep_space.polygon = PackedVector2Array([
		Vector2(-1800.0, -1800.0),
		Vector2(1800.0, -1800.0),
		Vector2(1800.0, 1800.0),
		Vector2(-1800.0, 1800.0),
	])
	_backdrop_far.add_child(deep_space)

	# Layered 2.5D translucent nebula clouds (low-contrast background depth).
	var nebula_specs: Array[Dictionary] = [
		{"pos": Vector2(-280.0, -120.0), "rx": 520.0, "ry": 310.0, "color": Color(0.11, 0.14, 0.30, 0.36)},
		{"pos": Vector2(310.0, 110.0), "rx": 480.0, "ry": 290.0, "color": Color(0.07, 0.22, 0.32, 0.32)},
		{"pos": Vector2(40.0, -40.0), "rx": 340.0, "ry": 210.0, "color": Color(0.18, 0.10, 0.28, 0.24)},
	]
	for i: int in range(nebula_specs.size()):
		var spec: Dictionary = nebula_specs[i]
		var cloud := Polygon2D.new()
		cloud.name = "NebulaCloud_%d" % i
		cloud.position = spec["pos"]
		cloud.color = spec["color"]
		cloud.polygon = _make_ellipse_polygon(spec["rx"], spec["ry"], 18)
		_backdrop_far.add_child(cloud)

	# Deterministic two-depth starfield (no external textures required for placeholder).
	var star_rng := RandomNumberGenerator.new()
	star_rng.seed = spawn_seed + 101
	for i: int in range(54):
		var is_mid: bool = (i % 3 == 0)
		var star := Polygon2D.new()
		star.name = "Star_%d" % i
		star.position = Vector2(
			star_rng.randf_range(-1100.0, 1100.0),
			star_rng.randf_range(-900.0, 900.0)
		)
		var radius: float = star_rng.randf_range(1.8, 3.2) if is_mid else star_rng.randf_range(1.0, 1.9)
		var alpha: float = star_rng.randf_range(0.45, 0.85) if is_mid else star_rng.randf_range(0.20, 0.48)
		star.color = Color(0.78, 0.90, 1.0, alpha)
		star.polygon = PackedVector2Array([
			Vector2(0.0, -radius),
			Vector2(radius, 0.0),
			Vector2(0.0, radius),
			Vector2(-radius, 0.0),
		])
		if is_mid:
			_backdrop_mid.add_child(star)
		else:
			_backdrop_far.add_child(star)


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


func _make_ellipse_polygon(rx: float, ry: float, sides: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i: int in range(sides):
		var angle: float = (TAU * float(i)) / float(sides)
		pts.append(Vector2(cos(angle) * rx, sin(angle) * ry))
	return pts
