class_name OverchargeChainEffect
extends Node2D
## Expanding magenta-gold detonation ring and chain arcs spawned when a large
## StarCrystal shatters with Overcharge Chain active.

@export var duration: float = 0.34

var _radius: float = 155.0
var _arc_targets_local: Array[Vector2] = []
var _elapsed: float = 0.0
var _paused: bool = false


func configure(blast_radius: float, local_targets: Array[Vector2]) -> void:
	_radius = maxf(24.0, blast_radius)
	_arc_targets_local = local_targets.duplicate()
	_elapsed = 0.0
	queue_redraw()


func set_paused(paused: bool) -> void:
	_paused = paused


func _process(delta: float) -> void:
	if _paused:
		return
	_elapsed += delta
	if _elapsed >= duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t: float = clampf(_elapsed / maxf(0.01, duration), 0.0, 1.0)
	var eased: float = 1.0 - pow(1.0 - t, 3.0)
	var current_radius: float = lerpf(16.0, _radius, eased)
	var alpha: float = 1.0 - t
	var outer_color := Color(0.96, 0.32, 0.74, alpha * 0.78)
	var core_color := Color(1.0, 0.88, 0.48, alpha * 0.96)
	draw_arc(Vector2.ZERO, current_radius, 0.0, TAU, 40, outer_color, lerpf(10.0, 2.0, t), true)
	draw_arc(Vector2.ZERO, current_radius * 0.92, 0.0, TAU, 40, core_color, lerpf(3.5, 1.0, t), true)
	for target_pos: Vector2 in _arc_targets_local:
		var mid: Vector2 = target_pos * 0.5 + Vector2(target_pos.y, -target_pos.x).normalized() * 14.0
		var pts := PackedVector2Array([Vector2.ZERO, mid, target_pos])
		draw_polyline(pts, Color(0.98, 0.48, 0.92, alpha * 0.85), lerpf(7.0, 1.5, t), true)
		draw_polyline(pts, Color(1.0, 0.96, 0.76, alpha), lerpf(2.8, 0.8, t), true)
