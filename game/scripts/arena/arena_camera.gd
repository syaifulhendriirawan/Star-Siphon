class_name ArenaCamera
extends Camera2D
## Trauma-based Camera2D screen shake for Siphon Run impacts.
## Decays in real time independent of slow-motion, freezes cleanly on platform
## pause, and always restores exact rest offset and rotation.

@export_range(0.01, 10.0) var decay: float = 1.8
@export var max_offset: Vector2 = Vector2(12.0, 8.0)
@export var max_roll: float = 0.04
@export_range(0.0, 1.0) var strength: float = 0.75

var _trauma: float = 0.0
var _time: float = 0.0
var _last_usec: int = 0
var _rest_offset: Vector2 = Vector2.ZERO
var _rest_rotation: float = 0.0
var _paused: bool = false
var _shake_scale: float = 1.0


func _enter_tree() -> void:
	_rest_offset = offset
	_rest_rotation = rotation


func _process(_delta: float) -> void:
	if _paused or _trauma <= 0.0:
		return
	var now_usec: int = Time.get_ticks_usec()
	var dt: float = maxf(0.0, float(now_usec - _last_usec) / 1_000_000.0)
	_last_usec = now_usec
	_trauma = maxf(_trauma - decay * dt, 0.0)
	if _trauma <= 0.0:
		offset = _rest_offset
		rotation = _rest_rotation
		return
	var shake: float = _trauma * _trauma * strength * _shake_scale
	_time += dt * 30.0
	offset = _rest_offset + max_offset * Vector2(sin(_time * 1.7), sin(_time * 2.3)) * shake
	rotation = _rest_rotation + max_roll * shake * sin(_time * 1.1)


func _exit_tree() -> void:
	reset_shake()


func add_trauma(amount: float) -> void:
	if amount <= 0.0 or _shake_scale <= 0.0:
		return
	if _trauma <= 0.0:
		_last_usec = Time.get_ticks_usec()
	_trauma = minf(_trauma + amount, 1.0)


func set_paused(paused: bool) -> void:
	if _paused == paused:
		return
	_paused = paused
	if not _paused:
		_last_usec = Time.get_ticks_usec()


func reset_shake() -> void:
	_trauma = 0.0
	_time = 0.0
	offset = _rest_offset
	rotation = _rest_rotation


func set_shake_scale(scale_value: float) -> void:
	_shake_scale = clampf(scale_value, 0.0, 1.0)
	if _shake_scale <= 0.0:
		reset_shake()


func get_shake_scale() -> float:
	return _shake_scale


func get_trauma() -> float:
	return _trauma
