class_name HeatVentRing
extends TimedArenaEffect
## Expanding thermal shockwave ring spawned when the MiningRig triggers Heat Vent.
## Pauses cleanly and frees itself once its expansion completes.

var _target_radius: float = 160.0
var _heat_ratio: float = 0.5


func _init() -> void:
	duration = 0.28


func configure(target_radius: float, heat_ratio: float) -> void:
	_target_radius = maxf(24.0, target_radius)
	_heat_ratio = clampf(heat_ratio, 0.0, 1.0)
	_reset_timer()


func _draw() -> void:
	var t: float = _get_progress()
	var eased: float = 1.0 - pow(1.0 - t, 3.0)
	var radius: float = lerpf(18.0, _target_radius, eased)
	var alpha: float = (1.0 - t) * 0.92
	var outer_color: Color = Color(0.32, 0.90, 1.0, alpha * 0.65).lerp(
		Color(1.0, 0.58, 0.22, alpha * 0.75),
		_heat_ratio
	)
	var core_color: Color = Color(0.95, 0.99, 1.0, alpha).lerp(
		Color(1.0, 0.90, 0.56, alpha),
		_heat_ratio
	)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, outer_color, lerpf(14.0, 3.0, t), true)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, core_color, lerpf(5.0, 1.5, t), true)
